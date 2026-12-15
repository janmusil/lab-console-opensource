#!/bin/bash
# =============================================================================
# Wrapper entrypoint for the STOCK image docker.io/library/mongo.
# Mounted from the host (see podman-compose.yml) - the image itself is not modified.
#
#   1. downloads the ttyd binary (the image has no curl/wget, so mongosh's
#      built-in fetch() is used - mongosh ships its own Node.js runtime)
#   2. prepares the lab environment of the mongodb OS user in /home/lab
#      (the user's own home is the data directory, which must stay clean)
#   3. creates /var/log/mongodb (server log) and /backup (dumps and copies)
#   4. starts a ttyd web terminal on $TTYD_PORT, running as the mongodb user
#   5. in the background: waits for mongod and initiates the single-node
#      replica set "rs0" once (oplog, transactions and change streams need it)
#   6. hands over to the image's original entrypoint (docker-entrypoint.sh mongod ...)
#
# No lab scripts are installed: the labs use only what ships with MongoDB
# (mongosh, mongod, mongodump, mongorestore, mongoexport, mongoimport,
# mongostat, mongotop, mongofiles, bsondump).
# =============================================================================
TTYD_PORT="${TTYD_PORT:-7681}"
TTYD_BIN="${TTYD_BIN:-/usr/local/bin/ttyd}"
LAB_HOME=/home/lab
RS_NAME="${RS_NAME:-rs0}"

# mongosh runs as the mongodb user with the lab home as HOME
mongosh_lab() { gosu mongodb env HOME="$LAB_HOME" mongosh "$@"; }

mkdir -p "$LAB_HOME"
chown mongodb:mongodb "$LAB_HOME"

# --- 1. ttyd -----------------------------------------------------------------
if [ ! -x "$TTYD_BIN" ]; then
    case "$(uname -m)" in
        aarch64|arm64) TTYD_ARCH=aarch64 ;;
        *)             TTYD_ARCH=x86_64 ;;
    esac
    echo "[ext] downloading ttyd ($TTYD_ARCH) ..."
    cat > /tmp/dl-ttyd.js <<JS
const fs = require('fs');
async function get(url) {
  const r = await fetch(url);
  if (!r.ok) throw new Error(url + ' -> HTTP ' + r.status);
  return r;
}
(async () => {
  let ver = '1.7.7';
  try { ver = (await (await get('https://api.github.com/repos/tsl0922/ttyd/releases/latest')).json()).tag_name || ver; } catch (e) {}
  const buf = Buffer.from(await (await get('https://github.com/tsl0922/ttyd/releases/download/' + ver + '/ttyd.${TTYD_ARCH}')).arrayBuffer());
  fs.writeFileSync('${TTYD_BIN}', buf, { mode: 0o755 });
})().catch(e => { print('ERR ' + e); process.exitCode = 1; });
JS
    HOME=/tmp mongosh --nodb --quiet --file /tmp/dl-ttyd.js \
        || echo "[ext] WARNING: could not download ttyd - web terminal unavailable"
    rm -f /tmp/dl-ttyd.js
fi

# --- 2. shell + client defaults of the mongodb OS user -----------------------
# (re)written at every start
cat > "$LAB_HOME/.bashrc" <<'RC'
# mongodb-lab-ext
export PS1='\[\e[1;32m\]mongodb@\h\[\e[0m\]:\[\e[1;34m\]\w\[\e[0m\]\$ '
alias ll='ls -l'
# the console sends "clear && ..." when a lab is selected
clear() { printf '\033[H\033[2J\033[3J'; }
RC
# a login shell reads .profile / .bash_profile, not .bashrc
echo '[ -f ~/.bashrc ] && . ~/.bashrc  # mongodb-lab-ext' > "$LAB_HOME/.profile"
# no telemetry prompt from mongosh
printf 'mongosh:\n  enableTelemetry: false\n' > /etc/mongosh.conf
chown -R mongodb:mongodb "$LAB_HOME"

# --- 3. log and backup areas -------------------------------------------------
mkdir -p /var/log/mongodb /backup
chown -R mongodb:mongodb /var/log/mongodb /backup

# --- 4. web terminal ---------------------------------------------------------
if [ -x "$TTYD_BIN" ]; then
    echo "[ext] starting ttyd on port $TTYD_PORT"
    cd "$LAB_HOME"
    gosu mongodb env HOME="$LAB_HOME" USER=mongodb LOGNAME=mongodb SHELL=/bin/bash \
        "$TTYD_BIN" -p "$TTYD_PORT" -W \
        -t fontSize=14 -t theme='{"background": "#121314", "foreground": "#f4f4f4"}' \
        /bin/bash --login &
fi

# --- 5. single-node replica set ----------------------------------------------
(
    for _ in $(seq 1 120); do
        if mongosh_lab --quiet --eval 'db.hello().ok' >/dev/null 2>&1; then
            mongosh_lab --quiet --eval "
              try { rs.status(); }
              catch (e) {
                rs.initiate({ _id: '${RS_NAME}', members: [ { _id: 0, host: '$(hostname):27017' } ] });
              }" >/dev/null 2>&1
            echo "[ext] replica set ${RS_NAME} ready"
            exit 0
        fi
        sleep 1
    done
    echo "[ext] WARNING: mongod did not answer - replica set not initiated"
) &

# --- 6. original image entrypoint -------------------------------------------
exec /usr/local/bin/docker-entrypoint.sh "$@"
