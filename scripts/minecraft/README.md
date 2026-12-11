# Minecraft (svc-minecraft) scripts

## update-paper.sh

Upgrades the Paper server jar and all plugins to a target Minecraft version in one run.

| Step | What happens |
|---|---|
| Preflight | Checks Java version (26.x needs Java 25+), finds the latest **STABLE** Paper build and verifies its SHA-256, and downloads a release of every plugin built for the target version. Any failure stops the script before anything changes. |
| Backup | Stops the service and tars the whole server folder to `/root/mc-backup-<timestamp>.tgz`. Old jars are also kept in `/opt/minecraft/_old-<timestamp>/`. |
| Upgrade | Swaps in the new `paper.jar` and plugin jars, fixes ownership, restarts the service. |
| Verify | Prints service status and key log lines (`Done`, `Could not load plugin`, errors). |

Plugins managed: EssentialsX, WorldEdit, ViaVersion, LuckPerms (Modrinth), Geyser + Floodgate (GeyserMC).
spark is bundled with Paper and needs no jar.

Also adds a systemd drop-in (`SuccessExitStatus=130 143`) so a clean stop shows as `inactive` instead of `failed`.

### Usage

```bash
# edit MC= at the top first
sudo bash update-paper.sh
```

Recommended: take a PBS backup of VM 100 first, or rehearse on a restored clone (VM 999) with its NIC disconnected.

### Rollback

Worlds can't be downgraded, so restore the whole folder:

```bash
sudo systemctl stop minecraft && sudo mv /opt/minecraft /opt/minecraft.failed \
  && sudo tar xzf /root/mc-backup-<stamp>.tgz -C /opt && sudo systemctl start minecraft
```
