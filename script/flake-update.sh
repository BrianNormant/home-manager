#!/usr/bin/env bash
set -uo pipefail

export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/bus}"

REPO="${REPO:-$HOME/.config/home-manager}"
JOURNAL="journalctl --user -u flake-update"
SWITCH="home-manager switch --flake ~/.config/home-manager"
TODAY=$(date +%F)
ATOM=".#homeConfigurations.\"$(id -un)@$(hostname)\".activationPackage"

notify() {
	notify-send -a "nix flake update" -u "$1" -i "$2" "$3" "$4" || echo "notify-send failed"
}

next_tag() {
	local base=$TODAY n=2
	while git rev-parse -q --verify "refs/tags/$base" >/dev/null; do
		base="$TODAY-$n"
		n=$((n + 1))
	done
	printf '%s' "$base"
}

cd "$REPO" || exit 1

dirty_before=0
git status --porcelain -- flake.lock | grep -q . && dirty_before=1

echo "== $REPO: nix flake update"
if ! nix flake update; then
	echo "== flake update FAILED"
	notify critical dialog-error "Flake update failed" "$REPO: nix flake update failed, nothing was built ($JOURNAL)"
	exit 1
fi

echo "== $REPO: building $ATOM"
if ! nix build "$ATOM"; then
	echo "== build FAILED"
	notify critical dialog-error "Generation build failed" "$REPO: the new generation does not build, nothing was committed ($JOURNAL)"
	exit 1
fi

if [ "$dirty_before" = 1 ]; then
	echo "== flake.lock was already dirty, not committing"
	notify normal dialog-warning "Generation built, not committed" "$REPO: flake.lock already had local changes, so no commit or tag was made. Apply with: $SWITCH"
	exit 0
fi

if git diff --quiet -- flake.lock; then
	echo "== inputs unchanged, nothing to commit"
	notify normal dialog-information "Flake inputs already current" "$REPO: no input changes, nothing new to apply."
	exit 0
fi

tag=$(next_tag)
if ! git commit -q -m "flake update $TODAY" -- flake.lock || ! git tag -a "$tag" -m "flake update $TODAY"; then
	echo "== commit or tag FAILED"
	notify critical dialog-error "Commit or tag failed" "$REPO: the generation built but committing flake.lock failed ($JOURNAL)"
	exit 1
fi
echo "== committed and tagged $tag"

notify normal software-update-available "New home-manager generation is built ($tag)" "$REPO: flake update $TODAY built successfully. Apply with: $SWITCH"
