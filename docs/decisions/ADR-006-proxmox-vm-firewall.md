# ADR-006: Isolate internet-facing VMs with the Proxmox firewall

- **Status:** Accepted (first applied to `svc-mcp`)
- **Date:** 2027-01-01

## Context

The network is still flat ([L3](../architecture/known-limitations.md)). OPNsense can't filter traffic between two machines on the same subnet, because that traffic never passes through it. A new internet-published service (`svc-mcp`, [service doc](../services/mfp-mcp.md)) holds a third-party session token. If it were compromised, nothing would stop it from reaching TrueNAS, Proxmox or PBS.

## Decision

Enforce isolation **at the hypervisor**, with the Proxmox VE firewall on the VM's virtual NIC (`firewall=1`):

```txt
[OPTIONS]
policy_in:  DROP
policy_out: ACCEPT

[RULES]                                   (first match wins)
IN  ACCEPT  src LAN               tcp 22      # admin SSH
IN  ACCEPT  src tunnel-connector  tcp 8000    # only cloudflared may reach the app
OUT ACCEPT  dst OPNsense          udp/tcp 53  # DNS, above the drops
OUT DROP    dst 192.168.0.0/16                # no lateral movement on the LAN
OUT DROP    dst 10.0.0.0/8                    # ...or the planned 10.10.0.0/16 VLANs
OUT DROP    dst 172.16.0.0/12
OUT DROP    dst ::/0                          # no IPv6 path around the IPv4 drops
```

Cluster-level rules keep the host's web UI (8006) and SSH reachable from the LAN before the firewall is turned on, so a bad rule can't lock me out.

## Alternatives considered

- **Wait for VLANs:** blocked on hardware. It also wouldn't filter traffic *within* a VLAN
- **Host firewall inside the VM (ufw/nftables):** a root compromise inside the VM can simply turn it off. Rules at the hypervisor are out of the guest's reach

## Consequences

- ✅ Microsegmentation today, with no new hardware, and the guest can't change it
- ✅ Verified: TrueNAS and Proxmox unreachable from the VM, internet still reachable
- ✅ The pattern can be reused for `svc-minecraft` and other public-facing VMs
- ⚠️ Rules use IP addresses, so hosts need fixed IPs (static or reserved)
- ⚠️ Outbound internet stays open. Narrowing egress to specific destinations would need a proxy or FQDN filtering
- 🔜 Verify the rules survive a host reboot. Apply the same pattern to `svc-minecraft`
