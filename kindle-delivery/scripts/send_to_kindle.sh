#!/usr/bin/env bash
# kindle-delivery — send books to Deeksha's Kindle via Send-to-Kindle email (gog Gmail CLI)
# Usage: bash scripts/send_to_kindle.sh <file-or-folder> [more...]
#        (no args = send everything in the inbox folder from config.json)
set -euo pipefail

SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG="$SKILL_DIR/config.json"
[ -f "$CONFIG" ] || { echo "❌ No config.json — copy config.example.json and fill kindle_email"; exit 1; }

eval "$(python3 - "$CONFIG" <<'PY'
import json, sys, shlex
c = json.load(open(sys.argv[1]))
print(f"KINDLE={shlex.quote(c['kindle_email'])}")
print(f"SENDER={shlex.quote(c.get('sender_account',''))}")
print(f"INBOX={shlex.quote(c.get('inbox','~/kindle-inbox'))}")
PY
)"

GOG_ACCT=()
[ -n "$SENDER" ] && GOG_ACCT=(--account "$SENDER")

# collect files
declare -a FILES=()
if [ "$#" -eq 0 ]; then
  INBOX="${INBOX/#\~/$HOME}"
  [ -d "$INBOX" ] && while IFS= read -r f; do FILES+=("$f"); done < <(find "$INBOX" -type f ! -name ".*" | sort)
else
  for arg in "$@"; do
    arg="${arg/#\~/$HOME}"
    if [ -d "$arg" ]; then
      while IFS= read -r f; do FILES+=("$f"); done < <(find "$arg" -type f ! -name ".*" | sort)
    else
      FILES+=("$arg")
    fi
  done
fi

[ "${#FILES[@]}" -gt 0 ] || { echo "📚 No book files found (args or inbox: $INBOX)"; exit 0; }

OK=0; SKIP=0
EXT_RE='\.(epub|pdf|docx?|txt|rtf|html?|jpe?g|png)$'
MAX=$((50*1024*1024))

for f in "${FILES[@]}"; do
  name="$(basename "$f")"
  if [ ! -f "$f" ]; then echo "⏭ skip (missing): $name"; SKIP=$((SKIP+1)); continue; fi
  if ! echo "$name" | grep -iqE "$EXT_RE"; then echo "⏭ skip (unsupported type): $name"; SKIP=$((SKIP+1)); continue; fi
  size=$(stat -f %z "$f" 2>/dev/null || echo 0)
  if [ "$size" -gt "$MAX" ]; then echo "⏭ skip (>50MB): $name"; SKIP=$((SKIP+1)); continue; fi
  echo "📨 sending: $name → $KINDLE"
  if gog gmail send "${GOG_ACCT[@]}" --to "$KINDLE" \
      --subject "Kindle delivery: $name" \
      --attach "$f" \
      --body-file - <<'EOF'
Sent by the kindle-delivery skill (OpenClaw). Amazon ignores this text.
EOF
  then OK=$((OK+1)); echo "✅ sent: $name"
  else echo "❌ FAILED: $name (check approval of sender in Amazon Personal Document Settings)"; SKIP=$((SKIP+1)); fi
done

echo ""
echo "📚 Done — sent: $OK, skipped/failed: $SKIP"
[ "$OK" -gt 0 ] && echo "Books usually appear on the Kindle within ~5 minutes (wifi on). Check Amazon's rejection email in the Gmail inbox if any failed."
