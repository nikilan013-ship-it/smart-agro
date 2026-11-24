#!/usr/bin/env bash
# Claude Code PostToolUse hook: after an Edit/Write of firmware C/C++ code,
# run the PC safety tests. Exit 2 = failure text goes back to Claude.
payload="$(cat)"
# Normalise Windows paths (JSON-escaped backslashes) to forward slashes.
norm="$(printf '%s' "$payload" | tr '\\' '/')"
if ! printf '%s' "$norm" | grep -qE '"file_path" *: *"[^"]*firmware/+(lib|src|test)/+[^"]*\.(cpp|h)"'; then
  exit 0  # not firmware code: nothing to do
fi

# g++ from WinLibs (added in P2); prepend in case this process has an old PATH.
WINLIBS="$LOCALAPPDATA/Microsoft/WinGet/Packages/BrechtSanders.WinLibs.POSIX.UCRT_Microsoft.Winget.Source_8wekyb3d8bbwe/mingw64/bin"
[ -d "$WINLIBS" ] && export PATH="$WINLIBS:$PATH"

root="$(cd "$(dirname "$0")/.." && pwd)"
out="$(cd "$root/firmware" && pio test -e native 2>&1)"
if [ $? -ne 0 ]; then
  echo "pio test -e native FAILED after this firmware edit:" >&2
  printf '%s\n' "$out" | grep -E "FAILED|ERRORED|error:|test cases" | head -20 >&2
  exit 2
fi
printf '%s\n' "$out" | grep -E "test cases" | tail -1
exit 0
