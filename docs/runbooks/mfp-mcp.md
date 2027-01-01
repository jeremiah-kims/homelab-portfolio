# Runbook: MyFitnessPal MCP Server (`svc-mcp`)

**Design and security:** [service doc](../services/mfp-mcp.md). App directory: `~/mfp` on `svc-mcp`.

## Renew the MyFitnessPal session token (about every 30 days)

1. Log in at myfitnesspal.com in a **new private/incognito window**.
2. Copy the full value of the `__Secure-next-auth.session-token` cookie.
3. Close the window **without logging out**, since logging out would invalidate the token.
4. On the VM, paste the token without it appearing on screen or in shell history:
   ```bash
   cd ~/mfp && read -rsp "Paste token: " T; echo
   printf '{"__Secure-next-auth.session-token":"%s"}' "$T" \
     | sudo install -m 600 -o 1000 -g 1000 /dev/stdin secrets/cookies.json
   unset T
   ```
5. No restart is needed. Run the login test below.

## Test the MyFitnessPal login

```bash
cd ~/mfp && sudo docker compose exec mfp python -c \
  "from myfitnesspal_mcp.server import get_mfp_client as g; print('OK, user', g().user_id)" 2>&1 | tail -1
```

An HTML page or a `MyfitnesspalLoginError` means the token is bad. Renew it.

## Start, rebuild, logs

```bash
cd ~/mfp && sudo docker compose up -d --build     # start / rebuild
cd ~/mfp && sudo docker compose logs --tail 50    # logs
```

The log warning "No cookies.sqlite under MFP_FIREFOX_PROFILE_DIR" is expected, because the server falls back to `cookies.json`.

## After a container restart

OAuth logins are kept only in memory. In Claude, **reconnect the connector** and enter the passcode again (it's in the password manager).

## Retest isolation after any network or firewall change

```bash
curl -m 5 -sI https://github.com | head -1        # should answer
ping -c 2 -W 2 <truenas-ip>                        # should FAIL
curl -m 5 -k https://<proxmox-ip>:8006             # should FAIL
```

## Proxmox firewall lockout recovery

At the host's physical console: `pve-firewall stop`, then set `enable: 0` in `/etc/pve/firewall/cluster.fw`. Fix the rules before turning the firewall back on.

## Emergency shutoff

`cd ~/mfp && sudo docker compose down`, or delete the tunnel route in Cloudflare.

## Full removal

Delete the Claude connector, the Cloudflare tunnel route, the Access application, the VM, **and its backups**, because the backups contain the session token.
