# ADR-003: Store PBS backups on TrueNAS over NFS

- **Status:** Accepted (risk tracked as [L2](../architecture/known-limitations.md))
- **Date:** 2026

## Context

Proxmox Backup Server needs a datastore with more capacity than the 1 TB SSD. The only bulk storage is the mirrored HDD pool managed by TrueNAS on the same host.

## Decision

Export a dedicated dataset (`Hoard/Proxmox_Backup`) from TrueNAS over NFS and mount it as the PBS datastore. Exclude the PBS and TrueNAS VMs from image backups.

## Alternatives considered

- **PBS datastore on the SSD:** not enough capacity, and it competes with VM disks
- **Dedicated backup hardware:** the right long-term answer, deferred for cost

## Consequences

- ✅ Uses mirrored storage. Retention and verification run on the PBS side
- ✅ Restore path validated (2026-05-30)
- ⚠️ **Same failure domain:** losing the host could take out both data and backups
- ⚠️ Boot-order dependency on NFS caused an outage that is now fixed ([runbook](../runbooks/pbs-datastore-nfs-mount.md))
- 🔜 Planned: off-host PBS and offsite replication
