# Architecture Overview

## Purpose

A structured infrastructure and cybersecurity environment built to:

- Practice operational discipline on production-style infrastructure
- Develop blue-team, incident response, and infrastructure security skills
- Support threat intelligence, OSINT, and malware-analysis learning (safely isolated)
- Serve as a public technical portfolio
- Record architectural decisions as the environment evolves

Hardware specs and the full service list live in the [inventory](../inventory/README.md). The architecture diagram is in the [root README](../../README.md#architecture-current).

---

## Design principles

| Principle | How it shows up |
|---|---|
| Minimize exposure | No inbound WAN port forwards; all remote access via outbound tunnels |
| Defense in depth | Tunnel + MFA at the edge, hardened SSH on hosts, scoped storage ACLs |
| Blast-radius reduction | 7-zone segmentation design with default-deny between zones |
| Recoverability | Verified backups with retention and integrity checks; tested restores |
| Documentation-first | Changelog, ADRs, runbooks, risk register |
| Honest trade-offs | Single-host risks recorded in [known limitations](known-limitations.md) |

---

## Compute

One consumer PC running **Proxmox VE** on bare metal hosts every workload as a VM or LXC container. This keeps cost and power use low, with single-host risk as the accepted trade-off ([L1](known-limitations.md)).

## Network edge

```txt
ISP ONT → OPNsense VM → Access point → Clients / homelab services
```

**OPNsense** is fully in-path and handles routing, firewalling, DHCP, and DNS ([ADR-001](../decisions/ADR-001-virtualized-opnsense.md)). The ISP's combined router/AP didn't work with OPNsense, so a standalone access point sits behind the firewall. The network is currently flat. Segmentation design and status are in [network](../network/README.md).

## Storage

**TrueNAS** runs as a VM and serves SMB and NFS from the `Hoard` pool (2 × 2 TB mirror), with datasets for media, photos, and Proxmox backups. Dataset ACLs are restricted to a single production user.

## Backup

**Proxmox Backup Server** runs as a VM, with its datastore on TrueNAS over NFS ([ADR-003](../decisions/ADR-003-pbs-datastore-on-truenas.md)).

| Setting | Value |
|---|---|
| Schedule | Daily, 9:00 PM |
| Retention | Keep Last 3 · Daily 7 · Weekly 4 · Monthly 3 |
| Integrity | Datastore verification enabled |
| Scope | VMs 100–103 → datastore `TrueNAS_Backup` |
| Excluded | PBS and TrueNAS VMs (backed up by config, not image) |
| Last restore test | 2026-05-30, passed ([runbook](../runbooks/pbs-restore-test.md)) |

Known risk: PBS, TrueNAS, and the workloads share one physical host ([L2](known-limitations.md)). Backups also failed without any alert from June to December 2026, because of a wrong NFS server address. See [PIR-001](../incidents/2026-12-31-pbs-silent-backup-failure.md), [L10](known-limitations.md) and [L11](known-limitations.md).

## Remote access

| Service | Method | Controls |
|---|---|---|
| Actual Budget | Cloudflare Tunnel | Cloudflare Access with MFA |
| Proxmox web UI | Cloudflare Tunnel | Cloudflare Access with MFA |
| `svc-minecraft` | playit.gg tunnel | Game-level whitelist; home IP not exposed |
| `svc-mcp` (MCP server for Claude) | Cloudflare Tunnel | Access (IP bypass for Anthropic + email allow) + OAuth passcode + Host allow-list. Proxmox firewall isolation ([service doc](../services/mfp-mcp.md)) |

The Cloudflare Tunnel connector (`cloudflared`) runs on `infra-nginx`. Both tunnels connect **outbound** from inside the network, so no ports are open on the WAN ([ADR-002](../decisions/ADR-002-cloudflare-tunnel-for-web-apps.md), [ADR-004](../decisions/ADR-004-playit-for-game-traffic.md)).

## Identity

- Local accounts on each system
- MFA enforced at the edge for externally reachable apps (Cloudflare Access)
- No central identity provider yet. AD DS and Entra ID are planned in [Roadmap Phases 1 and 5](../roadmap/README.md)

## Monitoring and automation

- Upgrade automation with preflight checks and rollback ([`update-paper.sh`](../../scripts/minecraft/update-paper.sh))
- No centralized monitoring or logging yet. Wazuh, Uptime Kuma, and Grafana/Prometheus are planned ([L5](known-limitations.md))

---

## Security model

The environment is designed around trust boundaries, controlled exposure, and blast-radius reduction.

**Implemented**
- Hypervisor-level microsegmentation: Proxmox firewall, default-deny inbound, egress blocked to all private ranges and IPv6 for internet-facing VMs ([ADR-006](../decisions/ADR-006-proxmox-vm-firewall.md))
- Hardened containers: read-only root, all capabilities dropped, `no-new-privileges`
- SSH: ed25519 key-only authentication, password auth disabled, root login removed, fail2ban, non-default port on exposed containers
- Edge: no inbound WAN ports; Cloudflare Access MFA in front of web apps
- Storage: TrueNAS dataset ACLs scoped to a single production user
- Backups: retention, integrity verification, tested restore

**Planned**
- Network segmentation ([firewall design](../network/firewall-rules.md))
- Isolated DMZ for public-facing services
- Centralized logging and detection (Wazuh, Sysmon, Suricata)
- Central identity (AD DS + Entra ID) with tiered administration
- Safely isolated malware-analysis and OSINT environments

---

## Philosophy

Operational discipline, security-conscious design, documentation-first habits, incremental improvement, learning in public, and realistic trade-offs.
