# ADR-004: Route public game traffic through playit.gg

- **Status:** Accepted
- **Date:** 2026-12-11

## Context

`svc-minecraft` was published with two WAN port forwards on OPNsense (TCP 25565 for Java, UDP 25566 for Bedrock via Geyser). That gave every player, and every internet scanner, the home IP address. It's a disclosure risk, and it makes the home connection a DDoS target. Cloudflare Tunnel ([ADR-002](ADR-002-cloudflare-tunnel-for-web-apps.md)) doesn't carry raw game TCP/UDP for ordinary clients.

## Decision

Run the **playit.gg** agent, which connects outbound and exposes Java (TCP) and Bedrock (UDP) through playit's addresses. Then disable both WAN port-forward rules.

## Alternatives considered

- **Keep port forwards + DDNS:** a DNS name still resolves to the home IP
- **Tailscale:** no public exposure at all, but every player must install it, and Bedrock consoles can't
- **Self-managed VPS relay (WireGuard + forwarding):** most control, but ongoing cost and upkeep

## Consequences

- ✅ Home IP no longer published. No inbound WAN ports remain
- ✅ No change for players beyond the new address
- ⚠️ Third-party dependency for availability
- ⚠️ The server sees players as coming from playit's IP unless PROXY protocol is enabled (affects IP bans and future log analysis)
- ⚠️ Bedrock needs a Geyser-specific tunnel type and `broadcast-port` set to the public port ([runbook](../runbooks/minecraft-bedrock-playit.md))
- ⚠️ Tunneled traffic still lands on the flat LAN. A DMZ segment is still needed ([L4](../architecture/known-limitations.md))
