# Changelog

Infrastructure and documentation changes, newest first.
Categories: **Security**, **Network**, **Configuration**, **Automation**, **Testing**, **Fix**, **Documentation**.

---

## 2027-01-01

### Configuration
- Deployed `svc-mcp`: self-hosted MyFitnessPal MCP server for Claude (`delize/myfitness-mcp`, pinned commit) in a hardened Docker container on a new Ubuntu VM with a static IP and OPNsense as gateway and DNS ([service doc](docs/services/mfp-mcp.md))
- Published it through the existing Cloudflare Tunnel (connector on `infra-nginx`): Access policy with an IP bypass for Anthropic's API ranges plus an email allow, OAuth passcode auth, Host allow-list

### Security
- Enabled the Proxmox firewall (cluster rules keep host UI/SSH reachable) and applied a default-deny VM ruleset to `svc-mcp`: inbound only SSH from the LAN and the app port from the tunnel connector, egress blocked to all private ranges and IPv6 ([ADR-006](docs/decisions/ADR-006-proxmox-vm-firewall.md))

### Testing
- Isolation verified: internet reachable, TrueNAS and Proxmox unreachable from the VM. Unauthenticated requests rejected (`invalid_token`). Connector working. Pre-deployment sandbox tests on the same commit (401 / 421 / OAuth + PKCE)

### Documentation
- Added service doc, runbook, ADR-006, risks L12 (token at rest) and L13 (Access login without MFA)

---

## 2026-12-31

### Fix
- Resolved a **7-month silent backup failure** ([PIR-001](docs/incidents/2026-12-31-pbs-silent-backup-failure.md)). Root cause: the PBS fstab entry pointed at the wrong NFS server, so backups went to a hidden local datastore until the PBS disk filled (no successful backup since 2026-06-03)
  - Took PBS-independent vzdump backups first
  - Enabled the NFS service on TrueNAS, which was off since the 12-11 recovery
  - Corrected the fstab server address, removed the stray local datastore, reran the full job
  - Confirmed new snapshots for VMs 100–103 from the TrueNAS side

### Configuration
- Reset the `svc-minecraft` world: new world on a random seed (Paper 26.1.2), Essentials homes, warps and balances cleared. Whitelist, ops and LuckPerms ranks kept. The previous world is kept only in the 2026-12-31 PBS backup ([runbook](docs/runbooks/minecraft-update.md#world-reset))
- Added TrueNAS dataset + NFS share `Proxmox_Dumps` as Proxmox storage `truenas-dumps` for ad-hoc vzdump archives

### Network
- `svc-minecraft` moved to a new DHCP address after the VM changed leases (no reservation). Dnsmasq host entry planned
- Bedrock access through playit under investigation: moved to the "Minecraft Bedrock (with Geyser)" tunnel type, pointed it at `127.0.0.1:25566`, set Geyser `broadcast-port`. Connections still time out at the tunnel ([runbook](docs/runbooks/minecraft-bedrock-playit.md))

### Documentation
- Added Bedrock access + whitelisting runbook
- Added post-incident review PIR-001 and new risk L11 (datastore path can fall back to the local disk). Updated NFS runbook, inventory, and risk register

---

## 2026-12-11

### Fix
- Recovered TrueNAS from a kernel panic on its newest boot environment (`Unable to mount root fs`): booted the previous environment, repaired the boot pool, removed failed environments, reapplied updates ([runbook](docs/runbooks/truenas-boot-environment-recovery.md))

### Configuration
- Created SMB share `Media` (`/mnt/Hoard/Media`) with a persistent mapping on the Windows laptop

### Network
- Mapped the flat network with an nmap sweep. Corrected the inventory: Actual Budget is VM 102, OPNsense (VM 101) is in the daily backup job, and `infra-nginx` (VM 103) is now documented

### Incident (open)
- PBS backups failed while TrueNAS, the NFS backend, was down. Afterwards PBS hit stale-mount lock errors and the datastore `TrueNAS_Backup` is nearly full. Recovery in progress ([runbook](docs/runbooks/pbs-datastore-nfs-mount.md#stale-mount-and-lock-errors-after-an-nfs-backend-outage)). Added risk [L10](docs/architecture/known-limitations.md): no backup failure alerting

### Security
- Migrated `svc-minecraft` public access from WAN port forwards (TCP 25565 Java, UDP 25566 Bedrock) to a **playit.gg outbound tunnel**; disabled the WAN port-forward rules. Home IP is no longer exposed ([ADR-004](docs/decisions/ADR-004-playit-for-game-traffic.md))

### Automation
- Added [`scripts/minecraft/update-paper.sh`](scripts/minecraft/update-paper.sh): preflight-checked Paper + plugin upgrade with automatic backup and rollback path
- Added systemd drop-in for `svc-minecraft` so clean stops (SIGINT, exit 130) report `inactive` instead of `failed`

### Documentation
- Restructured repository for clarity: single source of truth per topic, fixed broken links, completed truncated standards doc
- Moved firewall rule design out of this changelog into [`docs/network/firewall-rules.md`](docs/network/firewall-rules.md)
- Added architecture decision records, runbooks, risk register, DFIR lab roadmap, and IR case template

---

## 2026-06-06

### Network
- Attempted migration from `192.168.0.0/24` to `10.10.0.0/16` with VLAN tagging
- **Blocked:** no managed switch, and the access point does not support VLAN tagging. Deferred pending hardware

---

## 2026-06-04

### Network
- Defined firewall rules for VLAN 20 (Servers), 30 (Storage), 50 (IoT), 60 (Guest), 70 (Experimental). See [firewall rule design](docs/network/firewall-rules.md)

### Troubleshooting
- Investigated PBS ↔ TrueNAS connectivity issues after VLAN deployment testing
- Deferred until VLAN deployment is complete

---

## 2026-06-01

### Network
- Defined firewall rules for VLAN 10 (Management). See [firewall rule design](docs/network/firewall-rules.md#vlan-10--management)

---

## 2026-05-31

### Configuration
- Restricted TrueNAS dataset ACLs to a single production user

### Fix
- Fixed PBS chunk store inaccessible at boot due to NFS mount failure ([runbook](docs/runbooks/pbs-datastore-nfs-mount.md))
  - Corrected fstab share path from `/mnt/pool/Proxmox_Backup` to `/mnt/Hoard/Proxmox_Backup`
  - Added `_netdev` and systemd network dependencies to the fstab entry
  - Re-registered the existing datastore in PBS instead of reinitializing it

---

## 2026-05-30

### Configuration
- Set PBS retention: Keep Last 3, Keep Daily 7, Keep Weekly 4, Keep Monthly 3
- Enabled PBS integrity verification on the datastore

### Testing
- Restore test ([runbook](docs/runbooks/pbs-restore-test.md)):
  - Stopped VM 100 (`svc-minecraft`)
  - Restored its backup to test VM 999
  - Verified `whitelist.json` present at `/opt/minecraft/`
  - Destroyed VM 999 after successful validation

---

## 2026-05-08

### Configuration
- Removed PBS and TrueNAS VMs from the daily Proxmox backup job

### Documentation
- Created known-limitations register
- Created service inventory

---

## 2026-05-07

### Documentation
- Created architecture, network, and standards documentation
- Standardized folder-level documentation using `README.md`
