# Firewall Rule Design

Per-zone OPNsense rules for the [segmentation plan](README.md).
**Status:** designed 2026-06-01 / 2026-06-04. Not deployed yet (waiting on VLAN hardware).

> **Deployed today:** per-VM rules in the Proxmox firewall for internet-facing VMs ([ADR-006](../decisions/ADR-006-proxmox-vm-firewall.md)). They provide isolation on the flat network until these VLAN rules go live.

## Design principles

- **Default deny between zones.** A flow is allowed only when a rule explicitly permits it
- **Management is a one-way door.** Management can reach other zones, and nothing can reach Management
- **Storage is passive.** It answers requests but never starts connections and has no internet access
- **Untrusted zones (IoT, Guest) get the internet only.** All private (RFC 1918) ranges are blocked
- **Experimental is air-gapped:** no internal access, no internet, no inbound connections

Rules are evaluated top to bottom, and the first match wins.

---

## VLAN 10 — Management

| # | Action | Source | Destination | Service | Purpose |
|---|---|---|---|---|---|
| 1 | Block | MGMT net | MGMT net | any | Block intra-VLAN hairpin traffic |
| 2 | Pass | MGMT net | any | TCP 80, 443 | Web management UIs |
| 3 | Pass | MGMT net | any | TCP 22 | SSH administration |
| 4 | Pass | MGMT net | any | ICMP | Diagnostics |
| 5 | Pass | MGMT net | any | any | Admin catch-all outbound |
| 6 | Block | any | MGMT net | any | No inbound access to Management |

## VLAN 20 — Servers

| # | Action | Source | Destination | Service | Purpose |
|---|---|---|---|---|---|
| 1 | Pass | MGMT net | Servers net | any | Management access |
| 2 | Pass | Servers net | Storage services | SMB / NFS | File and NFS access to TrueNAS |
| 3 | Pass | Servers net | PBS | PBS backup traffic | Backups |
| 4 | Block | Servers net | MGMT net | any | Protect Management |
| 5 | Block | Servers net | Storage net | any | Block storage access beyond rules 2–3 |
| 6 | Block | Servers net | Other internal VLANs | any | Lateral movement control |
| 7 | Pass | Servers net | any (internet) | any | Updates and outbound services |

## VLAN 30 — Storage

| # | Action | Source | Destination | Service | Purpose |
|---|---|---|---|---|---|
| 1 | Pass | MGMT net | Storage net | any | Management access |
| 2 | Pass | Servers net | Storage net | SMB / NFS | Serve file shares |
| 3 | Pass | PBS | Storage net | PBS backup traffic | Backup datastore |
| 4 | Block | Storage net | any | any (new connections) | Storage never starts outbound connections |
| 5 | Block | Storage net | any (internet) | any | No internet access |

## VLAN 40 — Kubernetes

Reserved. No rules defined yet.

## VLAN 50 — IoT

| # | Action | Source | Destination | Service | Purpose |
|---|---|---|---|---|---|
| 1 | Block | IoT net | RFC 1918 | any | No internal access |
| 2 | Pass | IoT net | any (internet) | DNS, NTP, HTTP, HTTPS | Minimum internet services |

## VLAN 60 — Guest

| # | Action | Source | Destination | Service | Purpose |
|---|---|---|---|---|---|
| 1 | Block | Guest net | RFC 1918 | any | No internal access |
| 2 | Pass | Guest net | any (internet) | any | Internet access |

## VLAN 70 — Experimental

| # | Action | Source | Destination | Service | Purpose |
|---|---|---|---|---|---|
| 1 | Block | Experimental net | RFC 1918 | any | No internal access |
| 2 | Block | Experimental net | any (internet) | any | No internet access |
| 3 | Block | Other VLANs | Experimental net | any | No inbound access |

---

## Open review items (fix before deployment)

1. **MGMT rule 5 overrides rules 2–4.** The catch-all makes the scoped rules redundant. Either drop the catch-all or replace it with explicit destinations, so that Management traffic is least-privilege too.
2. **DNS for IoT and Guest.** If clients use OPNsense for DNS, its interface address is in RFC 1918 space, so it gets blocked by rule 1. Add a "pass DNS to this firewall" rule above the RFC 1918 block.
3. **Storage return traffic.** Make sure rule 4 blocks only *new* connections that Storage starts, so that stateful replies to SMB/NFS/PBS clients still work.
4. **Experimental vs lab tooling.** A fully air-gapped VLAN 70 can't fetch updates. Lab VMs that need patching should use the virtual lab segments in [ADR-005](../decisions/ADR-005-virtual-lab-networks.md), and staging should happen before isolation.
