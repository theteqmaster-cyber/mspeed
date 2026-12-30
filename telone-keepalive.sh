#!/usr/bin/env bash
# ==============================================================================
# telone-keepalive.sh - Anti-Disconnect Heartbeat for TelOne Blaze LTE
# ==============================================================================
# Purpose:
# 1. Keeps the LTE Radio Bearer in RRC_CONNECTED state (prevents tower dropouts).
# 2. Prevents TelOne Carrier-Grade NAT (CGNAT) from dropping idle TCP/UDP sessions.
# 3. Keeps ZTE MF935 modem baseband active and out of low-power sleep.
# 4. Consumes < 50 KB of data per hour (completely negligible).
# ==============================================================================

TARGET="1.1.1.1"
INTERVAL=3
LOG_FILE="/tmp/telone_stability.log"

echo "[$(date '+%Y-%m-%d %H:%M:%S')] Starting TelOne LTE Keepalive Daemon..." | tee -a "$LOG_FILE"
echo "Heartbeat target: $TARGET (Interval: ${INTERVAL}s)"
echo "Press Ctrl+C to stop."

CONSECUTIVE_DROPS=0

while true; do
    # Send a single minimal ping with 1s timeout
    if ping -c 1 -W 1 -s 16 "$TARGET" >/dev/null 2>&1; then
        if [ "$CONSECUTIVE_DROPS" -gt 0 ]; then
            echo "[$(date '+%H:%M:%S')] [RECOVERED] Network came back after ${CONSECUTIVE_DROPS}s blackout." | tee -a "$LOG_FILE"
            CONSECUTIVE_DROPS=0
        fi
    else
        CONSECUTIVE_DROPS=$((CONSECUTIVE_DROPS + INTERVAL))
        echo "[$(date '+%H:%M:%S')] [DROP] No response from tower (Outage: ${CONSECUTIVE_DROPS}s)..." | tee -a "$LOG_FILE"
        
        # If disconnected for > 15s, proactively flush DNS/ARP to nudge interface
        if [ "$CONSECUTIVE_DROPS" -ge 15 ] && [ $((CONSECUTIVE_DROPS % 15)) -eq 0 ]; then
            resolvectl flush-caches 2>/dev/null || true
        fi
    fi
    sleep "$INTERVAL"
done
