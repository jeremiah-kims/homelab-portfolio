# Runbook: TrueNAS Fails to Boot After an Update

**Incident date:** 2026-12-11 · **Status:** Resolved

## Symptom

The TrueNAS VM didn't come up. The console showed a kernel panic:

```txt
VFS: Unable to mount root fs on unknown-block(0,0)
```

Downstream effect: the NFS export for the PBS datastore went offline, so every scheduled Proxmox backup failed.

## Root cause

The newest boot environment had a missing or corrupt initramfs after an update, so the kernel couldn't find its root filesystem. Problems with the boot pool (low free space and errors) were the likely trigger.

## Recovery

1. **Boot a known-good environment.** Open the TrueNAS VM console in Proxmox, interrupt GRUB, and select the previous boot environment.
2. **Repair the boot pool:**
   - Give the boot disk more space
   - Clear the boot-pool errors (System → Boot → check pool status)
   - Delete the failed boot environments
3. **Reapply the update** from the working environment.
4. **Reboot** and confirm that the newest environment boots normally.

## Validation

- [ ] Latest boot environment boots without intervention
- [ ] Boot pool status healthy, no errors
- [ ] `Hoard` pool imported and datasets accessible
- [ ] SMB and NFS shares reachable from clients
- [ ] **Downstream check:** PBS datastore mounted and responsive ([NFS runbook](pbs-datastore-nfs-mount.md))

## Prevention

- Check boot-pool free space and health before every TrueNAS update
- Keep at least one previous boot environment until the new one has run cleanly for a while
- Alert on backup job failures, so a storage outage gets noticed the same day ([L10](../architecture/known-limitations.md))
