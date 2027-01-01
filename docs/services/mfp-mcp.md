# Service: MyFitnessPal MCP Server (`svc-mcp`)

**Live since:** 2027-01-01 · **Operations:** [runbook](../runbooks/mfp-mcp.md) · **Isolation design:** [ADR-006](../decisions/ADR-006-proxmox-vm-firewall.md)

A self-hosted [Model Context Protocol](https://modelcontextprotocol.io) server that lets Claude read and log my MyFitnessPal diary. It runs the open-source `delize/myfitness-mcp` project (MIT) pinned to a reviewed commit, in a hardened container on a dedicated VM. It's published to the internet with **no inbound ports** and three independent layers of authentication.

## Request path

```mermaid
flowchart TB
    claude(["Claude (Anthropic API IP ranges)"]) -->|"Access: Bypass by IP"| cf
    me(["My browser"]) -->|"Access: Allow by email"| cf
    cf["Cloudflare edge + Access<br/>mcp.&lt;domain&gt;"] -. "existing outbound tunnel" .-> cfd
    cfd["cloudflared on infra-nginx VM"] -->|"8000/tcp, the only allowed source"| vm
    subgraph vm["svc-mcp VM: Proxmox firewall, default-deny"]
        ctr["Docker container 'mfp'<br/>read-only, caps dropped"]
    end
    ctr -->|"HTTPS + stored session token"| mfp(["MyFitnessPal"])
```

The tunnel points straight at the VM. Nginx isn't in this path.

## Defense in depth

| Layer | Control | What it stops |
|---|---|---|
| Edge | Cloudflare Tunnel (outbound only) | Inbound exposure. No WAN ports, and the origin IP stays private |
| Edge identity | Cloudflare Access: Anthropic's published IP ranges bypass, my email is allowed, everyone else is blocked | Random internet traffic reaching the origin |
| App auth | Server-side OAuth (DCR + PKCE) gated by a 64-hex-character passcode | Other Claude users. The bypass ranges are shared by all Claude users, **so the passcode is the real authentication** |
| App hardening | `MCP_ALLOWED_HOSTS` Host allow-list (wrong Host → 421) | Host-header and DNS-rebinding tricks |
| Container | `read_only`, `tmpfs /tmp`, `cap_drop: ALL`, `no-new-privileges`, secrets mounted read-only | Privilege escalation and persistence inside the container |
| Secrets | `.env` and `cookies.json` are mode `600`, in a `700` directory, owned by the container UID | Other local users reading credentials |
| Network | Proxmox per-VM firewall: inbound only SSH from the LAN and 8000 from the tunnel connector; **outbound drops to every private range and all IPv6**, with DNS to OPNsense allowed above the drops | Lateral movement to TrueNAS, Proxmox, and future VLANs if the VM is compromised ([ADR-006](../decisions/ADR-006-proxmox-vm-firewall.md)) |
| Supply chain | Upstream repo pinned to a specific commit; image tagged with that commit | Silent upstream changes |
| Claude side | Write tools (`delete_food_entry`, `update_food_entry`, `set_goals`, `create_food`) set to ask first. `create_food` with `share_public=True` is never used, because it can't be undone | Unintended or irreversible changes to the diary |

## Verification

| Test | Expected | Result |
|---|---|---|
| VM → internet (`https://github.com`) | Reachable | ✅ HTTP/2 200 |
| VM → TrueNAS | Blocked | ✅ 100% packet loss |
| VM → Proxmox web UI | Blocked | ✅ Timed out |
| Public `/mcp` after the Access login, without a token | Rejected | ✅ `invalid_token` |
| Server login to MyFitnessPal | Works | ✅ |
| Claude connector | Works | ✅ |
| Pre-deployment sandbox (same commit) | No passcode → won't start · no token → 401 · wrong passcode → 401 · wrong Host → 421 · full OAuth + PKCE flow → 19 tools | ✅ |

**Not yet verified:**
- [ ] Port 8000 is unreachable from LAN devices other than the tunnel connector
- [ ] Firewall rules and the container come back after a host reboot
- [ ] VM sizing recorded (plan: Ubuntu Server 24.04, 1 vCPU, 2 GB RAM, 20 GB disk)

## Problems solved during the build

| Symptom | Cause | Fix |
|---|---|---|
| DNS timeouts | Wrong gateway entered at install | Tested both candidate routers with `dig` and a temporary route, then moved gateway and DNS to OPNsense via netplan (`netplan try`) |
| First firewall draft incomplete | Covered only LAN IPv4. IPv6 and other private ranges were open | Added drops for all RFC 1918 ranges and `::/0` |
| `MyfitnesspalLoginError` | MyFitnessPal returned an HTML page instead of JSON, meaning a bad session token rather than a block | Captured a fresh token from a clean private-browsing login |
| "Not Found" after the Access login | Hostname opened without the `/mcp` path | Use the full endpoint path |

## Known risks

| Risk | Status |
|---|---|
| The MyFitnessPal session token is unencrypted on the VM **and in every backup of it** | Accepted ([L12](../architecture/known-limitations.md)) |
| The VM keeps open internet egress, so a root compromise could exfiltrate the token | Accepted. Egress to private ranges is blocked |
| The Access email login has no MFA (the email account itself must have MFA) | Open ([L13](../architecture/known-limitations.md)) |
| Python dependencies aren't pinned, so a rebuild may pull newer versions | Open |
| The integration is unofficial and may conflict with MyFitnessPal's terms or break without notice | Accepted |

## Next steps

- [ ] SSH keys on `svc-mcp`, with password login disabled
- [ ] MFA on the Cloudflare Access login
- [ ] Pin Python dependencies
- [ ] Monthly reminder to renew the session token
- [ ] Move to the Servers VLAN once segmentation is deployed, then update the IP, the tunnel route and the firewall rules
