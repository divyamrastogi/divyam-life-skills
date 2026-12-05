#!/usr/bin/env bash
# kindle-delivery — send books to ALL household Kindle devices via Send-to-Kindle email (gog Gmail CLI)
# Usage: bash scripts/send_to_kindle.sh [--only name1,name2] <file-or-folder> [more...]
#        (no files = send everything in the inbox folder from config.json)
#        Default: sends to EVERY device in config.json (Deeksha's rule: "send to all")
set -euo pipefail

SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG="$SKILL_DIR/config.json"
[ -f "$CONFIG" ] || { echo "❌ No config.json — copy config.example.json and fill in device addresses"; exit 1; }

SENDER="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("sender_account",""))' "$CONFIG")"
INBOX="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("inbox","~/kindle-inbox"))' "$CONFIG")"

GOG_ACCT=()
if [ -n "$SENDER" ]; then GOG_ACCT=(--account "$SENDER"); fi

# parse args
ONLY=""
declare -a FILES=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --only) ONLY="$2"; shift 2 ;;
    -h|--help) echo "Usage: send_to_kindle.sh [--only device-name,device-name2] <file-or-folder> [more...]"; exit 0 ;;
    *) FILES+=("$1"); shift ;;
  esac
done

# no files given -> inbox folder
if [ "${#FILES[@]}" -eq 0 ]; then
  INBOX_X="${INBOX/#\~/$HOME}"
  if [ -d "$INBOX_X" ]; then
    while IFS= read -r f; do FILES+=("$f"); done < <(find "$INBOX_X" -type f ! -name ".*" | sort)
  fi
fi
if [ "${#FILES[@]}" -eq 0 ]; then echo "📚 No book files found (args or inbox: $INBOX)"; exit 0; fi

# build target list from config (name<TAB>email)
TARGETS_TMP="$(mktemp)"
trap 'rm -f "$TARGETS_TMP"' EXIT
python3 -c 'import json,sys
c = json.load(open(sys.argv[1]))
for k, v in c.get("kindle_emails", {}).items():
    print(k + "\t" + v)' "$CONFIG" > "$TARGETS_TMP"

declare -a NAMES=()
declare -a EMAILS=()
while IFS=$'\t' read -r name email; do
  if [ -n "$ONLY" ]; then
    case ",$ONLY," in *",${name},"*) ;; *) continue ;; esac
  fi
  NAMES+=("$name")
  EMAILS+=("$email")
done < "$TARGETS_TMP"

if [ "${#EMAILS[@]}" -eq 0 ]; then echo "❌ No matching Kindle targets for --only='$ONLY'"; exit 1; fi
echo "🎯 Devices (${#EMAILS[@]}): ${NAMES[*]}"
echo ""

OK=0
FAIL=0
EXT_RE='\.(epub|pdf|docx?|txt|rtf|html?|jpe?g|png)$'
MAX=$((50*1024*1024))

for f in "${FILES[@]}"; do
  name="$(basename "$f")"
  f="${f/#\~/$HOME}"
  if [ ! -f "$f" ]; then echo "⏭ skip (missing): $name"; continue; fi
  if ! echo "$name" | grep -iqE "$EXT_RE"; then echo "⏭ skip (unsupported type): $name"; continue; fi
  size="$(stat -f %z "$f" 2>/dev/null || echo 0)"
  if [ "$size" -gt "$MAX" ]; then echo "⏭ skip (>50MB): $name"; continue; fi

  for i in "${!EMAILS[@]}"; do
    email="${EMAILS[$i]}"
    target="${NAMES[$i]}"
    printf "📨 %-22s → %s\n" "$name" "$target"
    if gog gmail send "${GOG_ACCT[@]+"${GOG_ACCT[@]}"}" --to "$email" \
        --subject "Kindle delivery: $name" \
        --attach "$f" \
        --body-file - <<'EOF'
Sent by the kindle-delivery skill (OpenClaw). Amazon ignores this text.
EOF
    then OK=$((OK+1))
    else FAIL=$((FAIL+1)); echo "   ❌ FAILED to $target — check Amazon approved-sender rejection email in the Gmail inbox"
    fi
  done
done

echo ""
echo "📚 Done — sends: $OK, failed: $FAIL"
if [ "$OK" -gt 0 ]; then echo "Books usually appear on each device within ~5 min (wifi on). Amazon also emails a confirmation/receipt per device to the sender inbox."
fi
