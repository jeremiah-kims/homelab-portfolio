# ADR-005: Build lab segments as Proxmox virtual networks

- **Status:** Proposed
- **Date:** 2026-12-11

## Context

The physical VLAN migration has been blocked since 2026-06-06 because there's no managed switch and the access point can't tag VLANs. The DFIR / enterprise lab ([roadmap](../roadmap/README.md)) needs isolated networks now. Its VMs all live on the Proxmox host anyway.

## Decision

Create a **VLAN-aware Linux bridge (`vmbr1`) with no physical port**. OPNsense gets a trunk vNIC on it and routes and filters these lab VLANs:

| VLAN | Zone | Subnet | Systems |
|---|---|---|---|
| 70 | Experimental / attacker | `10.10.70.0/24` | Kali, adversary emulation |
| 80 | CORP (simulated enterprise) | `10.10.80.0/24` | DC01, SRV01, WS01, WS02 |
| 90 | SECOPS | `10.10.90.0/24` | Wazuh, Velociraptor, forensic workstation |

Home devices keep the physical network until the switch arrives.

## Alternatives considered

- **Wait for switch + AP:** blocks all lab work on hardware purchases
- **Separate Proxmox SDN zones:** viable later, but more complexity than a single bridge needs right now

## Consequences

- ✅ Segmentation and firewall practice with no new hardware
- ✅ Lab traffic never touches the home network
- ⚠️ Lab and home share one host (VM escape remains the boundary)
- 🔜 Physical VLANs for home devices still planned ([network](../network/README.md#migration-status))
