#!/usr/bin/env bash
# ==============================================================================
# optimize-network.sh - Apply Linux Kernel, TCP, Wi-Fi & DNS Optimizations
# Tailored for TelOne Blaze LTE (Zimbabwe) & ZTE MF935 Modem Stability
# ==============================================================================
set -euo pipefail

if [ "$EUID" -ne 0 ]; then
    echo "⚠️  Please run this script with sudo: sudo ./optimize-network.sh"
    exit 1
fi

echo "======================================================================"
echo "      APPLYING TELONE LTE STABILITY & PERFORMANCE OPTIMIZATIONS       "
echo "======================================================================"

# 1. LOAD BBR CONGESTION CONTROL
echo "[1/6] Enabling BBR TCP Congestion Control..."
if modprobe tcp_bbr 2>/dev/null; then
    echo "tcp_bbr" > /etc/modules-load.d/bbr.conf
    echo "✓ BBR kernel module loaded and scheduled for boot"
else
    echo "⚠️  Kernel does not support tcp_bbr module, using cubic with tuned buffers."
fi

# 2. WRITE TUNED SYSCTL CONFIGURATION (ANTI-DISCONNECT & BUFFERBLOAT)
echo "[2/6] Applying TCP, Bufferbloat, and Anti-Disconnect Kernel Tuning..."
cat << 'EOF' > /etc/sysctl.d/99-network-optimizations.conf
# 1. Congestion Control & Queue Discipline
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr

# 2. Prevent Slow Start Stalls
net.ipv4.tcp_slow_start_after_idle = 0

# 3. Mitigate Bufferbloat on cellular uplink (limit unsent queue to 16KB)
net.ipv4.tcp_notsent_lowat = 16384

# 4. Anti-CGNAT Disconnect / Aggressive Keepalive
# TelOne drops idle NAT sessions after 30-60s. These settings keep sockets alive.
net.ipv4.tcp_keepalive_time = 30
net.ipv4.tcp_keepalive_intvl = 5
net.ipv4.tcp_keepalive_probes = 3
net.ipv4.tcp_retries2 = 8
net.ipv4.tcp_syn_retries = 3

# 5. TCP Fast Open & Window Scaling
net.ipv4.tcp_fastopen = 3
net.ipv4.tcp_window_scaling = 1
net.ipv4.tcp_sack = 1
net.ipv4.tcp_timestamps = 1

# 6. Path MTU Probing (solves packet drops behind cellular/NAT firewalls)
net.ipv4.tcp_mtu_probing = 1

# 7. Strict ARP Filtering (prevents route conflicts when multi-homed)
net.ipv4.conf.all.arp_ignore = 1
net.ipv4.conf.all.arp_announce = 2
net.ipv4.conf.default.arp_ignore = 1
net.ipv4.conf.default.arp_announce = 2
net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.default.rp_filter = 1

# 8. Optimized Buffer Memory for LTE
net.core.rmem_max = 8388608
net.core.wmem_max = 8388608
net.ipv4.tcp_rmem = 4096 87380 8388608
net.ipv4.tcp_wmem = 4096 65536 8388608
net.core.netdev_max_backlog = 5000
net.core.somaxconn = 4096
EOF

sysctl --system >/dev/null
echo "✓ Sysctl parameters applied successfully"

# 3. SET OPTIMAL MTU FOR CELLULAR (1420 to prevent packet fragmentation)
echo "[3/6] Setting MTU to 1420 (Optimal for TelOne LTE GTP tunneling)..."
for iface in $(ip -o link show | awk -F': ' '{print $2}' | grep -E "^(wlp|enx|eth|enp)"); do
    if ip link set dev "$iface" mtu 1420 2>/dev/null; then
        echo "✓ Set MTU 1420 on $iface"
    fi
done

# 4. DISABLE WI-FI POWER SAVING (ELIMINATES LATENCY SPIKES & JITTER)
echo "[4/6] Disabling Wi-Fi Power Management..."
mkdir -p /etc/NetworkManager/conf.d/
cat << 'EOF' > /etc/NetworkManager/conf.d/default-wifi-powersave-on.conf
[connection]
# 2 = disable power save, 3 = enable power save
wifi.powersave = 2
EOF

for wdev in $(iw dev 2>/dev/null | awk '$1=="Interface"{print $2}'); do
    iw dev "$wdev" set power_save off 2>/dev/null && echo "✓ Disabled power saving on $wdev" || true
done

# 5. CONFIGURE FAST SYSTEMD DNS RESOLVER WITH CACHING
echo "[5/6] Optimizing DNS (Cloudflare + Google with local caching)..."
mkdir -p /etc/systemd/resolved.conf.d/
cat << 'EOF' > /etc/systemd/resolved.conf.d/dns.conf
[Resolve]
DNS=1.1.1.1#cloudflare-dns.com 8.8.8.8#dns.google 1.0.0.1 8.8.4.4
FallbackDNS=9.9.9.9 149.112.112.112
Domains=~.
DNSSEC=allow-downgrade
DNSOverTLS=opportunistic
Cache=yes
EOF

systemctl restart systemd-resolved 2>/dev/null && echo "✓ systemd-resolved restarted with high-speed DNS caching" || true

# 6. VERIFY CONGESTION CONTROL
echo "[6/6] Active Congestion Control:"
sysctl net.ipv4.tcp_congestion_control
sysctl net.core.default_qdisc

echo ""
echo "======================================================================"
echo "          TELONE LTE OPTIMIZATIONS APPLIED SUCCESSFULLY!              "
echo "======================================================================"
echo "To keep the tower connection alive 24/7, run in a terminal:"
echo "    ./telone-keepalive.sh"
echo "To revert anytime, run: sudo ./restore-defaults.sh"
echo "To check performance, run: ./mspeed-diag.sh"
