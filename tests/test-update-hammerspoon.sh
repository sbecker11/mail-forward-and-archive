#!/usr/bin/env bash
# Tests for hammerspoon/update-hammerspoon.sh, run against temp HS_DIRs.
# Usage: ./tests/test-update-hammerspoon.sh
set -uo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
UPD="$REPO/hammerspoon/update-hammerspoon.sh"
pass=0; fail=0
ok()   { pass=$((pass+1)); echo "  ok - $1"; }
bad()  { fail=$((fail+1)); echo "  FAIL - $1"; }
check(){ if eval "$2"; then ok "$1"; else bad "$1"; fi; }
fresh(){ d="$(mktemp -d)"; echo "$d"; }
upd()  { HS_DIR="$1" "$UPD" --no-reload "${@:2}"; }
nkeys(){ grep -c 'key = "' "$1/forward-and-archive-hotkeys.lua"; }
luaok(){ if command -v luac >/dev/null 2>&1; then luac -p "$1"; else true; fi; }

echo "fresh install with two hotkeys"
d=$(fresh); out=$(upd "$d" F=a+leads@x.com=Leads P=a+political@x.com=Political)
check "both hotkeys written"      '[ "$(nkeys "$d")" = 2 ]'
check "P points at +political"    'grep -q "key = \"P\", label = \"Political\", to = \"a+political@x.com\"" "$d/forward-and-archive-hotkeys.lua"'
check "module installed"          'cmp -s "$REPO/hammerspoon/forward-and-archive.lua" "$d/forward-and-archive.lua"'
check "AppleScript installed"     '[ -f "$d/forward-and-archive.applescript" ]'
check "init.lua requires module"  'grep -qF "require(\"forward-and-archive\")" "$d/init.lua"'
check "hotkeys file parses"       'luaok "$d/forward-and-archive-hotkeys.lua"'

echo "re-run is a no-op"
before=$(cat "$d/forward-and-archive-hotkeys.lua")
out=$(upd "$d" F=a+leads@x.com=Leads P=a+political@x.com=Political)
check "reports already present"   'echo "$out" | grep -q "⌃⌥⌘P already present"'
check "nothing added"             'echo "$out" | grep -q "Done: 0 hotkey"'
check "file unchanged"            '[ "$before" = "$(cat "$d/forward-and-archive-hotkeys.lua")" ]'
check "init.lua not duplicated"   '[ "$(grep -c "require(\"forward-and-archive\")" "$d/init.lua")" = 1 ]'

echo "never overwrites an existing key"
out=$(upd "$d" F=other@x.com)
check "conflict reported"         'echo "$out" | grep -q "⌃⌥⌘F already bound to something else"'
check "F still +leads"            'grep -q "a+leads@x.com" "$d/forward-and-archive-hotkeys.lua" && ! grep -q other@x.com "$d/forward-and-archive-hotkeys.lua"'

echo "migrates an original single-hotkey install"
d=$(fresh)
sed 's|^property destAddress : .*|property destAddress : "me@x.com"|' "$REPO/src/forward-and-archive.applescript" > "$d/forward-and-archive.applescript"
printf 'local M = {}\nM.mods = { "ctrl", "alt", "cmd" }\nM.key  = "F"\nreturn M\n' > "$d/forward-and-archive.lua"
out=$(upd "$d" P=me+political@x.com=Political)
check "old F kept, to destAddress" 'grep -q "key = \"F\", label = \"Forward\", to = \"me@x.com\"" "$d/forward-and-archive-hotkeys.lua"'
check "P appended after it"        '[ "$(nkeys "$d")" = 2 ]'
check "destAddress preserved"      'grep -q "^property destAddress : \"me@x.com\"" "$d/forward-and-archive.applescript"'
check "old module backed up"       'grep -q "^M.key" "$d/forward-and-archive.lua.bak"'

echo "migrates a two-hotkey (M.bindings) install"
d=$(fresh)
cat > "$d/forward-and-archive.lua" <<'LUA'
M.bindings = {
  { key = "F", label = "Leads",     to = "me+leads@x.com" },
  { key = "P", label = "Political", to = "me+political@x.com" },
}
LUA
out=$(upd "$d")
check "both carried over"          '[ "$(nkeys "$d")" = 2 ] && grep -q "me+political@x.com" "$d/forward-and-archive-hotkeys.lua"'

echo "reads hotkeys.conf when given no arguments"
d=$(fresh); conf="$REPO/hammerspoon/hotkeys.conf"; saved=""
[ -f "$conf" ] && { saved="$(mktemp)"; cp "$conf" "$saved"; }
printf '# comment\nL  me+later@x.com  Later\n' > "$conf"
out=$(upd "$d")
check "conf hotkey added"          'grep -q "key = \"L\", label = \"Later\", to = \"me+later@x.com\"" "$d/forward-and-archive-hotkeys.lua"'
if [ -n "$saved" ]; then mv "$saved" "$conf"; else rm -f "$conf"; fi

echo "dry run writes nothing"
d=$(fresh); out=$(upd "$d" --dry-run F=a@x.com)
check "no files created"           '[ -z "$(ls -A "$d")" ]'
check "says what it would append"  'echo "$out" | grep -q "(dry run) append"'

echo "rejects bad input"
d=$(fresh)
check "bad address refused"        '! upd "$d" F=not-an-address >/dev/null 2>&1'
check "quote in label refused"     '! upd "$d" "F=a@x.com=Bad\"Label" >/dev/null 2>&1'

echo; echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
