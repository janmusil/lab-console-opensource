# Security policy

## Security model of this project

Lab Console is a **training environment**, not a hardened service. By design:

* the web terminal (`/terminal/` on port 8888, and the direct ttyd port of each stack) gives a
  **shell inside the database container without authentication**;
* sample passwords in `.env.example` files are lab values and must not be reused;
* some stacks run the database without access control (the labs enable it on a second instance);
* the console serves plain HTTP; there is no TLS between browser and console;
* the wrapper script downloads the `ttyd` binary from GitHub when the database container is created.

Run it on a local, isolated machine. Do **not** publish ports 8888, 8889, the database ports or the
direct terminal ports to an untrusted network or the internet. Bind them to `127.0.0.1` in the compose
file if the host is shared.

## What is in scope

Please report problems in the files of this repository: the console (`web-app/`), the nginx
configuration template, the compose files, the wrapper scripts and the build scripts - for example a
way to reach the terminal that bypasses the documented behaviour, path traversal in the `/labs/`
listing, or injection through lab data.

Out of scope: the missing login of the terminal (documented design), and vulnerabilities in the
third-party database images, nginx or ttyd - report those to their maintainers.

## Reporting

Use **GitHub private vulnerability reporting** ("Security" tab -> "Report a vulnerability") of
<https://github.com/janmusil/lab-console-opensource>. If it is not available, open an issue that does **not**
contain exploit details and ask for a private channel. The project is maintained on a best-effort
basis; there is no service-level agreement.

## Supported versions

Only the current `main` branch is maintained.
