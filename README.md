# MSpeed — Linux Cellular & Wi-Fi Network Optimization Toolkit

Diagnostic reports and Linux kernel/interface tuning scripts built to eliminate severe 4G LTE bufferbloat (12,360 ms → ~35–55 ms), Intel Wi-Fi power-save spikes, and dual-interface ARP flux on TelOne Zimbabwe uplinks.

## Included Scripts
- `mspeed-diag.sh` — Full Linux interface, routing, socket Send-Q, DNS, and bufferbloat diagnostic runner.
- `optimize-network.sh` — Applies TCP BBR congestion control, `tcp_notsent_lowat` caps, `fq` qdisc, Wi-Fi power-save disable, and direct low-latency DNS.
- `telone-keepalive.sh` — Lightweight uplink keepalive script to prevent idle cellular radio dormancy drops.
- `restore-defaults.sh` — Cleanly reverts sysctl and interface parameters back to stock Linux defaults.
- `NETWORK_SPEED_DIAGNOSIS_AND_FIXES.md` — Full benchmark report with before/after telemetry.

---

*Built by **Mphathisi Ndlovu** (`Teqmaster` / `Mphatic`) under **M.P.A.S** · [mphathisi.com](https://mphathisi.com) · [iDevMight29K](https://idevmight29k.vercel.app) · [@theteqmaster-cyber](https://github.com/theteqmaster-cyber)*
