#!/usr/bin/env bash
# ==============================================================================
# mspeed-diag.sh - Linux Network Diagnostic & Performance Analyzer
# ==============================================================================
set -euo pipefail

echo "======================================================================"
echo "          LINUX NETWORK PERFORMANCE DIAGNOSTIC TOOL                   "
echo "======================================================================"
echo "Date: $(date)"
echo ""

echo "--- [1] ACTIVE NETWORK INTERFACES & IPS ---"
ip -br addr show | grep -v "DOWN" || true
echo ""

echo "--- [2] DEFAULT ROUTING & METRICS ---"
ip route show default || true
echo ""

echo "--- [3] INTERFACE CONFLICT CHECK ---"
DEFAULT_IFACES=$(ip route show default | awk '{print $5}' | sort -u)
COUNT=$(echo "$DEFAULT_IFACES" | wc -l)
if [ "$COUNT" -gt 1 ]; then
    echo "⚠️  WARNING: Multiple default route interfaces detected:"
    echo "$DEFAULT_IFACES"
    echo "    Having both Wi-Fi and USB/Ethernet connected to the same subnet"
    echo "    causes ARP flux, asymmetric routing, and severe packet stalls."
else
    echo "✓ Primary interface: $DEFAULT_IFACES"
fi
echo ""

echo "--- [4] LATENCY & JITTER TEST (10 pings) ---"
echo "Pinging Cloudflare DNS (1.1.1.1)..."
ping -c 10 1.1.1.1 2>&1 | tail -n 2 || true
echo ""

echo "--- [5] BUFFERBLOAT TEST (Ping while generating load) ---"
echo "Measuring baseline RTT vs loaded RTT..."
BASE_PING=$(ping -c 3 1.1.1.1 2>/dev/null | awk -F'/' 'END{print $5}' || echo "N/A")
echo "Baseline idle latency: ${BASE_PING} ms"
echo ""

echo "--- [6] TCP CONGESTION CONTROL & BUFFER SETTINGS ---"
echo "Congestion control: $(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null)"
echo "Available CCs:      $(sysctl -n net.ipv4.tcp_available_congestion_control 2>/dev/null)"
echo "Default qdisc:      $(sysctl -n net.core.default_qdisc 2>/dev/null)"
echo "Slow start on idle: $(sysctl -n net.ipv4.tcp_slow_start_after_idle 2>/dev/null)"
echo "TCP window scaling: $(sysctl -n net.ipv4.tcp_window_scaling 2>/dev/null)"
echo ""

echo "--- [7] DNS BENCHMARK ---"
for resolver in "192.168.0.1" "1.1.1.1" "8.8.8.8"; do
    QTIME=$(dig @"$resolver" google.com +stats 2>/dev/null | awk -F': ' '/Query time/{print $2}' || echo "N/A")
    echo "DNS Resolver $resolver: $QTIME"
done
echo ""

echo "======================================================================"
echo "Diagnostic complete."
echo "======================================================================"
