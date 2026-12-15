# MySQL stack - notes

Platform description and user guide: [../README.md](../README.md). This file covers only what is
specific to MySQL.

## Contents

| Item | Value |
|---|---|
| Database container | `mysql-db` (service `mysql-db`) |
| Image | `docker.io/library/mysql:9.7` (stock, not modified) - MySQL Community Server 9.7.4, MySQL Shell 9.7.1 |
| Platform | `linux/amd64` (emulated on Apple Silicon, as in the other stacks) |
| Terminal user | the `mysql` OS user, login shell, home `/home/lab` |
| Volumes | `mysql-lab-data` (`/var/lib/mysql`), `mysql-lab-backup` (`/backup`: dumps, clones, binary log copies) |
| Host ports | 3306 (MySQL), 7684 (direct ttyd) |
| Licence | none to accept (GPL v2 Community Edition) |

9.7 is an **innovation release**; `mysql:8.4` is the LTS. The labs follow the
[MySQL 9.7 Reference Manual](https://dev.mysql.com/doc/refman/9.7/en/). To try them on the LTS set
`DB_IMAGE=docker.io/library/mysql:8.4` - some statements and variables differ (for example
`SHOW BINARY LOG STATUS`, `SHOW REPLICA STATUS`, `mysql_native_password`).

## Prerequisites

The common prerequisites (podman, compose tool, internet access on the first start, free ports,
browser) are listed in [README section 3.1](../README.md#31-prerequisites). In addition for MySQL:

* **Licence:** none.
* **Resources:** about 2 CPU cores, 2 GB RAM and 5 GB free disk (the backup, clone and replication labs write to `mysql-lab-backup` and `/tmp`; the labs delete their copies).
* **Privileges:** the container is not privileged; rootless podman is sufficient.
* **Registry:** `docker.io` must be reachable.
* **Ports:** 3306 (MySQL) and 7684 (direct terminal) free on the host.

## Start

```bash
cd mysql
cp .env.example .env            # optional
podman-compose build web-app
podman-compose up -d
```

Console: http://localhost:8888. The first start initializes the data directory (about 30 s).
Start from scratch: `podman-compose down -v` (removes both volumes).

## Environment variables (`mysql/.env.example`)

The variables of the console and of the terminal link are described in the main README; only
`TERMINAL_HOST` (`mysql-db`) and `WEBPANE_HOST` differ.

| Variable | Default | Description |
|---|---|---|
| `DB_IMAGE` | `docker.io/library/mysql:9.7` | Stock image |
| `DB_CONTAINER_NAME` / `DB_HOSTNAME` | `mysql-db` | Container name / hostname (also the default `TERMINAL_HOST`) |
| `DB_PASSWORD` | `mysql` | Password of `root` (`root@'%'` and `root@localhost`); also written to the terminal's `~/.my.cnf`. **Lab use only** |
| `DATA_VOLUME` | `mysql-lab-data` | Data directory |
| `BACKUP_VOLUME` | `mysql-lab-backup` | `/backup` |
| `MYSQL_PORT` | `3306` | Host port of MySQL |
| `TTYD_PORT` | `7684` | Host port of the ttyd terminal (container side is always 7681) |

Do not set `TTYD_PORT` inside the container environment: it overrides the port ttyd listens on and
breaks the host mapping. It is only a compose variable here.

## Server settings used by the labs

The image is not modified; the server is started with options in `podman-compose.yml`
(all visible with `SHOW VARIABLES`):

| Setting | Why |
|---|---|
| `--log-error=/var/log/mysql/error.log`, `--log-error-verbosity=3` | readable error log with notes (logs lab) |
| `--slow-query-log=ON`, `--slow-query-log-file=/var/log/mysql/slow.log`, `--long-query-time=1` | slow query log |
| `--server-id=1`, `--gtid-mode=ON`, `--enforce-gtid-consistency=ON` | binary log, replication, clone and point-in-time recovery labs |
| `--binlog-expire-logs-seconds=604800` | binary logs are kept 7 days |
| `--mysqlx=ON` | X Plugin on port 33060 (MySQL Shell) |

Binary logging is on by default in 9.x (`log_bin=ON`, `binlog_format=ROW`).

## The wrapper `db/entrypoint-ext.sh`

Mounted read-only; it

1. downloads the **ttyd** binary for the container's architecture (needs internet on the first start);
2. writes the lab environment of the `mysql` OS user in `/home/lab` at every start: `~/.bashrc`
   (prompt, `/usr/libexec/mysqlsh` on the PATH for `mysqlbinlog`), `~/.my.cnf` (`root` + `DB_PASSWORD`,
   `table` output for `mysql`) and `~/.profile`;
3. creates `/var/log/mysql` and `/backup`, owned by `mysql`;
4. starts ttyd on port 7681 as the `mysql` user, in the background;
5. `exec`s the image's original `docker-entrypoint.sh`.

The home of the `mysql` user is the data directory, which must stay clean - hence `/home/lab`.
No lab scripts are installed. Labs use only what ships with the image: `mysql`, `mysqladmin`,
`mysqldump`, `mysqlsh`, `mysqlbinlog`, `mysqld`, `mysql_tzinfo_to_sql`, ...

## Authentication in the terminal

The terminal is a shell of the `mysql` OS user. `~/.my.cnf` supplies `root` and its password, so
`mysql`, `mysqladmin`, `mysqldump` and `mysqlsh` need no options. Labs that need another account or a
clean client use `--no-defaults`.

## Lab set `mysql-server-administration`

An administration lab set created from the MySQL 9.7 Reference Manual (Server Administration,
InnoDB, Backup and Recovery, Replication, Performance Schema, sys schema, Optimizer).
**22 labs, 195 steps, 572 commands** (ids `a1`-`a22`). Every command was executed against
`mysql:9.7` in a clean run of all 22 labs on a fresh volume.

**Run labs 1-3 first** - lab 3 creates the sample database `shop` (1 000 customers, 200 000 orders),
which labs 9-22 use. Lab 11 uses the split terminal (T1/T2). Steps that fail on purpose
(access denied, weak password, `1062` on the applier, `1226`, `3024`, lock timeout, deadlock) say so in the title.

| Labs | Topic |
|---|---|
| 1-2 | First look: version, directories, client tools, `SHOW`; option files, system variables, `SET PERSIST`, `performance_schema.variables_info` |
| 3 | Sample database `shop` and data generator |
| 4 | Start-up and shutdown, a second instance (`--datadir`, `--socket`), `kill -9` and **crash recovery**, the `RESTART` statement |
| 5 | Error log (components, verbosity), slow query log, general log |
| 6-7 | Accounts, privileges, roles, `SHOW GRANTS`; password policy, `validate_password`, expiry, lock-out, dual passwords, authentication plugins |
| 8 | TLS: `have_ssl`, `REQUIRE SSL/X509`, `Ssl_*` status, certificates, `tls_version` |
| 9-10 | InnoDB on disk: tablespaces, redo log (`innodb_redo_log_capacity`), undo, doublewrite; buffer pool, flushing, change buffer, dump/load of the pool |
| 11 | Transactions, isolation levels, row and gap locks, deadlocks, `NOWAIT`/`SKIP LOCKED` (**two terminals**) |
| 12-13 | Performance Schema (instruments, consumers, events, statements digest); **sys schema** views |
| 14 | `EXPLAIN` (TREE format default), `EXPLAIN ANALYZE`, indexes, histograms, optimizer switches and hints |
| 15 | `ANALYZE`, `CHECK`, `OPTIMIZE`, **online DDL** (`ALGORITHM=INSTANT/INPLACE`), events, `mysqladmin` |
| 16-17 | `mysqldump` (consistent, selective, restore); **MySQL Shell** `util.dumpSchemas` / `util.loadDump` |
| 18-19 | Binary log, GTIDs, `mysqlbinlog`, purge; **point-in-time recovery** from dump + binary log |
| 20-21 | **CLONE** plugin (local and remote); **GTID replication** from the clone, lag, a 1062 applier error, read-only replica, delayed replica |
| 22 | Connection limits, `MAX_USER_CONNECTIONS`, `KILL`, `max_execution_time`, connection-control component, upgrade checker |

### Notes and container specifics

* **Order and leftovers.** Lab 20 leaves a second instance (port 3307, `/tmp/i2`) running for lab 21,
  which removes it. Lab 4 and lab 17 recreate their own second instance. `shop` and the accounts of lab 6
  (`reader`, `r_support`, ...) stay after the labs.
* **Terminal output.** `~/.my.cnf` sets `table` output; commands whose output is parsed by `cut` use
  `mysql -N --skip-table` (`-B` does not override it).
* **`mysql -e "...\G"` is rejected** by the client; the labs use `mysql -E`. `STATUS` is run as `mysqladmin status`.
* **No supervisor.** `RESTART` and the end of a remote `CLONE INSTANCE` fail with error 3707 / the
  recipient shuts down: the labs start the instance again by hand.
* **`local_infile` is OFF** by default; `util.loadDump` needs it ON on the target, so the second instance is started with `--local-infile=ON`.
* **`mysql_native_password`** is not loaded in 9.x; `MD5()` is not built in (the data generator uses `SHA2()`).
* **`util.checkForServerUpgrade`** refuses a server at the same or a higher version than the Shell - lab 22 shows the message and explains the intended use (an older server).
* The image has no `ps`, `less`, `timeout`, `/usr/bin/time`, `mysqlcheck`, `mysqlimport` or `mysqlslap`; labs use `SELECT ... FROM information_schema.processlist`, `date +%s%N`, SQL `CHECK TABLE` instead.
* Disk: dumps and clone copies are deleted at the end of each lab; the largest transient need is about 200 MB.

## License

The files of this stack (compose file, wrapper script, lab sets, notes) are licensed under the
[Apache License 2.0](../LICENSE). The database image itself is not part of this repository and stays
under its own license. MySQL Community Server and MySQL Shell are GPL v2 (Oracle); nothing of MySQL is distributed with this repository. If you redistribute the image or a modified server, the GPL applies to you. "MySQL" is a trademark of Oracle. See [../THIRD-PARTY-NOTICES.md](../THIRD-PARTY-NOTICES.md) for the licences of
all components and the trademark notices, and [../DISCLAIMER.md](../DISCLAIMER.md).
