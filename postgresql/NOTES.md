# PostgreSQL stack - notes

Platform description and user guide: [../README.md](../README.md). This file covers only what is
specific to PostgreSQL.

## Contents

| Item | Value |
|---|---|
| Database container | `postgres-db` (service `postgres-db`) |
| Image | `docker.io/library/postgres:19` (stock, not modified) |
| Platform | multi-arch - runs natively on Intel/AMD and on Apple Silicon |
| Terminal user | the `postgres` OS user, login shell |
| Volumes | `pg-lab-data` (cluster, `/var/lib/postgresql`), `pg-lab-backup` (`/backup`: WAL archive and backups), `pg-lab-tblspc` (`/tblspc`: tablespace lab) |
| Host ports | 5432 (PostgreSQL), 7682 (direct ttyd) |
| Licence | none to accept (PostgreSQL License) |

## Prerequisites

The common prerequisites (podman, compose tool, internet access on the first start, free ports, browser) are listed in [README section 3.1](../README.md#31-prerequisites). In addition for PostgreSQL:

* **Licence:** none.
* **Architecture:** the image is multi-arch; it runs natively on Intel/AMD and ARM (Apple Silicon, Windows on ARM).
* **Resources:** about 2 CPU cores, 2 GB RAM and 5 GB free disk (the labs also write WAL archive and backups to `pg-lab-backup`).
* **Privileges:** the container is not privileged; rootless podman is sufficient.
* **Registry:** `docker.io` must be reachable.
* **Ports:** 5432 (PostgreSQL) and 7682 (direct terminal) free on the host.

## Start

```bash
cd postgresql
cp .env.example .env            # optional
podman-compose build web-app
podman-compose up -d
```

Console: http://localhost:8888. Start from scratch: `podman-compose down -v` (removes all three volumes).

## Environment variables (`postgresql/.env.example`)

The variables of the console and of the terminal link are described in the main README; only
`TERMINAL_HOST` (`postgres-db`) and `WEBPANE_HOST` differ.

| Variable | Default | Description |
|---|---|---|
| `DB_IMAGE` | `docker.io/library/postgres:19` | Stock image |
| `DB_CONTAINER_NAME` / `DB_HOSTNAME` | `postgres-db` | Container name / hostname (also the default `TERMINAL_HOST`) |
| `DB_PASSWORD` | `postgres` | Password of the `postgres` superuser for TCP logins from other hosts. **Lab use only** |
| `DB_NAME` | `postgres` | Database created on first start |
| `DATA_VOLUME` | `pg-lab-data` | Cluster |
| `BACKUP_VOLUME` | `pg-lab-backup` | WAL archive and backups (`/backup`) |
| `TBLSPC_VOLUME` | `pg-lab-tblspc` | Directory of the tablespace lab (`/tblspc`) |
| `PG_PORT` | `5432` | Host port of PostgreSQL |
| `TTYD_PORT` | `7682` | Host port of the ttyd terminal (container side is always 7681) |

## Server settings used by the labs

The image is not modified; the server is started with `-c` options in `podman-compose.yml`
(all visible with `SHOW` or `pg_settings`):

| Setting | Why |
|---|---|
| `shared_preload_libraries=pg_stat_statements` | query statistics (monitoring lab) |
| `logging_collector=on`, `log_directory=log`, `log_filename=postgresql.log` | readable log file in `$PGDATA/log` |
| `log_min_duration_statement=1000` | slow statements (>= 1 s) are logged |
| `log_line_prefix=%m [%p] %u@%d ` | timestamp, process id, user, database |
| `log_checkpoints=on`, `log_lock_waits=on`, `track_io_timing=on` | checkpoint and lock-wait logging, I/O timing |
| `archive_mode=on`, `wal_level=replica`, `archive_command=test ! -f /backup/wal/%f && cp %p /backup/wal/%f` | **WAL archiving to `/backup/wal`** - required by the backup and point-in-time-recovery labs |

`shm_size` of the container is 256 MB.

## The wrapper `db/entrypoint-ext.sh`

Mounted read-only; it

1. installs `curl` (only to download ttyd) and downloads the **ttyd** binary for the container's
   architecture (arm64 or amd64; needs internet on the first start);
2. writes the lab environment of the `postgres` OS user, at every start: `~/.bashrc` (puts the server
   tools `pg_ctl`, `pg_waldump`, `pg_controldata`, ... on the PATH, prompt, pager),
   `~/.psqlrc` (`\pset null '(null)'`, `\x auto`, ...) and `~/.profile` (so a login shell reads `.bashrc`);
3. creates `/backup/wal` and `/tblspc`, owned by `postgres`;
4. starts ttyd on port 7681 as the `postgres` user, in the background;
5. `exec`s the image's `docker-entrypoint.sh`.

No lab scripts are installed. Labs use only what ships with PostgreSQL: `psql`, `pg_dump`,
`pg_restore`, `pg_basebackup`, `pgbench`, `pg_waldump`, the contrib extensions, ...

## Authentication in the terminal

The terminal is a shell of the `postgres` OS user: `psql` needs **no password** (the Unix socket is
`trust`; `-h 127.0.0.1` is `trust` as well). Connections from other addresses need `DB_PASSWORD`.

## Lab set `postgresql-server-administration`

An administration lab set created from the PostgreSQL 19.0 documentation. **34 labs, 248 steps, 740 commands.**
Every command was executed against `postgres:19`.

* **Labs 1-24** - server administration: cluster, start/stop, configuration, authentication, roles, databases, maintenance, backup and recovery, replication, monitoring, JIT, regression tests (ids `a1`-`a24`).
* **Labs 25-34** - SQL and data topics on the sample database `shop` (ids `a25`-`a34`).

**Run labs 25 and 26 first** - labs 27-34 use the `shop` database. Labs 1-24 use their own database `lab19` (created in lab 1).
Lab 29 uses the split terminal (T1/T2); steps that fail on purpose (`deadlock detected`, lock timeout, `permission denied`) say so.

### Labs 1-24

| Labs | Topic |
|---|---|
| 1-2 | Cluster, `initdb`, `pg_controldata`; start/stop, shutdown modes, signals |
| 3-5 | Shared memory and huge pages; `pg_upgrade --link`; SSL, SCRAM, `verify-full` |
| 6-8 | Parameter sources (`pg_file_settings`, `GRANT SET ON PARAMETER`); connections, memory, parallelism, **async I/O (`io_method`)**; WAL, checkpoints, archiving |
| 9 | `fsync`, **data checksums** (damage and detect), async commit, `pg_waldump`, `pg_walinspect` |
| 10-11 | `pg_hba.conf`/`pg_ident.conf`, peer, **password expiry warning**, **MD5 deprecation**, `log_connections`; roles, `INHERIT`/`SET` options, predefined roles |
| 12-13 | Templates, tablespaces (`/tblspc`); **builtin/ICU/libc collations**, encodings, collation versions |
| 14 | VACUUM, **`pg_stat_autovacuum_scores`**, **`REPACK`** (also `CONCURRENTLY`), `REINDEX CONCURRENTLY`, log rotation |
| 15 | Logging: `log_line_prefix`, `jsonlog`, slow statements and sampling, `log_lock_waits`, **`log_lock_failures`**, JSON log queried with SQL |
| 16 | `pg_dump` (plain, `-Fc`, `-Fd -j`), `pg_restore`, filters, snapshot consistency, `pg_dumpall`, **`--statistics`** |
| 17 | `pg_basebackup`, `pg_verifybackup`, tar/compression, slots, **incremental backup**, WAL summaries, `pg_combinebackup` |
| 18 | Low-level backup API, point-in-time recovery (restore point, time, xid, immediate), timelines |
| 19 | Streaming replication, hot standby, conflicts and feedback, synchronous commit, promotion, `pg_rewind` |
| 20-21 | `pg_stat_activity`, wait events, `pg_locks`, **`pg_stat_lock`**, progress views, `pg_stat_statements`; cumulative statistics, `pg_stat_io`, **`pg_stat_autovacuum_scores`**, disk usage |
| 22 | Logical replication: row filters, column lists, replica identity, **sequence replication**, conflicts, `SKIP`, `disable_on_error`, `effective_wal_level` |
| 23 | JIT: `jit` (off by default in the image), cost thresholds, `JIT:` block of `EXPLAIN`, inlining/optimization, deforming, parallel query, `pg_stat_statements` JIT counters |
| 24 | `pg_regress` with a temporary instance and against the running server, schedules, `pg_isolation_regress` with a `.spec` file |

### Labs 25-34

| Lab | Topic |
|---|---|
| 25-26 | Create the database `shop` (schema `sales`), tables and constraints; generate 1 000 customers and 200 000 orders |
| 27 | `psql`: meta-commands, output formats, `\timing`, variables, scripts |
| 28 | Indexes and `EXPLAIN` / `EXPLAIN ANALYZE`, partial and expression indexes, `pg_stats` |
| 29 | Transactions, isolation, row locks, deadlocks, `NOWAIT`/`SKIP LOCKED` (**two terminals**) |
| 30 | Files, pages, TOAST |
| 31 | Table and column privileges, row-level security |
| 32 | `CLUSTER`, fillfactor and HOT updates, `amcheck` / `pg_amcheck` |
| 33 | `COPY`, `\copy`, `file_fdw`, JSON out, upsert |
| 34 | JSONB, GIN, `pg_trgm`, full-text search, extensions |

Notes: `pg_jit_available()` is `f` until `jit = on`; `EXPLAIN (COSTS OFF)` hides the `JIT:` block. The `make check` suites
need the source tree - lab 24 builds a suite of its own with the installed `pg_regress`.
Gotcha in the container: the server is PID 1, so a process killed by SIGPIPE (e.g. `tar -tzf | head`) is
treated as a crashed child and restarts the server - write such listings to a file first.
Lab 17 and 18 use a fresh backup volume (`BACKUP_VOLUME=pg19-lab-backup`): a leftover archive from an older
cluster makes `archive_command` fail ("test ! -f" on an existing file).

## License

The files of this stack (compose file, wrapper script, lab sets, notes) are licensed under the
[Apache License 2.0](../LICENSE). The database image itself is not part of this repository and stays
under its own license. PostgreSQL is released under the permissive PostgreSQL License; the Debian base of the image carries its own package licences. See [../THIRD-PARTY-NOTICES.md](../THIRD-PARTY-NOTICES.md) for the licences of
all components and the trademark notices, and [../DISCLAIMER.md](../DISCLAIMER.md).
