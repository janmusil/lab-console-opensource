#!/bin/bash
# =============================================================================
# Wrapper entrypoint for the STOCK image docker.io/library/mysql.
# Mounted from the host (see podman-compose.yml) - the image itself is not modified.
#
#   1. downloads the ttyd binary (curl is part of the image)
#   2. prepares the lab environment of the mysql OS user in /home/lab
#      (the user's own home is the data directory, which must stay clean);
#      puts mysqlbinlog (shipped with MySQL Shell) on the PATH
#   3. creates /var/log/mysql (server logs) and /backup (dumps and copies)
#   4. starts a ttyd web terminal on $TTYD_PORT, running as the mysql user
#   5. hands over to the image's original entrypoint (docker-entrypoint.sh mysqld ...)
#
# No lab scripts are installed: the labs use only what ships with MySQL
# (mysql, mysqladmin, mysqldump, mysqlsh, mysqlbinlog, mysql_tzinfo_to_sql, ...).
# =============================================================================
TTYD_PORT="${TTYD_PORT:-7681}"
TTYD_BIN="${TTYD_BIN:-/usr/local/bin/ttyd}"
LAB_HOME=/home/lab

# --- 1. ttyd -----------------------------------------------------------------
if [ ! -x "$TTYD_BIN" ]; then
    case "$(uname -m)" in
        aarch64|arm64) TTYD_ARCH=aarch64 ;;
        *)             TTYD_ARCH=x86_64 ;;
    esac
    echo "[ext] downloading ttyd ($TTYD_ARCH) ..."
    VER=$(curl -fsSL https://api.github.com/repos/tsl0922/ttyd/releases/latest 2>/dev/null \
          | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p')
    VER="${VER:-1.7.7}"
    curl -fsSL -o "$TTYD_BIN" \
        "https://github.com/tsl0922/ttyd/releases/download/${VER}/ttyd.${TTYD_ARCH}" \
        && chmod +x "$TTYD_BIN" \
        || echo "[ext] WARNING: could not download ttyd - web terminal unavailable"
fi

# --- 2. shell + client defaults of the mysql OS user -------------------------
# (re)written at every start
mkdir -p "$LAB_HOME"
cat > "$LAB_HOME/.bashrc" <<'RC'
# mysql-lab-ext
export PS1='\[\e[1;32m\]mysql@\h\[\e[0m\]:\[\e[1;34m\]\w\[\e[0m\]\$ '
export PATH="$PATH:/usr/libexec/mysqlsh"   # mysqlbinlog, mysql_config_editor
alias ll='ls -l'
# the image has no clear(1); the console sends "clear && ..." when a lab is selected
clear() { printf '\033[H\033[2J\033[3J'; }
RC
# client defaults for mysql, mysqladmin, mysqldump, mysqlsh: root over the Unix socket
cat > "$LAB_HOME/.my.cnf" <<CNF
[client]
user=root
password=${MYSQL_ROOT_PASSWORD}
[mysql]
table
prompt=mysql>\_
CNF
chmod 600 "$LAB_HOME/.my.cnf"
# a login shell reads .profile / .bash_profile, not .bashrc
echo '[ -f ~/.bashrc ] && . ~/.bashrc  # mysql-lab-ext' > "$LAB_HOME/.profile"
chown -R mysql:mysql "$LAB_HOME"

# --- 3. log and backup areas -------------------------------------------------
mkdir -p /var/log/mysql /backup
chown -R mysql:mysql /var/log/mysql /backup

# --- 4. web terminal ---------------------------------------------------------
if [ -x "$TTYD_BIN" ]; then
    echo "[ext] starting ttyd on port $TTYD_PORT"
    cd "$LAB_HOME"
    gosu mysql env HOME="$LAB_HOME" USER=mysql LOGNAME=mysql SHELL=/bin/bash \
        "$TTYD_BIN" -p "$TTYD_PORT" -W \
        -t fontSize=14 -t theme='{"background": "#121314", "foreground": "#f4f4f4"}' \
        /bin/bash --login &
fi

# --- 5. original image entrypoint -------------------------------------------
exec /usr/local/bin/docker-entrypoint.sh "$@"
