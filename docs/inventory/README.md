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
| `infra-opnsense` (VM 101) | VM | Router, firewall, DHCP, DNS | Internal (edge) | Daily (PBS) + config export | Critical |
| TrueNAS | VM | SMB, NFS, media, backup storage | Internal | Config + data | High |
| Proxmox Backup Server | VM | Backup management | Internal | Config | High |
| Proxmox VE web UI | Host | Hypervisor management | Cloudflare Tunnel + Access MFA | — | Critical |
| `svc-actual` (VM 102) | VM | Actual Budget (self-hosted budgeting) | Cloudflare Tunnel + Access MFA | Daily (PBS) | Medium |
| `svc-minecraft` (VM 100) | VM | Paper 26.1.2 server (Java + Bedrock via Geyser) | playit.gg tunnel (no WAN port forward) | Daily (PBS) | Medium |
| `infra-nginx` (VM 103) | VM | `cloudflared` tunnel connector + reverse proxy (Nginx Proxy Manager) | Internal (runs the Cloudflare Tunnel) | Daily (PBS) | High |
| `svc-mcp` | VM | MyFitnessPal MCP server for Claude (Docker) ([service doc](../services/mfp-mcp.md)) | Cloudflare Tunnel + Access + OAuth passcode. Proxmox firewall isolation | Not yet in the job, and backups would contain the session token | Low |

### File shares

| Share | Protocol | Path | Consumers |
|---|---|---|---|
| `Media` | SMB | `/mnt/Hoard/Media` | Windows laptop (persistent mapping) |
| PBS datastore `TrueNAS_Backup` | NFS | `Hoard/Proxmox_Backup` | Proxmox Backup Server |
| `Proxmox_Dumps` | NFS | `Hoard/Proxmox_Dumps` | Proxmox VE (`truenas-dumps` storage for vzdump archives) |

## Storage layout

| Pool | Layout | Datasets |
|---|---|---|
| `Hoard` | 2 × 2 TB mirror | `Media`, `Photos`, `Proxmox_Backup` (PBS datastore over NFS) |

## Backup coverage

| Item | Value |
|---|---|
| Job | Daily, 9:00 PM, VMs 100–103 to PBS datastore `TrueNAS_Backup` |
| Retention | Keep Last 3 · Daily 7 · Weekly 4 · Monthly 3 |
| Verification | Datastore integrity checks enabled |
| Excluded from image backup | PBS, TrueNAS |
| Last restore test | 2026-05-30, VM 100, passed |
| **Current status** | **Restored 2026-12-31.** All four VMs backed up and confirmed on TrueNAS after a 7-month silent failure ([PIR-001](../incidents/2026-12-31-pbs-silent-backup-failure.md)). Verify schedule and failure alerting pending |
| Secondary copies | Ad-hoc `vzdump` archives to the `truenas-dumps` NFS storage (`Hoard/Proxmox_Dumps`) |

## Open concerns

See the [risk register](../architecture/known-limitations.md). The top items are single-host dependency, the shared backup failure domain, the flat network, and the lack of monitoring.
