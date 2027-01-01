# Network

## Current state

```txt
ISP ONT → OPNsense VM (2 NICs) → Access point → Clients / homelab services
```

| Item | Value |
|---|---|
| Addressing | Flat `192.168.0.0/24` |
| Routing / firewall | OPNsense (virtualized, fully in-path) |
| DHCP / DNS | OPNsense Dnsmasq DNS & DHCP, with host entries for static reservations and local names |
| Wireless | Standalone access point behind OPNsense (replaced the ISP's combo router/AP, which didn't work with OPNsense) |
| Discovery | Full nmap sweep of the subnet on 2026-12-11. All servers identified; static DHCP reservations planned |
| Inbound WAN ports | **None.** Remote access is through outbound tunnels only ([architecture](../architecture/README.md#remote-access)) |

## Target: segmented `10.10.0.0/16`

Each zone gets a `/24` that matches its VLAN ID.

**Goals:** clear security boundaries, smaller broadcast domains, isolation of untrusted devices, room to grow, and a realistic enterprise topology.

| VLAN | Zone | Subnet | Purpose | Example systems |
|---|---|---|---|---|
| 10 | Management | `10.10.10.0/24` | Trusted admin network | Proxmox, PBS, OPNsense management, future switch management |
| 20 | Servers | `10.10.20.0/24` | Application and infrastructure workloads | Reverse proxy, Grafana, auth services, game servers, automation |
| 30 | Storage | `10.10.30.0/24` | Storage services | TrueNAS, NFS, SMB, backup storage |
| 40 | Kubernetes | `10.10.40.0/24` | Reserved for future Kubernetes workloads | — |
| 50 | IoT | `10.10.50.0/24` | Untrusted smart devices; internet only | Smart home devices |
| 60 | Guest | `10.10.60.0/24` | Guest internet only, no internal access | Visitor devices |
| 70 | Experimental | `10.10.70.0/24` | High-risk, fully isolated testing | Malware analysis, security testing, untrusted containers, TOR routing, experimental AI |

Per-zone rules: [firewall-rules.md](firewall-rules.md)

## Migration status

| Step | Status |
|---|---|
| VLAN + subnet plan | Done |
| Firewall rule design (all zones) | Done (2026-06-01 / 06-04) |
| Physical migration to `10.10.0.0/16` | **Blocked.** Attempted 2026-06-06. Needs a managed switch (TP-Link TL-SG108E planned) and an access point that supports VLAN tagging |
| Virtual lab segments inside Proxmox | Planned. Doesn't need new hardware ([ADR-005](../decisions/ADR-005-virtual-lab-networks.md)) |
| DMZ for public-facing services | Planned |
