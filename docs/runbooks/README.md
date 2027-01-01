# Runbooks

Step-by-step procedures, written so that they can be followed under pressure.

| Runbook | Use when |
|---|---|
| [PBS restore test](pbs-restore-test.md) | Monthly backup validation, or before risky changes |
| [PBS datastore unavailable at boot (NFS)](pbs-datastore-nfs-mount.md) | PBS datastore unavailable after a reboot, or lock errors after a storage outage |
| [TrueNAS fails to boot after an update](truenas-boot-environment-recovery.md) | Kernel panic / no root filesystem after a TrueNAS update |
| [MyFitnessPal MCP server](mfp-mcp.md) | Token renewal, login test, reconnecting Claude, isolation retest, shutoff |
| [Minecraft Bedrock access + whitelisting](minecraft-bedrock-playit.md) | Bedrock players can't connect through playit, or need whitelisting |
| [Minecraft server upgrade](minecraft-update.md) | Upgrading Paper or plugins on `svc-minecraft` |

**Format:** purpose → prerequisites → steps → validation → rollback.
