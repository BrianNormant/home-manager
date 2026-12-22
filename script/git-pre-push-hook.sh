#!/run/current-system/sw/bin/zsh

# This script prevents pushing if any commit message
# matches ^\w+!, ie: special commits like fixup!, squash!, etc.

remote="$1"
url="$2"

# Get all commits that would be pushed
all_commits=()
ref_count=0
zero="0000000000000000000000000000000000000000"

# Read all refs from stdin
while read local_ref local_sha remote_ref remote_sha; do
	((ref_count++))

	if [[ "$local_sha" == "$zero" ]]; then
		continue  # Skip deletes
	fi

	# A ref not yet on the remote (new branch or tag) has no range to
	# compare against: only check commits not already reachable from a
	# remote ref, otherwise a tag pointing at old history would rescan
	# the whole repo and trip over ancient, already-pushed commits.
	if [[ "$remote_sha" == "$zero" ]]; then
		commits=$(git log --format="%H %s" "$local_sha" --not --remotes 2>/dev/null)
	else
		commits=$(git log --format="%H %s" "$remote_sha..$local_sha" 2>/dev/null)
	fi

	if [[ -n "$commits" ]]; then
		all_commits+=("${(@f)commits}")
	fi
done

if [[ $ref_count -eq 0 ]]; then
	# No refs to push
	exit 0
fi

if [[ ${#all_commits} -eq 0 ]]; then
	# ✅ No commits to push
	exit 0
fi

echo "Checking ${#all_commits} commits..."

# Check all commits
for line in "${all_commits[@]}"; do
	subject="${line#* }"

	if [[ "$subject" =~ '^[[:alnum:]_]+!' ]]; then
		echo "Autosquashing commit: $subject"
		echo "Refusing to push commits with fixup!, squash!, etc. prefixes"
		echo "Use 'git rebase -i --autosquash' to fix these commits"
		exit 1
	fi
done

echo "All good, pushing"
exit 0