# Architecture Decision Records

Each ADR records one significant decision: the context, what was chosen, and what it costs. Decisions are never deleted. When a decision changes, a new ADR replaces the old one, and the old one is marked *Superseded*.

| ADR | Decision | Status |
|---|---|---|
| [ADR-001](ADR-001-virtualized-opnsense.md) | Run OPNsense as a VM on the Proxmox host | Accepted |
| [ADR-002](ADR-002-cloudflare-tunnel-for-web-apps.md) | Publish web apps through Cloudflare Tunnel + Access, not port forwards | Accepted |
| [ADR-003](ADR-003-pbs-datastore-on-truenas.md) | Store PBS backups on TrueNAS over NFS | Accepted (risk tracked) |
| [ADR-004](ADR-004-playit-for-game-traffic.md) | Route public game traffic through playit.gg | Accepted |
| [ADR-005](ADR-005-virtual-lab-networks.md) | Build lab segments as Proxmox virtual networks | Proposed |
| [ADR-006](ADR-006-proxmox-vm-firewall.md) | Isolate internet-facing VMs with the Proxmox firewall | Accepted |

## Template

```markdown
# ADR-00X: <decision>

- **Status:** Proposed | Accepted | Superseded by ADR-00Y
- **Date:** YYYY-MM-DD

## Context
What problem or constraint forced a decision?

## Decision
What was chosen?

## Alternatives considered
What else was on the table, and why not?

## Consequences
What gets better, what gets worse, what risk is accepted?
```
