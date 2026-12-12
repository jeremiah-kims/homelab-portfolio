# Inventory

The single source of truth for hardware, services, exposure, and backup coverage. Other docs link here rather than repeating it.

## Hardware

| Component | Details |
|---|---|
| Host type | Consumer PC running Proxmox VE (bare metal) |
| CPU | Intel i7-10700K (8C/16T) |
| Memory | 48 GB RAM |
| Primary storage | 1 TB SSD (VM/LXC disks) |
| Bulk storage | 2 × 2 TB HDD, mirrored (TrueNAS pool `Hoard`) |
| Network | 2 NICs (WAN + LAN for OPNsense) |
| Wireless | Standalone AC1350 access point behind OPNsense |
| Power | CyberPower 950VA UPS |

## Services

| Service | Type | Role | Exposure | Backup | Criticality |
|---|---|---|---|---|---|
| OPNsense | VM | Router, firewall, DHCP, DNS | Internal (edge) | Config export | Critical |
| TrueNAS | VM | SMB, NFS, media, backup storage | Internal | Config + data | High |
| Proxmox Backup Server | VM | Backup management | Internal | Config | High |
| Proxmox VE web UI | Host | Hypervisor management | Cloudflare Tunnel + Access MFA | — | Critical |
| Actual Budget | LXC | Self-hosted budgeting app | Cloudflare Tunnel + Access MFA | Daily (PBS) | Medium |
| `svc-minecraft` (VM 100) | VM | Paper server (Java + Bedrock via Geyser) | playit.gg tunnel (no WAN port forward) | Daily (PBS) | Medium |

## Storage layout

| Pool | Layout | Datasets |
|---|---|---|
| `Hoard` | 2 × 2 TB mirror | `Media`, `Photos`, `Proxmox_Backup` (PBS datastore over NFS) |

## Backup coverage

| Item | Value |
|---|---|
| Job | Daily, 9:00 PM, to PBS |
| Retention | Keep Last 3 · Daily 7 · Weekly 4 · Monthly 3 |
| Verification | Datastore integrity checks enabled |
| Excluded from image backup | PBS, TrueNAS |
| Last restore test | 2026-05-30, VM 100, passed |

## Open concerns

See the [risk register](../architecture/known-limitations.md). The top items are single-host dependency, the shared backup failure domain, the flat network, and the lack of monitoring.
