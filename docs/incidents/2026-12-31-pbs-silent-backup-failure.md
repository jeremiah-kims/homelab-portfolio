# PIR-001: Seven-Month Silent Backup Failure (PBS → TrueNAS)

| Field | Value |
|---|---|
| Detected | 2026-12-11 (failed job logs reviewed during a TrueNAS outage) |
| Resolved | 2026-12-31 |
| Duration | ~7 months without a successful backup (2026-06-03 → 2026-12-31) |
| Severity | High: no restorable backup newer than June for any VM |
| Data loss | None. No restore was needed during the gap |
| Affected | Daily backup job for VMs 100–103 (`svc-minecraft`, `infra-opnsense`, `svc-actual`, `infra-nginx`) |

## Summary

The NFS mount that connects Proxmox Backup Server to its TrueNAS datastore pointed at the **wrong host**: PBS's own address instead of TrueNAS. With nothing mounted, PBS created a new datastore in the empty local mount folder and wrote backups to its own 28 GB system disk until the disk was full. Every backup after that failed. The failure alerts went only to the local root mailbox, so the failure went unnoticed for seven months.

## Timeline

| Date | Event |
|---|---|
| 2026-05-11 | Last backups written to the real TrueNAS datastore |
| 2026-05-31 | fstab path corrected for an earlier NFS boot issue ([runbook](../runbooks/pbs-datastore-nfs-mount.md)). **The server address in the same line was wrong** (most likely introduced here) |
| ~2026-06-01 | Mount fails. PBS datastore created on the local disk inside the unmounted mount folder |
| 2026-06-01 → 06-03 | Backups of VMs 100–101 land on the PBS system disk, which fills to 100% |
| 2026-06-04 | "PBS ↔ TrueNAS connectivity issues" noted in the changelog and deferred. The symptom was seen but its cause wasn't found |
| 2026-06-03 → 12-31 | Every nightly job fails (lock timeouts, then "No such device"). Alerts go to `mail-to-root` only |
| 2026-12-11 | TrueNAS boot failure ([runbook](../runbooks/truenas-boot-environment-recovery.md)) prompts a review of the job logs. Incident opened |
| 2026-12-31 | Root cause found and fixed. Fresh backups of all four VMs confirmed on TrueNAS |

## Root cause

1. **Wrong NFS server address in `/etc/fstab` on PBS.** The mount pointed at PBS itself, so every mount attempt hung until systemd killed it.
2. **Unprotected mount folder.** When the share wasn't mounted, `/mnt/TrueNAS_Backup` was an ordinary writable folder, so PBS treated it as the datastore path and wrote locally.
3. **No effective alerting.** Job-failure notifications were routed only to the local root mailbox.

**Contributing:** after the 2026-12-11 TrueNAS recovery, the NFS service was disabled, so the share would have been unreachable even with the correct address. The systemd automount placeholder also made the mount look "active" while nothing was mounted behind it.

## Investigation highlights

- `showmount -e <truenas>` listed the export, which proved TrueNAS was serving it.
- Manual `mount -t nfs -o vers=4.1` and `vers=3` against TrueNAS **both succeeded**. That ruled out the network, the NFS version and permissions, and pointed at the fstab entry.
- `grep` of `/etc/fstab` showed the server address was PBS's own IP.
- A bind mount of `/` exposed a **second, local datastore** hidden under the mount point (created in June, 23 GB, root disk 100% full).
- Comparing the newest snapshot per VM in each location produced the timeline: TrueNAS stopped at May 11, local at June 3.

## Resolution

1. Took PBS-independent `vzdump` backups of all VMs before changing anything.
2. Enabled the NFS service on TrueNAS (with start on boot).
3. Corrected the server address in `/etc/fstab`, reloaded systemd and remounted. Verified with `findmnt -T` that the datastore path resolves to NFS.
4. Removed the stray local datastore, which freed the PBS system disk.
5. Ran the full backup job. Confirmed new snapshots for VMs 100–103 **from the TrueNAS side**.

## Prevention

| Action | Status |
|---|---|
| Route Proxmox + PBS notifications to email / phone ([L10](../architecture/known-limitations.md)) | Open |
| Make the local mount folder immutable (`chattr +i`), so an unmounted share fails loudly instead of filling the local disk ([L11](../architecture/known-limitations.md)) | Open |
| Weekly PBS verify job + scheduled prune and garbage collection | Open |
| PBS reboot test: confirm the datastore path resolves to NFS after a cold boot | Open |
| Restrict NFS exports to the specific client hosts (they currently allow any host) | Open |
| After any change to a mount: check **where the data lands**, not just whether the job succeeds | Adopted |
| Never defer an unexplained backup symptom (the June 4 note) | Adopted |

## Lessons learned

- **A successful job doesn't prove the data is where you think it is.** Check the destination directly (`findmnt -T`, and listing files from the storage side).
- **Monitoring that nobody sees isn't monitoring.** The alerts existed, but they went to a mailbox nobody reads.
- **Unexplained symptoms need closure.** The June "connectivity issues" note was this incident, seven months early.
- **Take a safety backup before the fix.** Backing up to a separate target first meant the cleanup risked nothing.
