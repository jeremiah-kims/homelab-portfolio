# Runbooks

Step-by-step procedures, written so that they can be followed under pressure.

| Runbook | Use when |
|---|---|
| [PBS restore test](pbs-restore-test.md) | Monthly backup validation, or before risky changes |
| [PBS datastore unavailable at boot (NFS)](pbs-datastore-nfs-mount.md) | PBS shows the datastore as unavailable after a reboot |
| [Minecraft server upgrade](minecraft-update.md) | Upgrading Paper or plugins on `svc-minecraft` |

**Format:** purpose → prerequisites → steps → validation → rollback.
