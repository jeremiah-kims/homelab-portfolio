# Runbook: Minecraft Server Upgrade

**Applies to:** `svc-minecraft` (VM 100): Paper, run by `minecraft.service` from `/opt/minecraft/paper.jar`.
**Tooling:** [`scripts/minecraft/update-paper.sh`](../../scripts/minecraft/update-paper.sh)

## Two kinds of update

| Type | Example | Risk | Approach |
|---|---|---|---|
| Patch | New Paper build or plugin update, same MC version | Low | Apply during scheduled restarts |
| Major | New Minecraft version (e.g. 1.21 → 26.1) | High: worlds can't be downgraded | Wait 1–4 weeks for plugin support, rehearse on a clone, back up first |

## Prerequisites

- [ ] Every plugin has a release for the target version (EssentialsX usually lags behind)
- [ ] The Java version meets the target's requirement (26.x needs **Java 25+**)
- [ ] Fresh PBS backup of VM 100, or a rehearsal on a restored clone (see [restore runbook](pbs-restore-test.md))

## Steps

1. Set `MC=` at the top of the script.
2. Run `sudo bash update-paper.sh`. Preflight checks stop the script before anything changes if something isn't ready.
3. Read the output: service `active`, a `Done (…)!` line, and no `Could not load plugin`.
4. Join from Java and from Bedrock (Geyser) through the playit.gg addresses.
5. Record the old → new version in the [CHANGELOG](../../CHANGELOG.md).

## Rollback

```bash
sudo systemctl stop minecraft && sudo mv /opt/minecraft /opt/minecraft.failed \
  && sudo tar xzf /root/mc-backup-<stamp>.tgz -C /opt && sudo systemctl start minecraft
```

## World reset

Use this to start over with a fresh world on a random seed. **Take a backup of VM 100 first:** once the folders are deleted, the backup is the only way back.

```bash
sudo bash -c '
cd /opt/minecraft || exit 1
L=$(grep "^level-name=" server.properties | cut -d= -f2); L=${L:-world}
systemctl stop minecraft
rm -rf "$L" "${L}_nether" "${L}_the_end"
rm -rf plugins/Essentials/userdata plugins/Essentials/warps
sed -i "s/^level-seed=.*/level-seed=/" server.properties
systemctl start minecraft
'
sudo tail -F /opt/minecraft/logs/latest.log     # wait for "Done (...)!"
```

| Resets (stored in the world folders) | Kept |
|---|---|
| Map, builds, inventories, XP, ender chests, advancements | Whitelist, ops, bans, LuckPerms ranks, plugin configs, Geyser/Floodgate |
| Essentials homes, warps, balances (deleted explicitly above) | |

**Gotchas**
- Shutdown can pause on `[MoonriseCommon] Awaiting termination of I/O pool for up to 60s...`. That's normal, so let it finish.
- Use `tail -F`, not `tail -f`. Paper rotates `latest.log` on restart, and `-f` keeps following the old file, so the server looks stuck when it isn't.

## Notes

- **Client versions:** the server runs 26.1.2 (the newest version EssentialsX supports). ViaVersion lets newer Java clients (e.g. 26.3) join. Older clients would need ViaBackwards. Bedrock clients should be on the latest release.
- **playit.gg:** Java uses a TCP tunnel to `25565`, and Bedrock a **UDP** tunnel to `25566`. See [Bedrock access](minecraft-bedrock-playit.md)
- **PROXY protocol:** if it's enabled in playit, it must also be enabled in Paper (`proxy-protocol` in `config/paper-global.yml`), and vice versa. Otherwise players can't connect.
