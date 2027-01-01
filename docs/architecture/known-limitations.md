# Known Limitations: Risk Register

Technical debt and operational risk, tracked like a production risk register.
**Severity:** High / Medium / Low. **Status:** Open / Mitigated / Accepted / Resolved.

| ID | Limitation | Risk | Severity | Status | Mitigation / plan |
|---|---|---|---|---|---|
| L1 | **Single host dependency.** All workloads, including the firewall, run on one Proxmox host | Host failure or maintenance takes down compute, storage, routing, and backups together | High | Accepted | Cost/power trade-off for a homelab. UPS in place. Second node is a long-term option |
| L2 | **Shared backup failure domain.** PBS and TrueNAS run on the same host as the workloads | A major host failure could destroy production data and its backups at once | High | Open | Dedicated off-host PBS (used mini PC) and offsite replication ([Roadmap Phase 6](../roadmap/README.md#phase-6--sysadmin-polish)) |
| L3 | **Flat network.** All devices share `192.168.0.0/24` | A compromised device can reach everything else | Medium | Open (blocked) | Rule design complete ([firewall rules](../network/firewall-rules.md)). Physical rollout needs a managed switch and a tagging AP. Lab segments will be built virtually first ([ADR-005](../decisions/ADR-005-virtual-lab-networks.md)). Internet-facing VMs are isolated at the hypervisor in the meantime ([ADR-006](../decisions/ADR-006-proxmox-vm-firewall.md)) |
| L4 | **Public-facing game server.** Previously exposed via WAN port forwards on the home IP | Home IP disclosure, scanning, DDoS against the home connection | Medium | **Resolved 2026-12-11** | Moved to a playit.gg outbound tunnel, port forwards disabled ([ADR-004](../decisions/ADR-004-playit-for-game-traffic.md)). Residual: tunneled traffic still lands on the flat LAN, so DMZ isolation is planned |
| L5 | **No centralized monitoring or logging** | Incidents and failures go unnoticed, with no forensic trail | High | Open | Wazuh SIEM, Uptime Kuma, Grafana/Prometheus ([Roadmap Phase 2](../roadmap/README.md#phase-2--visibility-soc-stack)) |
| L6 | **No central identity provider.** Local accounts only inside the network | Inconsistent credentials, no SSO, hard to revoke access | Medium | Mitigated (partial) | Cloudflare Access MFA in front of external apps. AD DS + Entra ID planned ([Roadmap Phases 1 and 5](../roadmap/README.md)) |
| L7 | **Hypervisor web UI reachable through Cloudflare Tunnel** | Internet-reachable management plane, even if gated | Medium | Mitigated | Cloudflare Access MFA. Move to management VLAN + VPN-only access once segmentation is live |
| L8 | **Restore testing not recurring.** One VM restore validated (2026-05-30). No schedule, and no full-host DR procedure | Backup drift goes undetected. Slow recovery from total host loss | Medium | Open | Monthly restore test ([runbook](../runbooks/pbs-restore-test.md)). Write a full-host DR runbook |
| L9 | **Virtualized firewall** | Proxmox maintenance or failure interrupts internet for the whole home | Low | Accepted | Documented trade-off ([ADR-001](../decisions/ADR-001-virtualized-opnsense.md)). Keep OPNsense config exports |
| L10 | **No backup failure alerting.** Failed jobs only notify the local root mailbox | Backups can fail unnoticed. **This happened:** no successful backup from 2026-06-03 to 2026-12-31 ([PIR-001](../incidents/2026-12-31-pbs-silent-backup-failure.md)) | High | Open | Route Proxmox and PBS notifications to email / phone, and add a check on the age of the newest snapshot |
| L11 | **Datastore path can fall back to the local disk.** If the NFS share isn't mounted, PBS writes into the bare mount folder on its 28 GB system disk | Backups fill the PBS disk and then fail; data isn't on TrueNAS | High | Open | Make the mount folder immutable (`chattr +i`). Verify with `findmnt -T` after every change and reboot |
| L12 | **Third-party session token at rest** on `svc-mcp`: unencrypted on the VM and in any backup of it | Whoever gets a backup or root on the VM gets the MyFitnessPal session | Medium | Accepted | File mode 600, read-only mount, Proxmox firewall blocks lateral movement. Token expires about every 30 days. Treat VM backups as secrets |
| L13 | **Cloudflare Access email login without MFA** (`svc-mcp`) | A compromised email account can pass the Access login. The OAuth passcode is still required | Medium | Open | Turn on MFA in Access. Keep MFA on the email account |

## Inherent security concerns

- **VM escape:** workloads of different trust levels share a hypervisor
- **Limited isolation:** until segmentation is deployed, workloads on the LAN can reach each other

## Review cadence

Review this register when infrastructure changes, and at least quarterly. Resolved items stay listed, with the date and how they were resolved.
