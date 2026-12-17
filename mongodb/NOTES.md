# MongoDB stack - notes

Platform description and user guide: [../README.md](../README.md). This file covers only what is
specific to MongoDB.

## Contents

| Item | Value |
|---|---|
| Database container | `mongodb-db` (service `mongodb-db`) |
| Image | `docker.io/library/mongo:latest` (stock, not modified) - MongoDB Community Server 9.0.9 on Ubuntu, `mongosh` 2.x, MongoDB Database Tools 100.20 |
| Platform | `linux/amd64` (emulated on Apple Silicon, as in the other stacks) |
| Terminal user | the `mongodb` OS user, login shell, home `/home/lab` |
| Volumes | `mongodb-lab-data` (`/data/db`), `mongodb-lab-config` (`/data/configdb`), `mongodb-lab-backup` (`/backup`: dumps, exports, copies) |
| Host ports | 27017 (MongoDB), 7685 (direct ttyd) |
| Licence | none to accept (Community Edition, SSPL v1 - see *License* below) |

`latest` was 9.0.9 when the labs were written. To pin a version set `DB_IMAGE` (for example
`docker.io/library/mongo:8.0`); a few commands differ between major versions (for example the
`featureCompatibilityVersion` steps in lab 2, `compact`, and the time series statistics in lab 11).
The labs follow the [MongoDB Manual](https://www.mongodb.com/docs/manual/); the lab text is written independently and contains no copied documentation.

## Prerequisites

The common prerequisites (podman, compose tool, internet access on the first start, free ports,
browser) are listed in [README section 3.1](../README.md#31-prerequisites). In addition for MongoDB:

* **Licence:** none.
* **Resources:** about 2 CPU cores, 3 GB RAM and 6 GB free disk. The WiredTiger cache is limited to 1 GB (`--wiredTigerCacheSizeGB 1`); the journal alone takes 200 MB. The labs delete their dumps and copies.
* **Privileges:** the container is not privileged; rootless podman is sufficient.
* **Registry:** `docker.io` must be reachable. On the first start `github.com` must be reachable too (download of ttyd).
* **Ports:** 27017 (MongoDB) and 7685 (direct terminal) free on the host.

## Start

```bash
cd mongodb
cp .env.example .env            # optional
podman-compose build web-app
podman-compose up -d
```

Console: http://localhost:8888. The first start initializes the data directory and the replica set
(about 40 s on Apple Silicon). Start from scratch: `podman-compose down -v` (removes all three volumes).

## Environment variables (`mongodb/.env.example`)

The variables of the console and of the terminal link are described in the main README; only
`TERMINAL_HOST` (`mongodb-db`) and `WEBPANE_HOST` differ. No MongoDB lab uses the second web pane.

| Variable | Default | Description |
|---|---|---|
| `DB_IMAGE` | `docker.io/library/mongo:latest` | Stock image |
| `DB_CONTAINER_NAME` / `DB_HOSTNAME` | `mongodb-db` | Container name / hostname (also the default `TERMINAL_HOST`; the replica-set member is named `<hostname>:27017`) |
| `RS_NAME` | `rs0` | Name of the single-node replica set |
| `DATA_VOLUME` / `CONFIG_VOLUME` | `mongodb-lab-data` / `mongodb-lab-config` | `/data/db` / `/data/configdb` |
| `BACKUP_VOLUME` | `mongodb-lab-backup` | `/backup` |
| `MONGO_PORT` | `27017` | Host port of MongoDB |
| `TTYD_PORT` | `7685` | Host port of the ttyd terminal (container side is always 7681) |

Do not set `TTYD_PORT` inside the container environment: it overrides the port ttyd listens on and
breaks the host mapping. It is only a compose variable here.

There is **no password variable**: the stock image runs without access control unless
`MONGO_INITDB_ROOT_USERNAME` is set. The labs rely on this (lab 5 and lab 16 enable authentication on a
second instance instead). Anything published on `27017` is therefore **unauthenticated**: do not
expose the port on a network you do not trust.

## Server settings used by the labs

The image is not modified; `mongod` is started with options in `podman-compose.yml`
(all visible with `db.adminCommand({getCmdLineOpts: 1})`):

| Setting | Why |
|---|---|
| `--replSet rs0` | single-node replica set: oplog, transactions, change streams (labs 9, 12-15) |
| `--oplogSize 256` | small oplog (MB) |
| `--wiredTigerCacheSizeGB 1` | bounded cache, so the storage and cache labs show real numbers |
| `--logpath /var/log/mongodb/mongod.log --logappend` | readable JSON log file (lab 4) |
| `--bind_ip_all` | reachable through the host port mapping |

## The wrapper `db/entrypoint-ext.sh`

Mounted read-only; it

1. downloads the **ttyd** binary for the container's architecture. The image has no `curl`, `wget` or
   Python, so the download is done with `fetch()` of the Node.js runtime inside `mongosh`;
2. writes the lab environment of the `mongodb` OS user in `/home/lab` at every start: `~/.bashrc`
   (prompt, `clear`), `~/.profile`, and `/etc/mongosh.conf` (telemetry off);
3. creates `/var/log/mongodb` and `/backup`, owned by `mongodb`;
4. starts ttyd on port 7681 as the `mongodb` user, in the background;
5. in the background waits for `mongod` and runs `rs.initiate()` once (the member host name is the
   container's hostname, which the labs that add members rely on);
6. `exec`s the image's original `docker-entrypoint.sh`, so `mongod` is process 1.

The home of the `mongodb` user is `/data/db`, which must stay clean - hence `/home/lab`.
No lab scripts are installed. Labs use only what ships with the image: `mongosh`, `mongod`,
`mongodump`, `mongorestore`, `mongoexport`, `mongoimport`, `mongostat`, `mongotop`, `mongofiles`,
`bsondump`, plus `openssl`, `jq`, `ps`, `perl`, `numactl`.

## Authentication in the terminal

The terminal is a shell of the `mongodb` OS user. The main server has access control **off**, so
`mongosh` connects to `localhost:27017` without options.

## Lab set `mongodb-server-administration`

An administration lab set created from the MongoDB Manual (administration,
indexes, storage, replication, security, backup and recovery, aggregation, change streams, tools).
**19 labs, 152 steps, 553 commands** (ids `a1`-`a19`). Every command was executed against
`mongo:9.0.9` in order on fresh volumes; the only commands that returned an error are the steps that fail on purpose. Lab 9 (two sessions) was tested separately with two concurrent client sessions, not through the split terminal in a browser. Every command is a single-purpose `{cmd, comment}` entry; the comment explains what the command does, why, each option, and the expected output.

**Run labs 1-3 first** - lab 3 creates the sample database `shop` (1 000 customers, 20 000 orders
with embedded items), which labs 4-19 use. Lab 9 uses the split terminal (T1/T2). Steps that fail on
purpose (not authorized, startup-only parameter, `E11000`, `WriteConflict`, write concern timeout,
refused connections, ...) say so in the title or the explanation.

| Labs | Topic |
|---|---|
| 1-2 | First look: version, process, directories, data files, built-in databases, `mongosh`; start-up options, `getParameter` / `setParameter`, feature compatibility version, default read/write concern |
| 3 | Sample database `shop` and data generator, basic CRUD |
| 4 | Structured JSON log with `jq`, `getLog`, per-component verbosity, slow-operation log, `logRotate` |
| 5 | `--auth` on a second instance, localhost exception, users, built-in and **custom roles**, SCRAM credentials |
| 6 | Indexes and `explain("executionStats")`: ESR rule, covered queries, unique/partial, `$indexStats`, hidden indexes, plan cache |
| 7 | **WiredTiger**: files, compression (`none`/`snappy`/`zlib`/`zstd`), cache, journal, checkpoints, `validate` |
| 8 | `serverStatus`, the **profiler**, `currentOp` / `killOp`, `mongostat`, `mongotop`, FTDC |
| 9 | **Transactions**, snapshot isolation, write conflicts, lock waits (**two terminals**) |
| 10 | Aggregation: `$group`, `$unwind`, `$lookup`, `$bucket`, `$facet`, window functions, `$merge`, pipeline explain |
| 11 | Schema validation (`$jsonSchema`), TTL, capped and **time series** collections |
| 12 | The **oplog** and **change streams** (filters, resume tokens, pre/post images) |
| 13 | `mongodump` / `mongorestore`: directory and archive, queries, namespace remapping, `--drop`, piping |
| 14 | **Point-in-time recovery** from a dump and the oplog (`--oplogReplay --oplogLimit`) into a second instance |
| 15 | **Replica set**: adding members, replication, write concern, failure of a member, `stepDown`, priority takeover |
| 16 | **TLS** with a lab CA, `requireTLS`, wrong CA, client certificates and **x.509** authentication |
| 17 | `mongoexport` / `mongoimport` (JSON, CSV, typed columns, merge) and **GridFS** (`mongofiles`) |
| 18 | `j:true` durability, `kill -9` and **crash recovery**, consistent file copy with `fsyncLock` |
| 19 | `compact`, `collMod`, index build progress, cursors and sessions, `--maxConns`, `killOp`, `maxTimeMS`, clean restart |

### Notes and container specifics

* **Order and leftovers.** Labs 5, 14, 15, 16, 18 and 19 start extra `mongod` processes on ports 27018 /
  27019 with data in `/tmp` and remove them at the end. If a lab is abandoned half-way, the process
  keeps running: `ps -eo pid,args | grep mongod`, `kill <pid>`, `rm -rf /tmp/a*`. Lab 15 changes the
  replica-set configuration; its last step restores the single member. `shop` stays after the labs
  (`customers`, `orders`), and the default write concern is changed to `majority` in lab 2.
* **Terminal output.** `mongosh` prints Extended types: `Long('600000')`, `ISODate(...)`; the labs use
  `printjson()` and `print()` so that the output stays short.
* **No quotes inside `--eval` strings.** Every lab command is a shell line with the JavaScript in single
  quotes, so the JavaScript uses double quotes only. Copy commands exactly.
* **Integers.** In `mongosh` a plain number is a double; fields that a validator requires as `int` are
  written with `NumberInt()` (lab 11).
* **Emulation.** On Apple Silicon `mongod` runs under `qemu-x86_64`; the process list shows
  `/usr/bin/qemu-x86_64-static` in front of it. The `mem.resident` field of `serverStatus` is `0` there,
  so the labs read `/proc/1/status` and `extra_info` instead.
* **`$where` is JavaScript** run by the server (`wasm epoch interrupt` in the error text after `killOp`);
  it is only used to make a query slow on purpose.
* **Time series buckets** (`system.buckets.*`) cannot be read directly since 8.0; lab 11 uses
  `stats().timeseries`.
* **`mongodump --oplog` and `--oplogReplay`** work only on a whole instance (no `--db`, no `--nsInclude`);
  lab 14 dumps everything and saves the oplog separately.
* **`compact` on a primary** needs `force: true`; space is only returned after the deleted pages were
  checkpointed, so lab 19 waits a few seconds.
* The image has no `curl`, `wget`, `python3`, `less`, `vi` or `nano`; use `jq`, `perl`, `awk`, `sed`.
* Disk: the journal files are 100 MB each; dumps, exports and copies are deleted at the end of each lab.

## License

The files of this stack (compose file, wrapper script, lab sets, notes) are licensed under the
[Apache License 2.0](../LICENSE). The database image itself is not part of this repository and stays
under its own license. MongoDB Community Server is licensed under the SSPL v1 (not an OSI-approved licence): running it locally for training is fine, but offering it to third parties as a service triggers section 13 of the SSPL. `mongosh` and the Database Tools are Apache-2.0; `mongosh` ships a proprietary encryption library that the labs do not use. "MongoDB" is a trademark of MongoDB, Inc. See [../THIRD-PARTY-NOTICES.md](../THIRD-PARTY-NOTICES.md) for the licences of
all components and the trademark notices, and [../DISCLAIMER.md](../DISCLAIMER.md).
