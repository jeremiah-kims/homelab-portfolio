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
- The empty local mount folder is made immutable (`chattr +i`), so PBS fails loudly if the share is missing
- After any mount change, confirm **where data lands** with `findmnt -T` and a listing from the TrueNAS side

---

## Stale mount and lock errors after an NFS backend outage

**Incident date:** 2026-12-11 · **Status:** Resolved 2026-12-31 ([PIR-001](../incidents/2026-12-31-pbs-silent-backup-failure.md))

### Symptom

After TrueNAS went down ([boot recovery runbook](truenas-boot-environment-recovery.md)) and came back:

- The PBS web UI is slow
- Backups and prune fail with:
  ```txt
  Unable to acquire lock "/etc/proxmox-backup/.datastore.lck" - Interrupted system call (os error 4)
  ```
- Datastore `TrueNAS_Backup` is nearly full

### Root cause (confirmed 2026-12-31)

It wasn't a stale mount. The fstab entry pointed at the **wrong NFS server** (PBS itself), so the share had never mounted since June. PBS had been writing to a local datastore hidden under the mount point until its system disk filled. The NFS service on TrueNAS was also disabled after the Dec 11 recovery. Full write-up: [PIR-001](../incidents/2026-12-31-pbs-silent-backup-failure.md).

### Diagnostic checklist (what found it)

```bash
showmount -e <truenas-ip>                                  # is the export offered?
grep -i nfs /etc/fstab                                     # is the server address right?
timeout 30 mount -v -t nfs -o vers=4.1 <truenas-ip>:<export> /mnt/nfstest   # does a manual mount work?
findmnt -T /mnt/TrueNAS_Backup/.chunks                     # does the datastore path resolve to NFS?
mount --bind / /mnt/rootview && ls -la /mnt/rootview/mnt/TrueNAS_Backup   # anything hidden under the mount?
df -h /                                                    # is the PBS system disk full?
```

### Recovery

1. **Stop, then Start** the PBS VM from Proxmox. A plain Reboot can hang on the stale mount.
2. Confirm that the mount responds: `df -h`
3. If the lock error persists:
   ```bash
   fuser -v /etc/proxmox-backup/.datastore.lck
   systemctl restart proxmox-backup proxmox-backup-proxy
   ```
4. Create a scheduled prune job that matches the retention policy:
   ```bash
   proxmox-backup-manager prune-job create daily-prune --store TrueNAS_Backup --schedule daily \
     --keep-last 3 --keep-daily 7 --keep-weekly 4 --keep-monthly 3
   ```
5. Reclaim space:
   ```bash
   proxmox-backup-manager garbage-collection start TrueNAS_Backup
   proxmox-backup-manager garbage-collection status TrueNAS_Backup
   ```
6. In TrueNAS, check the PBS dataset for a quota, and for periodic snapshots that still hold deleted chunks.
7. Run a manual backup from Proxmox and confirm that it completes.
8. Run a Verify job on `TrueNAS_Backup`.
9. Find the newest good snapshot per VM to measure the backup gap.

### Validation

- [ ] PBS UI responsive, no lock errors
- [ ] Prune job scheduled. GC completed, with free space recovered
- [ ] Manual backup succeeds. Verify passes
- [ ] Backup gap recorded in the CHANGELOG
- [ ] Failure notifications configured ([L10](../architecture/known-limitations.md))
