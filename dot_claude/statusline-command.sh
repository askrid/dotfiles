#!/bin/bash
# Status line approximating the Powerlevel10k lean prompt (dir + vcs),
# plus model, Wye gateway, and "usage left" (context window and rate
# limits).
input=$(cat)

# One jq call; \x1f separates the fields because `read` merges runs of
# whitespace separators, which would shift every field after an empty one.
IFS=$'\x1f' read -r cwd model ctx_left five_used five_reset week_used < <(
  echo "$input" | jq -r '[
      .workspace.current_dir // .cwd // "",
      .model.display_name // "",
      .context_window.remaining_percentage // "",
      .rate_limits.five_hour.used_percentage // "",
      (.rate_limits.five_hour.resets_at // "" | if type == "number" then floor else . end),
      .rate_limits.seven_day.used_percentage // ""
    ] | map(tostring) | join("\u001f")'
)
[ -z "$cwd" ] && cwd=$(pwd)

# dir: shorten $HOME to ~
dir="${cwd/#$HOME/~}"

# vcs from one `git status` (skip optional locks): branch, or the short
# commit when detached; dirty marker; commits behind/ahead of upstream
branch=""
dirty=""
oid=""
ab=""
while IFS= read -r line; do
  case $line in
    '# branch.oid '*) oid=${line#\# branch.oid } ;;
    '# branch.head '*) branch=${line#\# branch.head } ;;
    '# branch.ab '*) ab=${line#\# branch.ab } ;; # "+ahead -behind"
    '#'*) ;;
    *) dirty="!"; break ;;
  esac
done < <(git -C "$cwd" --no-optional-locks status --porcelain=v2 --branch 2>/dev/null)
[ "$branch" = "(detached)" ] && branch=${oid:0:7}
sync=""
if [ -n "$ab" ]; then
  ahead=${ab%% *}
  ahead=${ahead#+}
  behind=${ab##* -}
  [ "$behind" -gt 0 ] && sync="⇣$behind"
  # braces: bash 3.2 reads the arrow's first byte as part of a bare name
  [ "$ahead" -gt 0 ] && sync="${sync}⇡$ahead"
fi

# wye claude sets the gateway URL and the hint-headers variable, also for
# --bg sessions (through --settings); show the gateway only if not the default
wye=""
gateway=""
if [ -n "$ANTHROPIC_BASE_URL" ] && [ -n "${CLAUDE_CODE_GATEWAY_HINT_HEADERS+x}" ]; then
  wye=1
  gateway=${ANTHROPIC_BASE_URL#*://}
  gateway=${gateway%/}
  [ "$gateway" = "127.0.0.1:8080" ] && gateway=""
fi

# Sets `left` to the rounded percent left and `seg` to "label NN%", colored
# green >40, yellow >15, red otherwise. printf -v: no subshell per segment.
left_seg() { # label, percent-left
  printf -v left '%.0f' "$2"
  local color=31
  [ "$left" -gt 15 ] && color=33
  [ "$left" -gt 40 ] && color=32
  printf -v seg '%s \033[%sm%s%%\033[0m' "$1" "$color" "$left"
}

printf -v out '\033[34m%s\033[0m' "$dir"
if [ -n "$branch" ]; then
  if [ -n "$dirty" ]; then
    printf -v out '%s \033[33m%s%s\033[0m' "$out" "$branch" "$dirty"
  else
    printf -v out '%s \033[32m%s\033[0m' "$out" "$branch"
  fi
  [ -n "$sync" ] && printf -v out '%s \033[32m%s\033[0m' "$out" "$sync"
fi
[ -n "$model" ] && printf -v out '%s \033[90m%s\033[0m' "$out" "$model"
[ -n "$wye" ] && printf -v out '%s \033[90mvia\033[0m \033[36mwye%s\033[0m' "$out" "${gateway:+@$gateway}"

usage=""
if [ -n "$ctx_left" ]; then
  left_seg ctx "$ctx_left"
  usage=$seg
fi
if [ -n "$five_used" ]; then
  printf -v used '%.0f' "$five_used"
  left_seg 5h $((100 - used))
  # once the window runs low (not green), say when it resets; a clock time
  # rather than a countdown, because the line only redraws on activity
  if [ -n "$five_reset" ] && [ "$left" -le 40 ]; then # BSD date, else GNU
    printf -v seg '%s \033[90m↻%s\033[0m' "$seg" "$(date -r "$five_reset" +%H:%M 2>/dev/null || date -d "@$five_reset" +%H:%M)"
  fi
  usage="${usage:+$usage }$seg"
fi
if [ -n "$week_used" ]; then
  printf -v used '%.0f' "$week_used"
  left_seg 7d $((100 - used))
  usage="${usage:+$usage }$seg"
fi
[ -n "$usage" ] && printf -v out '%s \033[90m|\033[0m %s \033[90mleft\033[0m' "$out" "$usage"

# The latest rate-limit figures, for sessions that check them without a
# status line (a long background run stops at a usage target). The limits
# are account-wide, so any session's status line keeps the file current.
if [ -n "$week_used" ]; then
  printf '{"seven_day_used":%s,"five_hour_used":%s,"at":%s}\n' \
    "$week_used" "${five_used:-null}" "$(date +%s)" > ~/.claude/rate-limits.json.tmp 2>/dev/null &&
    mv ~/.claude/rate-limits.json.tmp ~/.claude/rate-limits.json 2>/dev/null
fi

printf '%s' "$out"
