# Services

Design and security write-ups for individual services, for those complex enough to need more than an inventory row. Day-to-day operations live in [runbooks](../runbooks/README.md).

| Service | What it is | Exposure |
|---|---|---|
| [`svc-mcp`](mfp-mcp.md) | Self-hosted MCP server connecting Claude to MyFitnessPal | Cloudflare Tunnel + Access + OAuth passcode. Proxmox firewall isolation |
