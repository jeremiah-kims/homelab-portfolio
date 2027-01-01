# Runbook: Bedrock Access (Geyser + playit.gg) and Whitelisting

**Applies to:** `svc-minecraft` (VM 100): Paper 26.1.2 with Geyser + Floodgate, published through playit.gg ([ADR-004](../decisions/ADR-004-playit-for-game-traffic.md)).
**Status:** Open. Bedrock connections time out at the tunnel (2026-12-31). Tunnel is being recreated.

## How it fits together

```txt
Bedrock client ──UDP──> playit public address:<public port>
                              │  (outbound tunnel from the playit agent on VM 100)
                              ▼
                     127.0.0.1:25566  Geyser (UDP) ──> Paper (Java)
```

- **Geyser** listens on **UDP 25566** (not Bedrock's default 19132).
- The playit **public port is different** from 25566. Players use the public address and port. Geyser keeps 25566.
- The **playit agent runs on VM 100**, so the tunnel's local address is `127.0.0.1:25566`.

## Setup checklist

1. **Tunnel type: "Minecraft Bedrock (with Geyser)".** playit's plain Bedrock tunnel expects Mojang's Bedrock Dedicated Server and warns about NetherNet/RakNet. Its `transport=raknet` tip does **not** apply to Geyser.
2. **Local address:** `127.0.0.1`, **local port** `25566`. New tunnels default to local port 19132.
3. **Advertise the public port:** in `plugins/Geyser-Spigot/config.yml`, set
   ```yaml
   bedrock:
     port: 25566
     broadcast-port: <playit public port>
   ```
   Otherwise Geyser advertises 25566 in its ping, and clients behind the tunnel try the wrong port.
4. **Apply without a full restart:** `sudo systemctl restart playit`, then `/geyser reload` in-game. A full `systemctl restart minecraft` kicks everyone online.
5. **Client:** Bedrock → Servers → Add Server. **Address** is the playit host only (no `:port`). **Port** is the playit public port (the field defaults to 19132). Consoles can't add custom servers without a workaround such as BedrockConnect.
6. **PROXY protocol:** leave it off unless it's enabled in *both* the playit tunnel and the Geyser config.

## Diagnostics (in order)

```bash
# 1. Is Geyser listening?
sudo ss -ulnp | grep java                                   # expect *:25566 java

# 2. Where should the tunnel point?
pgrep -f playit >/dev/null && echo "agent on this VM → 127.0.0.1:25566"

# 3. Does the agent know about the tunnel?
sudo journalctl -u playit -n 30 --no-pager
sudo apt install --only-upgrade -y playit && sudo systemctl restart playit

# 4. Do packets arrive from the tunnel?
sudo tcpdump -ni any udp port 25566 -c 10
```

Then, in-game as an op: `/geyser connectiontest <public-address> <public-port>`.

| Result | Meaning | Next step |
|---|---|---|
| Client: *Unable to connect to world* / timeout, with no packets in tcpdump | Traffic never reaches the VM | Check the tunnel's agent binding and local address, update or restart the agent, or recreate the tunnel |
| Packets arrive, but it still fails | The tunnel works, and Geyser's replies are the problem | Check `broadcast-port` and PROXY protocol |
| *Name does not resolve* | The `:port` was included in the address, or there's a typo | Use the host only, or the numeric IP from the tunnel page |
| *Outdated Geyser* | The Bedrock app is newer than the Geyser build | Update the Geyser jar |
| *Not whitelisted* | Connectivity works | See below |

## Whitelisting

In-game, as an op (applies immediately):

```txt
/whitelist add <JavaName>
/fwhitelist add <Gamertag>        # Bedrock, no "." prefix; quote names with spaces
/whitelist list
/whitelist remove <Name>
```

**"Can't find an existing account"** (`fwhitelist`): Floodgate resolves gamertags through GeyserMC's database, which only knows accounts that have joined a Geyser server before. Workaround: `/whitelist off`, have the player join once, then `/whitelist add .<Gamertag>` while they're online, then `/whitelist on`.

**From SSH:** the server runs under systemd with no console. Either enable RCON (`enable-rcon=true`, a long random `rcon.password`, port 25575, never tunneled or exposed) and use `mcrcon`, or edit `whitelist.json` (needs UUIDs and a restart). Check who's an op in `/opt/minecraft/ops.json`.
