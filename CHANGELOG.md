# Changelog

Infrastructure and documentation changes, newest first.
Categories: **Security**, **Network**, **Configuration**, **Automation**, **Testing**, **Fix**, **Documentation**.

---

## 2026-12-11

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
