#!/bin/bash
# Mo duong ham Cloudflare (quick tunnel) cho panel: tao 1 link https
# *.trycloudflare.com tro ve http://127.0.0.1:$PORT tren VPS nay.
# Khong can IP rieng, khong can mo cong, khong can /dev/net/tun.
# Link DOI MOI moi lan duong ham khoi dong lai -> link hien tai luon
# duoc ghi vao file tunnel-url.txt (xem bang: bash link.sh).
#
# Thuong khong can chay file nay bang tay: start-panel.sh tu chay no.
# Chay tay (cua so hien tai, Ctrl+C de tat):  bash tunnel.sh
cd "$(dirname "$(readlink -f "$0")")"
D=$(pwd)
PORT="${PORT:-8080}"
CF="$D/bin/cloudflared"
[ -x "$CF" ] || CF=$(command -v cloudflared 2>/dev/null)
if [ -z "$CF" ]; then echo "[LOI] Chua co cloudflared - chay: bash install.sh"; exit 1; fi
mkdir -p "$D/logs"
LOG="$D/logs/tunnel.log"
URLF="$D/tunnel-url.txt"
while true; do
    : > "$LOG.cur"
    echo "[$(date '+%F %T')] khoi dong duong ham -> http://127.0.0.1:$PORT" >> "$LOG"
    # --protocol http2: di qua TCP 443 (nhieu container chan UDP/QUIC).
    "$CF" tunnel --no-autoupdate --protocol http2 --url "http://127.0.0.1:$PORT" > "$LOG.cur" 2>&1 &
    CPID=$!
    URL=""
    for i in $(seq 1 60); do
        URL=$(grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' "$LOG.cur" | grep -v '^https://api\.' | head -1)
        [ -n "$URL" ] && break
        kill -0 $CPID 2>/dev/null || break
        sleep 1
    done
    if [ -n "$URL" ]; then
        echo "$URL" > "$URLF"
        [ -s "$D/github-token" ] && bash "$D/github-link.sh" "$URL" > /dev/null 2>&1 &
        echo "[$(date '+%F %T')] LINK PANEL: $URL" | tee -a "$LOG"
    else
        echo "[$(date '+%F %T')] khong lay duoc link (xem $LOG.cur)" | tee -a "$LOG"
    fi
    wait $CPID
    tail -20 "$LOG.cur" >> "$LOG"
    rm -f "$URLF"
    echo "[$(date '+%F %T')] duong ham bi tat, 10 giay nua mo lai (link se doi)" | tee -a "$LOG"
    sleep 10
done
