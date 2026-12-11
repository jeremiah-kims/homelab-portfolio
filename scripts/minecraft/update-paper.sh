#!/usr/bin/env bash
# update-paper.sh — upgrade the Paper server jar + plugins on svc-minecraft
#
# Usage:   sudo bash update-paper.sh
#
# Safety model:
#   1. Preflight checks run first (Java version, stable Paper build, a release of
#      every plugin for the target MC version). If anything fails, NOTHING changes.
#   2. Server is stopped and the whole server folder is tarred to /root before
#      any file is replaced. Old jars are also kept in $DIR/_old-<timestamp>/.
#   3. Server is restarted and the log is checked for errors.
#
# Rollback (worlds can't be downgraded — restore the whole folder):
#   sudo systemctl stop minecraft && sudo mv /opt/minecraft /opt/minecraft.failed \
#     && sudo tar xzf /root/mc-backup-<stamp>.tgz -C /opt && sudo systemctl start minecraft

# ---------- config ----------
MC="26.1.2"                       # target Minecraft version
SVC="minecraft"                   # systemd service name
DIR="/opt/minecraft"              # server folder
JAR="paper.jar"                   # jar that ExecStart runs
RUN_AS="minecraft"                # user the service runs as
UA="jk-homelab/1.0 (github.com/jeremiah-kims)"   # Paper's API requires a contact User-Agent

[ "$(id -u)" -eq 0 ] || { echo "Run with sudo"; exit 1; }
P="$DIR/plugins"; STAMP=$(date +%F-%H%M); B="$DIR/_old-$STAMP"; T=$(mktemp -d)
command -v jq >/dev/null || apt-get install -y jq </dev/null >/dev/null

# ---------- preflight: nothing changes until all of this passes ----------
[ -f "$DIR/$JAR" ] || { echo "STOP: $DIR/$JAR not found"; exit 1; }

# 26.x requires Java 25+
JV=$(java -version 2>&1 | awk -F'"' '/version/{split($2,v,".");print v[1]}')
[ "${MC%%.*}" -ge 26 ] && [ "${JV:-0}" -lt 25 ] && { echo "STOP: $MC needs Java 25+, you have Java ${JV:-none}. See docs.papermc.io/misc/java-install"; exit 1; }

# Latest STABLE Paper build for $MC (Fill v3 API), verified by SHA-256
read -r PURL PSHA < <(curl -s -H "User-Agent: $UA" "https://fill.papermc.io/v3/projects/paper/versions/$MC/builds" \
  | jq -r '(map(select(.channel=="STABLE"))[0] // empty) | .downloads."server:default" | "\(.url) \(.checksums.sha256)"')
[ -n "$PURL" ] || { echo "STOP: no stable Paper build for $MC"; exit 1; }
curl -fsSL -H "User-Agent: $UA" -o "$T/paper.jar" "$PURL" && echo "$PSHA  $T/paper.jar" | sha256sum -c --quiet \
  || { echo "STOP: Paper download/checksum failed"; exit 1; }

# Plugins: Modrinth (newest release tagged for $MC) / GeyserMC (latest Spigot build)
mr() { curl -sG -A "$UA" "https://api.modrinth.com/v2/project/$1/version" \
         --data-urlencode 'loaders=["paper","spigot","bukkit"]' --data-urlencode "game_versions=[\"$MC\"]" \
       | jq -r '([.[]|select(.version_type=="release")][0] // empty) | .files | (map(select(.primary)) + .)[0].url // empty'; }
gm() { echo "https://download.geysermc.org/v2/projects/$1/versions/latest/builds/latest/downloads/spigot"; }
declare -A U=(
  [EssentialsX]="$(mr essentialsx)"
  [WorldEdit]="$(mr worldedit)"
  [ViaVersion]="$(mr viaversion)"
  [LuckPerms]="$(mr luckperms)"
  [Geyser-Spigot]="$(gm geyser)"
  [floodgate-spigot]="$(gm floodgate)"
)
for n in "${!U[@]}"; do
  [ -n "${U[$n]}" ] || { echo "STOP: $n has no release for $MC"; exit 1; }
  curl -fsSL -A "$UA" -o "$T/$n.jar" "${U[$n]}" || { echo "STOP: download failed for $n"; exit 1; }
done
echo "Preflight OK: Java $JV, Paper $MC, all ${#U[@]} plugins downloaded."

# ---------- clean-stop fix (SIGINT exit 130 shows 'inactive', not 'failed') ----------
mkdir -p "/etc/systemd/system/$SVC.service.d"
printf '[Service]\nSuccessExitStatus=130 143\n' > "/etc/systemd/system/$SVC.service.d/override.conf"
systemctl daemon-reload

# ---------- upgrade ----------
systemctl stop "$SVC"; systemctl reset-failed "$SVC" 2>/dev/null
tar czf "/root/mc-backup-$STAMP.tgz" -C "$(dirname "$DIR")" "$(basename "$DIR")" \
  || { echo "STOP: backup failed, server left stopped"; exit 1; }
mkdir -p "$B/plugins"
mv "$DIR/$JAR" "$B/" && cp "$T/paper.jar" "$DIR/$JAR"
for n in "${!U[@]}"; do mv "$P/$n"*.jar "$B/plugins/" 2>/dev/null; cp "$T/$n.jar" "$P/$n.jar"; done
chown -R "$RUN_AS:$RUN_AS" "$DIR"
rm -rf "$T"

systemctl start "$SVC"
echo "Started. Backup: /root/mc-backup-$STAMP.tgz. Checking log in 60s..."; sleep 60
systemctl is-active "$SVC"
grep -iE "starting minecraft server version|could not load|error|done \(" "$DIR/logs/latest.log" | tail -25
