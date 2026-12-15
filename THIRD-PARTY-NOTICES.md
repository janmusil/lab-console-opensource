# Third-party notices

Lab Console itself (the console in `web-app/`, the compose files, wrapper scripts, lab sets and
documentation) is licensed under the [Apache License 2.0](LICENSE) - see [NOTICE](NOTICE).

**This repository contains no third-party database software, no container image and no binaries.**
The stacks tell your container engine to pull stock images and tell the wrapper script to download one
tool at run time. Those components stay under their own licences, which apply to **you** as the person
who pulls and runs them. This file is a summary for orientation; it is not legal advice and it does not
replace the licence texts shipped inside the images (for example `/usr/share/doc/*/copyright`).

## Components obtained at run time

| Component | Where it comes from | Used by | Licence (SPDX) |
|---|---|---|---|
| nginx | image `docker.io/library/nginx` (alpine), the base of the `lab-console` image | all stacks | `BSD-2-Clause` |
| ttyd | binary downloaded from <https://github.com/tsl0922/ttyd> by each wrapper script | all stacks | `MIT` |
| PostgreSQL 19 | image `docker.io/library/postgres:19` (Debian 13 base) | `postgresql/` | `PostgreSQL` |
| MySQL Community Server 9.7, MySQL Shell | image `docker.io/library/mysql:9.7` (Oracle Linux 9 base) | `mysql/` | `GPL-2.0-only` (with the Universal FOSS Exception for the client libraries) |
| MongoDB Community Server 9.0 | image `docker.io/library/mongo:latest` (Ubuntu base) | `mongodb/` | `SSPL-1.0` |
| MongoDB Shell (`mongosh`) | part of the `mongo` image | `mongodb/` | `Apache-2.0`; the bundled library `mongosh_crypt_v1` is proprietary (MongoDB, Inc.) |
| MongoDB Database Tools (`mongodump`, `mongorestore`, ...) | part of the `mongo` image | `mongodb/` | `Apache-2.0` |
| Operating system packages in the images | Debian, Oracle Linux, Ubuntu, Alpine Linux | all stacks | various; see the images |

Versions are those present when the labs were written. Other tags (`DB_IMAGE`) may carry other licences.

### PostgreSQL

The PostgreSQL License is a permissive licence similar to BSD/MIT. Copyright (c) 1996-2026, the
PostgreSQL Global Development Group; portions copyright (c) 1994 The Regents of the University of
California. Obligation when redistributing: keep the copyright notice and the licence text.
<https://www.postgresql.org/about/licence/>

### MySQL

MySQL Community Server and MySQL Shell are licensed under the **GNU General Public License,
version 2**. Copyright (c) 2000, 2026 Oracle and/or its affiliates.

* Running the image for training, and writing lab commands against it, imposes no obligation on this
  repository: **nothing is linked with or distributed together with MySQL**.
* If you **redistribute** the image, or a modified MySQL, you must comply with the GPL (source offer,
  licence text, same licence for derivative works). Oracle also sells MySQL under commercial terms.
* "MySQL" is a trademark of Oracle (see below). The image is the Docker Official Image and is used
  unmodified.

<https://www.mysql.com/about/legal/licensing/oem/> - <https://github.com/mysql/mysql-server/blob/trunk/LICENSE>

### MongoDB

MongoDB Community Server is licensed under the **Server Side Public License, version 1 (SSPL)**,
Copyright (c) MongoDB, Inc. The SSPL is **not an OSI-approved open-source licence**.

* Running the image locally for training is allowed; **nothing from MongoDB is included in this
  repository**, and the lab text is written independently (no MongoDB documentation is copied).
* **Section 13 of the SSPL** applies if you offer the functionality of MongoDB **to third parties as a
  service**: you would have to release the source of the service stack under the SSPL. This project does
  not do that. Do not publish the console with a MongoDB terminal as a hosted service without checking the
  SSPL or obtaining a commercial licence from MongoDB, Inc.
* The Database Tools (`mongodump`, `mongorestore`, `mongoexport`, `mongoimport`, `mongostat`,
  `mongotop`, `mongofiles`, `bsondump`) and `mongosh` are Apache-2.0. `mongosh` is delivered together
  with a proprietary encryption library (`mongosh_crypt_v1.so`) that is used only for client-side field
  level encryption; the labs do not use it and this project does not redistribute it.

<https://www.mongodb.com/legal/licensing/server-side-public-license> -
<https://github.com/mongodb/mongo/blob/master/LICENSE-Community.txt>

### nginx and ttyd

nginx: BSD-2-Clause, Copyright (c) Igor Sysoev, Copyright (c) Nginx, Inc. <https://nginx.org/LICENSE>.
ttyd: MIT, Copyright (c) 2016 Shuanglei Tao. <https://github.com/tsl0922/ttyd/blob/main/LICENSE>.
ttyd is downloaded into the **running database container's** file system at start and is not part of any
image built here; the `lab-console` image contains only nginx and the static files of `web-app/`.

## What is not redistributed

* No image is built from a database image and pushed anywhere; `build-multiarch.sh` and
  `build-multiarch.ps1` build only the `lab-console` image (nginx + the files of `web-app/`).
* No database documentation, manual text, diagrams or sample data of any vendor is copied into the
  repository. The reference documentation consulted while writing the labs is kept in the git-ignored
  `SOURCE/` folder and is **not published**. Names of commands, options, functions and system views
  appear in the labs only as needed to teach their use.
* The sample data of the labs (`shop`, `customers`, `orders`, ...) is generated by the lab commands and
  is fictional.

## Trademarks

All product and company names are trademarks or registered trademarks of their respective owners. Their
use here is for identification only and does not imply affiliation, sponsorship or endorsement.

| Name | Owner |
|---|---|
| PostgreSQL, Postgres | PostgreSQL Community Association of Canada |
| MySQL | Oracle Corporation and/or its affiliates |
| MongoDB, mongosh | MongoDB, Inc. |
| nginx | F5, Inc. |
| Ubuntu | Canonical Ltd. |
| Debian | Software in the Public Interest, Inc. |
| Oracle Linux | Oracle Corporation and/or its affiliates |
| Alpine Linux | Alpine Linux Development Team |
| Docker, Docker Hub | Docker, Inc. |
| Podman | Red Hat, Inc. |
| GitHub | GitHub, Inc. |

Lab Console is an independent project. It is not affiliated with, sponsored by, or endorsed by any of
the above.
