# Homelab: Secure Self-Hosted Infrastructure

A single-host Proxmox environment that I run like a small production shop. It has a virtualized OPNsense edge, ZFS storage, verified backups, zero-inbound-port remote access, and documentation for every change. It's also the foundation for a hybrid enterprise and **DFIR / blue-team lab** (see the [roadmap](docs/roadmap/README.md)).

**Stack:** Proxmox VE · OPNsense · TrueNAS · Proxmox Backup Server · Cloudflare Tunnel + Access · playit.gg · Linux (Debian/Ubuntu) · Bash

---

## Highlights

| What I did | Why it matters | Evidence |
|---|---|---|
| **Validated backup and recovery.** Set PBS retention (3 last / 7 daily / 4 weekly / 3 monthly), turned on datastore integrity verification, and restored a production VM to an isolated test VM to confirm its application data was intact. | A backup only counts once a restore has worked. | [Restore runbook](docs/runbooks/pbs-restore-test.md) · [Changelog 2026-05-30](CHANGELOG.md#2026-05-30) |
| **Root-caused a backup outage at boot.** The PBS datastore was unreachable because its NFS mount ran before the network was up and pointed at the wrong path. Fixed the path, added `_netdev` and systemd network dependencies, and re-registered the existing datastore without losing data. | Troubleshooting across Linux, storage and networking layers. | [Troubleshooting runbook](docs/runbooks/pbs-datastore-nfs-mount.md) |
| **Eliminated inbound internet exposure.** Moved the public game server from WAN port forwards (TCP 25565 / UDP 25566) to an outbound-only tunnel. Web apps sit behind Cloudflare Tunnel with Access MFA. | My home IP isn't published and nothing listens on the WAN. | [ADR-004](docs/decisions/ADR-004-playit-for-game-traffic.md) · [ADR-002](docs/decisions/ADR-002-cloudflare-tunnel-for-web-apps.md) |
| **Designed a 7-zone network segmentation plan** with least-privilege, default-deny rules for each zone (management, servers, storage, Kubernetes, IoT, guest, experimental). | Contains a breach by limiting what a compromised host can reach. | [Firewall rule design](docs/network/firewall-rules.md) · [Network plan](docs/network/README.md) |
| **Hardened Linux access:** ed25519 key-only SSH, password authentication disabled, root login removed, fail2ban, non-default SSH port. | Shrinks the brute-force and credential attack surface. | [Architecture: security](docs/architecture/README.md#security-model) |
| **Automated risky maintenance.** Wrote a Paper/plugin upgrade script that runs preflight checks (Java version, checksum-verified builds, plugin compatibility), takes a full backup before changing anything, and has a documented rollback. | Repeatable changes with a defined undo path. | [`update-paper.sh`](scripts/minecraft/update-paper.sh) · [Runbook](docs/runbooks/minecraft-update.md) |
| **Published a self-hosted MCP server for Claude with defense in depth.** No inbound ports (Cloudflare Tunnel), edge access policy, OAuth passcode, and a Host allow-list. Hardened container (read-only, all caps dropped, `no-new-privileges`) on a commit-pinned build. Per-VM Proxmox firewall that blocks egress to every private range and IPv6, with the isolation verified by tests. | Secure service publishing and microsegmentation on a flat network. | [Service doc](docs/services/mfp-mcp.md) · [ADR-006](docs/decisions/ADR-006-proxmox-vm-firewall.md) |
| **Found and fixed a 7-month silent backup failure.** Traced failing PBS jobs to a wrong NFS server address that had been sending backups to a hidden local datastore until the disk filled. Took safety backups first, fixed the mount, and confirmed fresh backups from the storage side. | End-to-end root-cause analysis with a blameless post-incident review and prevention plan. | [PIR-001](docs/incidents/2026-12-31-pbs-silent-backup-failure.md) |
| **Recovered a NAS that failed to boot after an update.** The newest TrueNAS boot environment kernel-panicked (no root filesystem). Booted a previous environment from GRUB, repaired the boot pool, removed the failed environments, and reapplied the update cleanly. | Recovery under pressure, using rollback instead of a reinstall. | [Recovery runbook](docs/runbooks/truenas-boot-environment-recovery.md) |
| **Treat documentation as infrastructure:** changelog, architecture decision records, runbooks, and a known-limitations risk register. | Shows how I communicate changes and risk. | [Docs index](docs/README.md) · [Risk register](docs/architecture/known-limitations.md) |

---

## Architecture (current)

```mermaid
flowchart LR
    players(["Players"]) --> playit["playit.gg tunnel"]
    users(["Remote users + Claude"]) --> cfa["Cloudflare Access"]

    subgraph home["Home network: flat 192.168.0.0/24"]
        ont["ISP ONT"] --> opn
        subgraph pve["Proxmox VE host: i7-10700K, 48 GB RAM"]
            opn["OPNsense VM<br/>router / firewall / DHCP / DNS"]
            nas["TrueNAS VM<br/>pool: Hoard (mirror)"]
            pbs["Proxmox Backup Server VM"]
            mc["svc-minecraft VM<br/>Paper + Geyser"]
            actual["svc-actual VM<br/>Actual Budget"]
            npm["infra-nginx VM<br/>cloudflared + reverse proxy"]
            mcp["svc-mcp VM<br/>MCP server (firewalled)"]
        end
        opn --> ap["Access point"]
        ups["UPS: CyberPower 950VA"]
    end

    playit -. "outbound tunnel" .-> mc
    cfa -. "outbound tunnel" .-> npm
    npm --> actual
    npm --> mcp
    pbs -- "NFS datastore" --> nas
```

Details: [architecture](docs/architecture/README.md) · [inventory](docs/inventory/README.md) · [network](docs/network/README.md)

---

## Status

| Area | Built | In progress | Planned |
|---|---|---|---|
| Virtualization | Proxmox VE, VMs + LXCs | — | Templates (cloud-init, Packer), IaC |
| Network | OPNsense in-path routing, DHCP, DNS | VLAN segmentation (blocked on managed switch) | Virtual lab segments ([ADR-005](docs/decisions/ADR-005-virtual-lab-networks.md)) |
| Storage & backup | TrueNAS mirror + SMB/NFS shares, PBS with retention + verification, tested restore | Failure alerting, verify schedule, immutable mountpoint | Off-host backup target, offsite replication |
| Remote access | Cloudflare Tunnel + Access MFA, playit.gg, no WAN port forwards | — | Management access via VPN only |
| Security | SSH hardening, fail2ban, scoped dataset ACLs, Proxmox per-VM firewall, hardened containers | — | Wazuh SIEM, Sysmon, Suricata IDS |
| Identity | Local accounts | — | AD DS, Entra ID hybrid sync |
| Monitoring | — | — | Uptime Kuma, Grafana / Prometheus, centralized logging |
| Automation | Upgrade script with preflight + rollback | — | Ansible, Terraform |

---

## Roadmap: DFIR / blue-team and hybrid enterprise lab

The next stage turns this homelab into a small fictional company that I defend end to end. It has on-prem Active Directory, a hybrid Entra ID tenant, a small AWS footprint, a SIEM watching all of it, and a forensics toolkit. Every attack simulation ends in a written incident report in [`cases/`](cases/README.md).

| Phase | Focus | Key deliverables |
|---|---|---|
| 0 | Unblock | Virtual lab networks, isolate public services, VM templates |
| 1 | Identity | AD DS domain, tiered admin, hardened GPOs, Windows LAPS |
| 2 | Visibility | Wazuh SIEM, Sysmon, Suricata, custom detections, ATT&CK coverage map |
| 3 | DFIR toolkit | Velociraptor, forensic workstation, evidence handling, IR runbooks |
| 4 | Attack → detect → investigate | 8 adversary-emulation cases with written IR reports |
| 5 | Hybrid cloud | Entra ID Cloud Sync, AWS CloudTrail → SIEM, cost guardrails |
| 6 | Sysadmin polish | Ansible, Terraform/Packer rebuilds, monitoring, off-host backups |

Full plan, RAM budget and backlog: [docs/roadmap](docs/roadmap/README.md)

---

## Skills demonstrated

| Skill | Where it shows up |
|---|---|
| Virtualization & Linux administration | [Inventory](docs/inventory/README.md), [runbooks](docs/runbooks/README.md) |
| Network design & firewalling | [Network plan](docs/network/README.md), [firewall rules](docs/network/firewall-rules.md) |
| Backup, recovery & troubleshooting | [Restore test](docs/runbooks/pbs-restore-test.md), [NFS root cause](docs/runbooks/pbs-datastore-nfs-mount.md) |
| Secure remote access & attack-surface reduction | [ADR-002](docs/decisions/ADR-002-cloudflare-tunnel-for-web-apps.md), [ADR-004](docs/decisions/ADR-004-playit-for-game-traffic.md), [MCP service](docs/services/mfp-mcp.md) |
| Microsegmentation & container hardening | [ADR-006](docs/decisions/ADR-006-proxmox-vm-firewall.md) |
| Incident response & root-cause analysis | [Post-incident reviews](docs/incidents/README.md) |
| Risk management | [Known limitations register](docs/architecture/known-limitations.md) |
| Scripting & automation | [`scripts/`](scripts/minecraft/README.md) |
| Technical writing | Everything in [`docs/`](docs/README.md) |

---

## Lessons learned

- **Test restores, not just backups.** A scheduled restore test is the only proof that backups work.
- **Check where the data lands.** A wrong mount address sent 7 months of backup attempts to the wrong disk, and nobody was alerted.
- **Storage dependencies need boot ordering.** Network mounts need `_netdev` and network-online dependencies, or services that depend on them fail without much warning.
- **Segmentation starts with hardware.** VLANs need a managed switch and a tagging-capable AP, so I now design segments virtually first and deploy them physically when the hardware allows.
- **ISP equipment limits the design.** The ISP's combined router/AP didn't work with OPNsense, so I replaced it with a standalone AP behind the firewall.
- **Prefer outbound tunnels to port forwards.** They remove inbound exposure without changing anything for users.
- **Undocumented changes drift.** Everything gets a changelog entry when I make the change.

---

## Timeline

| When | Milestone |
|---|---|
| Early 2026 | Proxmox host built. TrueNAS, PBS, OPNsense and Cloudflare Tunnel deployed. SSH hardening. |
| May 2026 | Documentation system. PBS retention + integrity checks. First restore test. NFS boot-order fix. Scoped dataset ACLs. |
| Jun 2026 | 7-zone VLAN and firewall design. Physical VLAN rollout blocked by switch/AP tagging support. |
| Dec 2026 | Standalone AP behind OPNsense. Network discovery sweep. TrueNAS boot-environment recovery. Found and fixed a 7-month silent backup failure. Game server moved to an outbound tunnel (WAN port forwards removed). Upgrade automation. Repo restructure. DFIR lab roadmap. |

| Jan 2027 | Self-hosted MCP server for Claude behind Cloudflare Tunnel, Access, and OAuth, isolated with the Proxmox firewall. |

Full history: [CHANGELOG.md](CHANGELOG.md)

---

## About

**Jeremiah (jk) Kim**: security analyst focused on incident response and secure infrastructure.

- B.S. Data Science, *magna cum laude*, University of North Texas
- CompTIA A+, Network+, Security+, CySA+ · Cisco Networking Basics
- CrowdStrike Falcon Administrator and Incident Response learning paths
- TryHackMe: **Top 2%**. Completed paths: SOC Level 1 (Oct 2026), AI Security / AI1 (Nov 2026). In progress: SOC Level 2
- [LinkedIn](https://www.linkedin.com/in/jeremiahkim1)

Licensed under [MIT](LICENSE).
