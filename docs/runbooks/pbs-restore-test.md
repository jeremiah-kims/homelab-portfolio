# Runbook: PBS Restore Test

**Purpose:** prove that backups can actually be restored and that application data survives.
**Frequency:** monthly, and before any risky change.
**Last run:** 2026-05-30, VM 100 (`svc-minecraft`): **passed**.

## Prerequisites

- A recent successful backup of the target VM in PBS
- A free test VMID (convention: `999`)

## Steps

1. **Pick the target** and note its latest backup snapshot in PBS.
2. **Avoid conflicts:** either stop the source VM (as in the 2026-05-30 test), or restore with the clone's **network disconnected**, so that two machines never share an IP or hostname.
3. **Restore** the snapshot to VMID `999` from the Proxmox UI (Backups → Restore → new VMID).
4. **Boot VM 999** and check for real application data, not just a successful boot.
   - `svc-minecraft`: confirm `/opt/minecraft/whitelist.json` exists and the world folders are present.
5. **Record the result** in the [CHANGELOG](../../CHANGELOG.md) under *Testing*.
6. **Destroy VM 999** and restart the source VM if you stopped it.

## Validation

- [ ] Restore completed without errors
- [ ] VM boots
- [ ] Application-specific data verified
- [ ] Test VM destroyed, source VM running

## If it fails

Treat it as an incident. Check PBS datastore health and verification results, confirm the NFS datastore is mounted ([NFS runbook](pbs-datastore-nfs-mount.md)), and record the failure in the [risk register](../architecture/known-limitations.md).
