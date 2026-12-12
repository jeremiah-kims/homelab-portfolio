# ADR-001: Run OPNsense as a VM on the Proxmox host

- **Status:** Accepted
- **Date:** 2026 (initial build)

## Context

The lab needed a real firewall/router (routing, DHCP, DNS, and later VLANs and IDS) on a budget of one physical machine with two NICs. The ISP's combined router/AP couldn't be used behind OPNsense.

## Decision

Run OPNsense as a VM on Proxmox, with one NIC passed to the WAN (ISP ONT) and one to the LAN, and put it fully in-path. A standalone access point sits behind it for wireless.

## Alternatives considered

- **Dedicated firewall appliance:** more resilient, but adds hardware cost and power draw
- **ISP router only:** no segmentation, IDS, or meaningful rule control

## Consequences

- ✅ Enterprise-grade firewall features with no extra hardware
- ✅ Snapshots and backups of the firewall VM itself
- ⚠️ Proxmox maintenance or failure takes the whole home offline ([L9](../architecture/known-limitations.md))
- ⚠️ Firewall and workloads share a hypervisor (VM escape risk)
