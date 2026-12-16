#!/bin/sh
# Hermes shell hook: name the tmux window of the Hermes TUI client on the session
# the event refers to. The TUI records its open session in
# $HERMES_TUI_ACTIVE_SESSION_FILE; the client process carrying that variable owns
# the tmux pane. Prints the empty hook response on stdout.

set -u

payload=$(cat)
sid=$(printf '%s' "$payload" | jq -r '.session_id // empty' 2>/dev/null)
reason=$(printf '%s' "$payload" | jq -r '.extra.reason // empty' 2>/dev/null)

case "$sid" in
  '' | *[!A-Za-z0-9_-]*) printf '{}\n'; exit 0 ;;
esac

client_env() {
  for environ in /proc/[0-9]*/environ; do
    [ -r "$environ" ] || continue
    vars=$(cat "$environ" 2>/dev/null | tr '\0' '\n')
    file=$(printf '%s\n' "$vars" | sed -n 's/^HERMES_TUI_ACTIVE_SESSION_FILE=//p')
    [ -n "$file" ] && [ -r "$file" ] || continue
    grep -q "\"session_id\":\"$sid\"" "$file" || continue
    printf '%s\n' "$vars" | sed -n -e 's/^TMUX=//p' -e 's/^TMUX_PANE=//p'
    return 0
  done
  return 1
}

# on_session_open fires while the TUI may still be writing the session file.
client=""
i=0
while [ "$i" -lt 20 ]; do
  client=$(client_env) && break
  sleep 0.1
  i=$((i + 1))
done
[ -n "$client" ] || { printf '{}\n'; exit 0; }

tmux_env=$(printf '%s\n' "$client" | sed -n 1p)
pane=$(printf '%s\n' "$client" | sed -n 2p)
[ -n "$tmux_env" ] && [ -n "$pane" ] || { printf '{}\n'; exit 0; }
tmux() { command tmux -S "${tmux_env%%,*}" "$@"; }

win=$(tmux display-message -p -t "$pane" '#{window_id}' 2>/dev/null)
[ -n "$win" ] || { printf '{}\n'; exit 0; }

db="${HERMES_HOME:-$HOME/.hermes}/state.db"
name=$(sqlite3 -readonly "$db" "select coalesce(title,'') from sessions where id='$sid'" 2>/dev/null)
if [ -z "$name" ]; then
  name=$(sqlite3 -readonly "$db" "select coalesce(content,'') from messages where session_id='$sid' and role='user' and active=1 order by timestamp limit 1" 2>/dev/null)
fi
name=$(printf '%s' "$name" | tr '\n\r\t' '   ' | sed 's/  */ /g; s/^ //; s/ $//' | cut -c1-32)
if [ -z "$name" ]; then
  [ "$reason" = resume ] && name="hermes · resumed" || name="hermes"
fi

[ "$(tmux display-message -p -t "$win" '#{window_name}' 2>/dev/null)" = "$name" ] ||
  tmux rename-window -t "$win" "$name" 2>/dev/null

printf '{}\n'
