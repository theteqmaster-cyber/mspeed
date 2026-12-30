#!/usr/bin/env bash
# ==============================================================================
# restore-defaults.sh - Revert Linux Network & TCP Optimizations
# ==============================================================================
set -euo pipefail

if [ "$EUID" -ne 0 ]; then
    echo "⚠️  Please run this script with sudo: sudo ./restore-defaults.sh"
    exit 1
fi

echo "Reverting network optimizations to default system settings..."

# Remove custom configurations
rm -f /etc/sysctl.d/99-network-optimizations.conf
rm -f /etc/modules-load.d/bbr.conf
rm -f /etc/NetworkManager/conf.d/default-wifi-powersave-on.conf
rm -f /etc/systemd/resolved.conf.d/dns.conf

# Reset MTU back to 1500
for iface in $(ip -o link show | awk -F': ' '{print $2}' | grep -E "^(wlp|enx|eth|enp)"); do
    ip link set dev "$iface" mtu 1500 2>/dev/null || true
done

# Reload system defaults
sysctl --system >/dev/null
systemctl restart systemd-resolved 2>/dev/null || true
systemctl restart NetworkManager 2>/dev/null || true

echo "✓ Defaults restored successfully."
