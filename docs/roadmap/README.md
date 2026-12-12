# Roadmap: DFIR / Blue-Team and Hybrid Enterprise Lab

## Goal

Build a sysadmin-grade lab that develops real **detection, incident response, and digital forensics** skills while covering the basics of enterprise architecture (on-prem AD, Entra ID, AWS) at minimal cost.

**The concept:** one fictional company with on-prem Active Directory, a hybrid Entra ID tenant, a small AWS footprint, a SIEM watching all of it, and a DFIR toolkit. Every exercise ends in a written incident report in [`cases/`](../../cases/README.md).

## Target architecture

```mermaid
flowchart LR
    inet(["Internet"]) --- opn["OPNsense<br/>+ Suricata IDS"]
    opn --- home["Home LAN<br/>192.168.0.0/24"]
    opn --- dmz["DMZ<br/>svc-minecraft"]
    opn --- vmbr1

    subgraph vmbr1["vmbr1: virtual only, no physical NIC"]
        corp["VLAN 80 CORP<br/>DC01 · SRV01 · WS01 · WS02"]
        secops["VLAN 90 SECOPS<br/>Wazuh · Velociraptor · Forensic WS"]
        exp["VLAN 70 EXP<br/>Kali attacker"]
    end

    corp -. "Cloud Sync" .-> entra["Entra ID"]
    aws["AWS CloudTrail"] -. "logs" .-> secops
```

---

## Phase 0 — Unblock

- [ ] Create `vmbr1` (VLAN-aware, no physical port) and add OPNsense interfaces for VLANs 70/80/90 ([ADR-005](../decisions/ADR-005-virtual-lab-networks.md))
- [ ] Isolate `svc-minecraft` in a DMZ segment
- [ ] Lab VMs on SSD (thin provisioned). Add a `Hoard/Evidence` dataset with snapshots for images and memory dumps
- [ ] Exclude lab VMs from PBS. Reset them with templates and snapshots instead
- [ ] Templates: Windows Server 2025 (eval), Windows 11 Enterprise (eval), Ubuntu cloud-init

**Done when:** a test VM on VLAN 80 gets a `10.10.80.x` lease, pings its gateway, and **cannot** reach the home LAN.

### RAM budget (48 GB host)

| Workload | RAM | When |
|---|---|---|
| Existing (OPNsense, TrueNAS, PBS, Minecraft, Actual) | ~20 GB (verify actuals) | Always |
| Wazuh all-in-one | 8 GB | Always |
| Velociraptor | 1–2 GB | Always |
| DC01 (Server Core) | 2–3 GB | Lab on |
| SRV01, WS01, WS02 | ~10 GB total | On demand |
| Kali / forensic workstation | 4 / 6–8 GB | On demand |

48 GB works if the attacker *or* the forensic workstation runs, not both, and the TrueNAS ZFS cache (ARC) is trimmed. Upgrading to **64 GB+** is the single best hardware improvement (the CPU supports 128 GB).

## Phase 1 — Identity (AD DS)

- [ ] Domain on a subdomain of an owned domain (e.g. `ad.<domain>`), not `.local`
- [ ] DC01 (Server Core), SRV01 (member file server, later the ransomware target), WS01 and WS02 domain-joined
- [ ] OU design plus tiered admin accounts (Tier 0/1/2). Domain admins never log on to workstations
- [ ] Bulk user creation via a PowerShell script
- [ ] GPOs: advanced audit policy, PowerShell script-block logging, Windows LAPS, LLMNR/NetBIOS disabled, lockout policy
- [ ] Optional: AD Certificate Services, to practice certificate-template attacks (ESC1 etc.)

## Phase 2 — Visibility (SOC stack)

- [ ] Wazuh all-in-one in SECOPS (4 cores / 8 GB for up to 25 agents)
- [ ] Sysmon (sysmon-modular config) + Wazuh agent on all Windows hosts. Collect Security, Sysmon, PowerShell channels
- [ ] OPNsense: enable Suricata and forward its logs to Wazuh. Also forward Minecraft and Actual Budget logs, since real internet noise is free practice data
- [ ] 5–10 custom detection rules, a dashboard, alerts to Discord/email
- [ ] ATT&CK Navigator layer showing actual detection coverage

## Phase 3 — DFIR toolkit

- [ ] Velociraptor server + clients on all endpoints (hunts, triage collection, quarantine)
- [ ] Forensic workstation: Eric Zimmerman tools, Timeline Explorer, FTK Imager, Volatility 3
- [ ] Acquisition: memory via Velociraptor, disk via Proxmox snapshot export
- [ ] Evidence handling: hashing procedure, chain-of-custody template, read-only evidence dataset
- [ ] IR runbooks in [`docs/runbooks/`](../runbooks/README.md)

## Phase 4 — Attack → detect → investigate

Run each case through the loop: snapshot → attack → detect → triage → forensics → report → tune → revert. Uses Kali (VLAN 70) and Atomic Red Team. The eight planned scenarios are listed in [`cases/`](../../cases/README.md).

No live malware until VLAN 70 isolation has been verified. Real malware detonation is a separate, later project.

## Phase 5 — Hybrid cloud (one focused month)

**Azure / Entra ID**
- [ ] Azure free account (as of Dec 2026: $200 credit usable for 30 days, 12 months of selected free services, 750 hrs/month of B1s VMs)
- [ ] Entra Cloud Sync agent on SRV01, syncing lab AD users to Entra ID
- [ ] MFA + Conditional Access on an Entra ID P2 trial. Send sign-in logs to Wazuh
- Note: the free Microsoft 365 E5 developer sandbox is now restricted to qualifying memberships (e.g. Visual Studio subscribers). Don't plan around it

**AWS**
- [ ] New account on the Free plan (as of Dec 2026: $100 credit + up to $100 more, Free plan lasts up to 6 months)
- [ ] CloudTrail → S3 → Wazuh AWS module. GuardDuty trial
- [ ] Scenario: leaked access key investigation
- Caution: joining AWS Organizations moves a Free plan account to Paid and ends its credits. Skip multi-account at first

**Connectivity:** no VPN needed. Hybrid identity and log shipping go outbound over HTTPS, so avoid paid VPN gateways. Use Tailscale if a network path is ever required.

**Cost guardrails**
- [ ] $1 budget alert on each cloud
- [ ] Everything in Terraform, with `terraform destroy` after each session
- [ ] Never create a NAT gateway
- Target: **$0–10/month**

## Phase 6 — Sysadmin polish

Runs alongside the other phases.

- [ ] Ansible: UFW, fail2ban, unattended upgrades, SSH hardening across all LXCs/VMs
- [ ] Packer + Terraform (`bpg/proxmox` provider): rebuild the CORP lab from code
- [ ] Uptime Kuma + Grafana / Prometheus
- [ ] Off-host PBS (used mini PC) and offsite replication. Fixes [L2](../architecture/known-limitations.md)
- [ ] Full-host disaster recovery runbook

---

## Shopping list

| Item | Needed for | Priority |
|---|---|---|
| None | Phases 0–4 (run lab VMs on demand) | — |
| RAM to 64 GB+ | Running the full lab at once | High |
| Extra NVMe (if a free M.2 slot) | Lab VM storage | Medium |
| TP-Link TL-SG108E managed switch | Physical VLANs for home devices (separate from the lab) | Medium |
| Used mini PC | Off-host PBS | Later |

## Backlog (from the original plan)

Every previously planned item is kept here and mapped to a phase, or parked because it doesn't advance the DFIR goal.

| Item | Status / phase |
|---|---|
| VLAN segmentation | Phase 0 (virtual) / physical after switch |
| OPNsense firewall rules | Designed ([firewall rules](../network/firewall-rules.md)), deploy with segmentation |
| Static DHCP reservations in OPNsense for all servers | Phase 0 |
| SSH keys + password auth disabled on all LXCs | Phase 6 (Ansible) |
| UFW + fail2ban on all LXCs | Phase 6 (Ansible) |
| Unattended updates | Phase 6 (Ansible) |
| Wazuh SIEM | Phase 2 |
| AD DS | Phase 1 |
| SSO configuration | Phase 1/5 (AD + Entra); Authentik later |
| Grafana / Prometheus | Phase 6 |
| Uptime Kuma | Phase 6 |
| Centralized logging | Phase 2 |
| Infrastructure automation | Phase 6 |
| Malware-analysis environment | After Phase 4, isolated VLAN 70 |
| Threat-intelligence tooling | After Phase 4 |
| Blue-team workflow development | Phases 2–4 |
| AI-assisted documentation | Ongoing |
| NGINX / Nginx Proxy Manager | Re-evaluate: Cloudflare Tunnel covers external access |
| Cloudflare DDNS | Re-evaluate: no longer needed for game traffic (playit.gg) |
| AdGuard Home | Parked |
| Vaultwarden | Parked |
| Gitea | Parked |
| Jellyfin | Parked |
| Kubernetes (VLAN 40) | Parked |
| Ollama with VFIO GPU passthrough | Parked |
| WPA2-Enterprise with FreeRADIUS (OPNsense plugin or LXC) | Optional lab, after segmentation |
| Backup failure notifications to an external target | Phase 0 ([L10](../architecture/known-limitations.md)) |
