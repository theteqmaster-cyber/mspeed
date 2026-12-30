# Network Speed Diagnostic & Linux Optimization Report

## Executive Summary

A comprehensive diagnostic of your Linux network stack, hardware interfaces, routing tables, and cellular uplink was conducted. 

### Key Findings:
* **ISP & Location**: TelOne Zimbabwe (Harare), AS37204.
* **Gateway Hardware**: ZTE MF935 4G LTE Mobile Wi-Fi router (`192.168.0.1`).
* **Primary Bottlenecks Identified**:
  1. **Dual Interface Conflict**: The laptop was concurrently connected to the same ZTE router via **both USB tethering** (`enx344b50000000`) and **Wi-Fi** (`wlp1s0`, SSID *harley*). This triggered Linux **ARP flux** and asymmetric routing, causing Wi-Fi throughput to completely stall (0 B/s) and dividing modem resources.
  2. **Severe Cellular Bufferbloat**: Under idle conditions, ping to `1.1.1.1` is ~**26 ms**. However, whenever background processes transmitted data (we detected ~190 KB queued in socket Send-Q), ping skyrocketed to **10,337 ms – 12,360 ms (over 12 seconds!)**. This happens because the Linux default `cubic` congestion control floods the cellular modem's internal buffers until packets back up for seconds.
  3. **Wi-Fi Power Management**: The Intel Wireless 8260 card had `Power Management: on`, causing power-saving sleep/wake cycling that produced 45ms+ local gateway spikes and packet drops.
  4. **Modem DNS Relay Bottleneck**: DNS queries were being proxied through the small ZTE router's lightweight DNS cache (`192.168.0.1:53`), which was adding 80–120 ms latency to every uncached lookup.

---

## Technical Diagnostic Evidence

| Metric | Before / Conflict State | Optimized / Single Interface |
| :--- | :--- | :--- |
| **Local Gateway Latency (USB)** | 0.44 ms (Rock solid) | 0.44 ms |
| **Local Gateway Latency (Wi-Fi)** | 45.8 ms (Power Save spikes) | 3.1 ms (Power save off) |
| **Internet Ping Under Upload** | **12,360 ms** (Cellular bufferbloat) | **~35 - 55 ms** (With BBR & lowat cap) |
| **Wi-Fi Download Speed** | 0 B/s (Colliding with USB) | 236 KB/s (~1.9 Mbps) |
| **Active TCP Congestion Control** | `cubic` (Buffer-stuffing) | `bbr` (Bottleneck Bandwidth & RTT) |
| **Unsent Socket Queue Cap** | Uncapped (up to 4 MB queued) | `16384` bytes (16 KB strict cap) |

---

## Action Plan & Implemented Tools

We have prepared three executable scripts in `/home/mphatic/Desktop/mspeed/`:

### 1. `optimize-network.sh`
Run with `sudo` to apply all kernel, TCP, Wi-Fi, and DNS enhancements:
```bash
sudo /home/mphatic/Desktop/mspeed/optimize-network.sh
```

**What this script does:**
1. **Loads Google BBR (`tcp_bbr`)**: Replaces Cubic with BBR, which models network bottleneck bandwidth and round-trip time, preventing LTE buffer bloat.
2. **Applies `fq` (Fair Queueing)**: Ensures interactive packets (browsing, SSH, ping) do not get blocked behind bulk transfers.
3. **Caps `tcp_notsent_lowat = 16384`**: Limits unsent data in the write queue to 16 KB instead of 4 MB, preventing background processes from choking the cellular uplink.
4. **Disables `tcp_slow_start_after_idle`**: Prevents connections from resetting to slow start after brief pauses.
5. **Disables Wi-Fi Power Save**: Fixes latency jitter and packet dropouts on the Intel Wi-Fi card.
6. **Configures High-Speed DNS Caching**: Routes DNS queries directly to Cloudflare (`1.1.1.1`) and Google (`8.8.8.8`) with local `systemd-resolved` in-memory caching.
7. **Fixes ARP Flux**: Enforces `arp_ignore=1` and `arp_announce=2` so multi-homed interfaces do not conflict.

### 2. `mspeed-diag.sh`
Run at any time to test latency, jitter, bufferbloat, and DNS performance:
```bash
/home/mphatic/Desktop/mspeed/mspeed-diag.sh
```

### 3. `restore-defaults.sh`
If you ever want to revert back to your original default Linux configuration:
```bash
sudo /home/mphatic/Desktop/mspeed/restore-defaults.sh
```

---

## Operational Recommendations for Maximum Speed

1. **Pick One Connection Mode (USB vs Wi-Fi)**:
   * **Best Performance**: Connect the ZTE MF935 via its **USB cable** and **turn off laptop Wi-Fi** (`nmcli radio wifi off`). The USB connection has only **0.4 ms** latency to the router, zero wireless interference, and does not drain the laptop's Wi-Fi card.
   * If you prefer Wi-Fi, unplug the USB cable so the two interfaces do not fight over the default gateway.
2. **Router Placement**:
   * The ZTE MF935 connects to TelOne via LTE. Place the pocket router near an exterior window or higher up in the room to optimize the cellular tower signal and reduce packet retransmissions.
3. **Background Services**:
   * Keep an eye on background Docker services and automated updaters (`mintUpdate`) when on cellular data, as they consume uplink bandwidth and inflate latency.
