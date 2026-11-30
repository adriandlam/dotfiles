#!/bin/sh
# Claude Code status line, styled to match the Pure zsh prompt configured in ~/.zshrc.
# Palette is mirrored from the `zstyle :prompt:pure:*` lines there — keep them in sync:
#   path #8c97ff   branch #c2a1ff   dirty #f5c56a
# Warnings reuse the dirty yellow; ALERT is the one colour Pure doesn't define.

PATH_COLOR='\033[38;2;140;151;255m'   # #8c97ff  zstyle :prompt:pure:path
BRANCH_COLOR='\033[38;2;194;161;255m' # #c2a1ff  zstyle :prompt:pure:git:branch
DIRTY_COLOR='\033[38;2;245;197;106m'  # #f5c56a  zstyle :prompt:pure:git:dirty
ALERT='\033[38;2;242;119;122m'        # #f2777a
MUTED='\033[38;2;99;107;123m'
RESET='\033[0m'

input=$(cat)

{
  read -r cwd
  read -r name
  read -r rem
  read -r five
  read -r model
  read -r effort
} <<EOF
$(printf '%s' "$input" | jq -r '
  (.workspace.current_dir // .cwd // ""),
  (.session_name // ""),
  (.context_window.remaining_percentage | if . == null then "" else floor end),
  (.rate_limits.five_hour.used_percentage | if . == null then "" else floor end),
  (.model.display_name // ""),
  (.effort.level // "")')
EOF

# Pure prints the whole path with $HOME collapsed to ~, not just the basename.
case "$cwd" in
  "$HOME") dir='~' ;;
  "$HOME"/*) dir="~${cwd#"$HOME"}" ;;
  *) dir="$cwd" ;;
esac

# --no-optional-locks on every call is load-bearing, not tidiness. This runs on
# every UI refresh, and `git status` writes a refreshed stat cache back to
# .git/index whenever a tracked file's mtime moved — taking .git/index.lock to do
# it. Against a session actively editing this repo, the status line wins that race
# often enough that `git add`/`git commit` fail with "index.lock: File exists".
# The flag makes git skip the write instead (same as GIT_OPTIONAL_LOCKS=0).
git='git --no-optional-locks'

branch=$($git -C "$cwd" symbolic-ref --short HEAD 2>/dev/null) ||
  branch=$($git -C "$cwd" rev-parse --short HEAD 2>/dev/null)

# head -c1 lets git exit early once any change is seen, so this stays cheap in large repos.
dirty=''
[ -n "$branch" ] && [ -n "$($git -C "$cwd" status --porcelain 2>/dev/null | head -c1)" ] && dirty='*'

out=''
[ -n "$name" ] && out="${MUTED}${name}${RESET} "
out="${out}${PATH_COLOR}${dir}${RESET}"
[ -n "$branch" ] && out="${out} ${BRANCH_COLOR}${branch}${RESET}${DIRTY_COLOR}${dirty}${RESET}"
# Quiet until it matters: context appears under 40% left (red under 20%),
# the 5-hour limit above 75% used.
if [ -n "$rem" ] && [ "$rem" -lt 40 ]; then
  c=$DIRTY_COLOR; [ "$rem" -lt 20 ] && c=$ALERT
  out="${out} ${c}ctx ${rem}%${RESET}"
fi
[ -n "$five" ] && [ "$five" -gt 75 ] && out="${out} ${DIRTY_COLOR}5h ${five}%${RESET}"

# Model tinted per family (base16 Eighties, same family as ALERT), effort as a
# 5-slot gauge in that tint: low ▰▱▱▱▱ … max ▰▰▰▰▰.
model=$(printf '%s' "$model" | tr '[:upper:]' '[:lower:]')
case "$model" in
  *opus*)   mc='\033[38;2;249;145;87m' ;;  # #f99157 orange
  *sonnet*) mc='\033[38;2;102;204;204m' ;; # #66cccc cyan
  *haiku*)  mc='\033[38;2;153;204;153m' ;; # #99cc99 green
  *fable*)  mc='\033[38;2;204;153;204m' ;; # #cc99cc pink
  *)        mc='' ;;
esac
case "$effort" in
  low) n=1 ;; medium) n=2 ;; high) n=3 ;; xhigh) n=4 ;; max) n=5 ;; *) n=0 ;;
esac
gauge=''
if [ "$n" -gt 0 ]; then
  i=1; on=''; off=''
  while [ $i -le 5 ]; do
    if [ $i -le $n ]; then on="${on}▰"; else off="${off}▱"; fi
    i=$((i + 1))
  done
  gauge=" ${mc}${on}${RESET}${MUTED}${off}${RESET}"
fi
[ -n "$model" ] && out="${out} ${mc}${model}${RESET}${gauge}"

printf "%b\n" "$out"
