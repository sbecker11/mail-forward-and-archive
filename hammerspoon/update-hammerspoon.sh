#!/usr/bin/env bash
# Updates the Forward and Archive files in ~/.hammerspoon and appends any
# hotkeys that aren't there yet. Existing hotkeys are never changed or removed.
#
# Usage:
#   ./hammerspoon/update-hammerspoon.sh                  # hotkeys from hammerspoon/hotkeys.conf
#   ./hammerspoon/update-hammerspoon.sh P=you+political@example.com=Political
#   ./hammerspoon/update-hammerspoon.sh --dry-run        # show what would change
#
# What it does:
#   1. Refreshes ~/.hammerspoon/forward-and-archive.{applescript,lua} from the
#      repo (keeping your destAddress; old copies saved as .bak).
#   2. Creates ~/.hammerspoon/forward-and-archive-hotkeys.lua if missing,
#      carrying over the hotkeys your previous forward-and-archive.lua bound.
#   3. Appends each requested hotkey whose key isn't in that file yet. A key
#      that's already bound to a different address is reported, not changed.
#   4. Makes sure init.lua loads the module, then reloads Hammerspoon.
#
# Env: HS_DIR (default ~/.hammerspoon), HOTKEYS_CONF (default hammerspoon/hotkeys.conf).
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
HS_DIR="${HS_DIR:-$HOME/.hammerspoon}"
SRC_SCRIPT="$REPO_DIR/src/forward-and-archive.applescript"
SRC_LUA="$REPO_DIR/hammerspoon/forward-and-archive.lua"
CONF="${HOTKEYS_CONF:-$REPO_DIR/hammerspoon/hotkeys.conf}"
DEST_SCRIPT="$HS_DIR/forward-and-archive.applescript"
DEST_LUA="$HS_DIR/forward-and-archive.lua"
HOTKEYS="$HS_DIR/forward-and-archive-hotkeys.lua"
INIT_LUA="$HS_DIR/init.lua"
REQUIRE_LINE='require("forward-and-archive")'

DRY_RUN=0
RELOAD=1
WANT=()   # "KEY|ADDRESS|LABEL"

die() { echo "✗ $*" >&2; exit 1; }

add_want() {  # key address [label]
  local key="$1" addr="$2" label="${3:-}"
  [[ "$key" =~ ^[A-Za-z0-9]+$ ]] || die "bad key '$key' (letters/digits only)"
  [[ "$addr" == *@* ]] || die "bad address '$addr' for key $key"
  case "$addr$label" in *'"'*|*'\'*|*'|'*) die "address/label may not contain \" \\ or |" ;; esac
  WANT+=("$(printf '%s' "$key" | tr '[:lower:]' '[:upper:]')|$addr|${label:-$key}")
}

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    --no-reload) RELOAD=0 ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *=*)
      key="${arg%%=*}"; rest="${arg#*=}"
      if [[ "$rest" == *=* ]]; then add_want "$key" "${rest%%=*}" "${rest#*=}"; else add_want "$key" "$rest"; fi ;;
    *) die "unknown argument '$arg' (try --help)" ;;
  esac
done

if [ ${#WANT[@]} -eq 0 ] && [ -f "$CONF" ]; then
  while read -r key addr label; do
    [[ -z "${key:-}" || "$key" == \#* ]] && continue
    add_want "$key" "${addr:-}" "${label:-}"
  done < "$CONF"
fi

run() { if [ "$DRY_RUN" -eq 1 ]; then echo "  (dry run) $*"; else "$@"; fi; }
backup() { [ -f "$1" ] && run cp "$1" "$1.bak" || true; }

[ "$DRY_RUN" -eq 1 ] && echo "Dry run — nothing will be written."
run mkdir -p "$HS_DIR"

# 1a. AppleScript, keeping the installed destAddress.
local_dest=""
[ -f "$DEST_SCRIPT" ] && local_dest="$(sed -n 's/^property destAddress : "\(.*\)"$/\1/p' "$DEST_SCRIPT" | head -1)"
tmp_script="$(mktemp)"; trap 'rm -f "$tmp_script"' EXIT
if [ -n "$local_dest" ]; then
  sed -e "s|^property destAddress : .*|property destAddress : \"$local_dest\"|" "$SRC_SCRIPT" > "$tmp_script"
else
  cp "$SRC_SCRIPT" "$tmp_script"
fi
if [ -f "$DEST_SCRIPT" ] && cmp -s "$tmp_script" "$DEST_SCRIPT"; then
  echo "✓ AppleScript up to date"
else
  backup "$DEST_SCRIPT"; run cp "$tmp_script" "$DEST_SCRIPT"; echo "✓ AppleScript updated (destAddress: ${local_dest:-repo default})"
fi

# 2. Hotkeys file: create once, migrating what the old module bound.
entries=""
if [ ! -f "$HOTKEYS" ]; then
  if [ -f "$DEST_LUA" ]; then
    # Two-hotkey copies (M.bindings) list entries as { key = "X", ..., to = "..." }.
    entries="$(grep -E '^[[:space:]]*\{[[:space:]]*key[[:space:]]*=' "$DEST_LUA" | grep -E 'to[[:space:]]*=[[:space:]]*"' || true)"
    # Original single-hotkey copies have M.key = "X" and forward to destAddress.
    if [ -z "$entries" ]; then
      old_key="$(sed -n 's/^M\.key[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "$DEST_LUA" | head -1)"
      if [ -n "$old_key" ] && [ -n "$local_dest" ]; then
        entries="  { key = \"$old_key\", label = \"Forward\", to = \"$local_dest\" },"
      fi
    fi
  fi
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "  (dry run) create $HOTKEYS"
  else
    {
      echo "-- Forward and Archive hotkeys (Ctrl-Option-Cmd + key unless an entry sets mods)."
      echo "-- update-hammerspoon.sh appends here and never changes existing entries."
      echo "return {"
      [ -n "$entries" ] && printf '%s\n' "$entries" | sed -E 's/^[[:space:]]*/  /'
      echo "}"
    } > "$HOTKEYS"
  fi
  echo "✓ Created $(basename "$HOTKEYS")$([ -n "$entries" ] && echo " (kept $(printf '%s\n' "$entries" | wc -l | tr -d ' ') existing hotkey(s))")"
fi

# 1b. Lua module (safe to overwrite now that hotkeys live in their own file).
if [ -f "$DEST_LUA" ] && cmp -s "$SRC_LUA" "$DEST_LUA"; then
  echo "✓ Lua module up to date"
else
  backup "$DEST_LUA"; run cp "$SRC_LUA" "$DEST_LUA"; echo "✓ Lua module updated"
fi

# 3. Append missing hotkeys.
added=0
for w in "${WANT[@]+"${WANT[@]}"}"; do
  IFS='|' read -r key addr label <<< "$w"
  if [ -f "$HOTKEYS" ]; then current="$(cat "$HOTKEYS")"; else current="${entries:-}"; fi  # dry run: file not created yet
  existing="$(printf '%s\n' "$current" | grep -iE "key[[:space:]]*=[[:space:]]*\"$key\"" || true)"
  if [ -n "$existing" ]; then
    if printf '%s' "$existing" | grep -qF "\"$addr\""; then
      echo "✓ ⌃⌥⌘$key already present → $addr"
    else
      echo "! ⌃⌥⌘$key already bound to something else — left unchanged:"
      echo "    $(printf '%s' "$existing" | head -1 | sed -E 's/^[[:space:]]*//')"
    fi
    continue
  fi
  line="  { key = \"$key\", label = \"$label\", to = \"$addr\" },"
  if [ "$DRY_RUN" -eq 1 ]; then
    echo "  (dry run) append $line"
  else
    last="$(grep -n '^}' "$HOTKEYS" | tail -1 | cut -d: -f1)"
    [ -n "$last" ] || die "$HOTKEYS has no closing '}' — fix it by hand"
    awk -v n="$last" -v l="$line" 'NR==n{print l} {print}' "$HOTKEYS" > "$HOTKEYS.tmp" && mv "$HOTKEYS.tmp" "$HOTKEYS"
  fi
  echo "+ ⌃⌥⌘$key → $addr ($label)"
  added=$((added + 1))
done
[ ${#WANT[@]} -eq 0 ] && echo "  (no hotkeys requested — create hammerspoon/hotkeys.conf or pass KEY=ADDRESS)"

# 4. init.lua and reload.
if [ -f "$INIT_LUA" ] && grep -qF "$REQUIRE_LINE" "$INIT_LUA"; then
  echo "✓ init.lua already loads forward-and-archive"
elif [ "$DRY_RUN" -eq 1 ]; then
  echo "  (dry run) add $REQUIRE_LINE to init.lua"
else
  printf '\n-- Forward and Archive (Apple Mail)\n%s\n' "$REQUIRE_LINE" >> "$INIT_LUA"
  echo "✓ Added $REQUIRE_LINE to init.lua"
fi

if [ "$DRY_RUN" -eq 0 ] && [ "$RELOAD" -eq 1 ]; then
  if command -v hs >/dev/null 2>&1 && hs -c 'hs.reload()' >/dev/null 2>&1; then
    echo "✓ Reloaded Hammerspoon"
  else
    echo "→ Reload Hammerspoon: menu-bar icon → Reload Config"
  fi
fi
echo "Done: $added hotkey(s) added."
