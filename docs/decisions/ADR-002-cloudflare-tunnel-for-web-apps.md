# ADR-002: Publish web apps through Cloudflare Tunnel + Access

- **Status:** Accepted
- **Date:** 2026

## Context

Some self-hosted web apps (Actual Budget, the Proxmox UI) need to be reachable remotely over HTTPS without exposing the home IP or opening inbound ports.

## Decision

Use **Cloudflare Tunnel**, which connects outbound from inside the network, and put **Cloudflare Access** in front of each published app to enforce MFA before any traffic reaches the origin.

## Alternatives considered

- **Port forward + reverse proxy (NGINX / NPM):** exposes the home IP and leaves an open port to defend
- **VPN only:** strongest option, but every client needs a VPN app. It's still the target for management access ([L7](../architecture/known-limitations.md))

## Consequences

- ✅ No inbound WAN ports, TLS handled at the edge, identity check before the origin
- ✅ Origin IP stays private
- ⚠️ Depends on a third party (Cloudflare) for availability
- ⚠️ Only suits HTTP(S). Raw TCP/UDP game traffic needs a different answer ([ADR-004](ADR-004-playit-for-game-traffic.md))
