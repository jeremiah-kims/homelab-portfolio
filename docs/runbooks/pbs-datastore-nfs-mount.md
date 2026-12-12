# Runbook: PBS Datastore Unavailable at Boot (NFS)

**Incident date:** 2026-05-31 · **Status:** Resolved

## Symptom

After a reboot, Proxmox Backup Server reported its chunk store as inaccessible and backup jobs failed.

## Root cause

Two problems combined:

1. **Wrong export path** in `/etc/fstab`: `/mnt/pool/Proxmox_Backup` instead of the real dataset path `/mnt/Hoard/Proxmox_Backup`.
2. **Boot ordering:** the NFS mount was attempted before networking was up, so it failed even with a correct path.

## Fix

1. Correct the share path in `/etc/fstab` on the PBS VM.
2. Mark the mount as a network filesystem and make it wait for the network. Example entry (placeholders in `<>`):
   ```fstab
   <truenas-ip>:/mnt/Hoard/Proxmox_Backup  <mountpoint>  nfs  defaults,_netdev,x-systemd.after=network-online.target  0  0
   ```
3. Reload and test without rebooting:
   ```bash
   systemctl daemon-reload
   mount -a && findmnt <mountpoint>
   ```
4. **Re-register the existing datastore** in PBS, pointing it at the existing path. **Do not initialize a new datastore**, because the chunk store and backup history are already there.
5. Reboot once to confirm that the mount and datastore come up on their own.

## Validation

- [ ] `findmnt` shows the NFS mount after a cold boot
- [ ] PBS datastore shows as available, with existing backups listed
- [ ] Next scheduled backup succeeds

## Prevention

- Every network mount gets `_netdev` and a network-online dependency
- Restore tests ([runbook](pbs-restore-test.md)) catch silent datastore problems
