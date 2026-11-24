#!/usr/bin/env bash
# Claude Code PostToolUse hook: after an Edit/Write of app Dart code,
# run `dart analyze` on the app. Exit 2 = problems go back to Claude.
payload="$(cat)"
norm="$(printf '%s' "$payload" | tr '\\' '/')"
if ! printf '%s' "$norm" | grep -qE '"file_path" *: *"[^"]*app/+(lib|test)/+[^"]*\.dart"'; then
  exit 0  # not app code: nothing to do
fi

root="$(cd "$(dirname "$0")/.." && pwd)"
out="$(cd "$root/app" && dart analyze --fatal-infos 2>&1)"
if [ $? -ne 0 ]; then
  echo "dart analyze found problems after this app edit:" >&2
  printf '%s\n' "$out" | grep -E "error|warning|info" | head -20 >&2
  exit 2
fi
echo "app analyze: no issues"
exit 0
