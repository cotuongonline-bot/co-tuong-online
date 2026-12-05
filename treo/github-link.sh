#!/bin/bash
# Ghi link Cloudflare hien tai len GitHub de trang co dinh
# https://cotuongonline-bot.github.io/co-tuong-online/treo/ tu chuyen toi panel.
# Can file github-token (ma truy cap GitHub, chi quyen ghi repo nay).
# tunnel.sh tu goi file nay moi khi link doi. Chay tay: bash github-link.sh
cd "$(dirname "$(readlink -f "$0")")"
D=$(pwd)
URL="${1:-$(cat "$D/tunnel-url.txt" 2>/dev/null)}"
TOKEN=$(tr -d ' \r\n' < "$D/github-token" 2>/dev/null)
LOG="$D/logs/github-link.log"; mkdir -p "$D/logs"
[ -z "$URL" ] && { echo "[$(date '+%F %T')] chua co link" >> "$LOG"; exit 1; }
[ -z "$TOKEN" ] && { echo "[$(date '+%F %T')] thieu file github-token" >> "$LOG"; exit 1; }
API="https://api.github.com/repos/cotuongonline-bot/co-tuong-online/contents/treo/link.txt"
B64=$(printf '%s\n' "$URL" | base64 -w0)
for i in 1 2 3 4 5 6; do
    SHA=$(curl -s -H "Authorization: Bearer $TOKEN" -H "Accept: application/vnd.github+json" "$API" | grep -m1 '"sha"' | sed -E 's/.*"sha": *"([0-9a-f]+)".*/\1/')
    BODY="{\"message\":\"link panel\",\"content\":\"$B64\"${SHA:+,\"sha\":\"$SHA\"}}"
    CODE=$(curl -s -o /dev/null -w '%{http_code}' -X PUT -H "Authorization: Bearer $TOKEN" -H "Accept: application/vnd.github+json" -d "$BODY" "$API")
    if [ "$CODE" = 200 ] || [ "$CODE" = 201 ]; then
        echo "[$(date '+%F %T')] OK $URL" >> "$LOG"; echo "[OK] da cap nhat link co dinh"; exit 0
    fi
    echo "[$(date '+%F %T')] loi HTTP $CODE (lan $i)" >> "$LOG"
    sleep 10
done
echo "[LOI] khong cap nhat duoc - xem $LOG"; exit 1
