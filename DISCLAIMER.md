# Disclaimer

## Purpose

The information in this repository is intended for **technical education and demonstration** only and
reflects the author's understanding and experience. Lab Console is an independent training
environment built around unmodified container images of the database products it uses. It is not an
officially supported product or feature of any of those products or their vendors, and it is not
endorsed by them.

## No warranty

Lab Console is provided **"AS IS", without warranty of any kind**, express or implied, including but
not limited to the warranties of merchantability, fitness for a particular purpose and
non-infringement. The author and contributors are not liable for any claim, damages or other
liability arising from the use of this repository, as stated in sections 7 and 8 of the
[Apache License 2.0](LICENSE).

## Results may vary

Command outputs, error texts, timings and other observations in the labs are specific to the
environment and the product versions in which they were evaluated. Other versions, platforms
(for example emulated `amd64` on Apple Silicon) and settings produce different results. Official
product documentation, licence terms and support policies take precedence over anything in this
repository.

## Data loss

The labs **change, break and delete data** on purpose (dropping databases, killing processes,
corrupting and restoring files, removing volumes). `podman-compose down -v` deletes all data of a
stack. Never point the labs at a system that holds data you need.

## Security

The web terminal gives **full shell access to the database container without a login** to everyone
who can reach port 8888 (or the direct terminal port). Sample passwords are lab values, and some stacks
run a database without access control. Use the console only on an isolated, non-production machine and
do not expose it to an untrusted network. See [SECURITY.md](SECURITY.md).

## Not for production

Nothing here is a production configuration, a sizing recommendation or a security baseline. Assess
compatibility, security, performance and suitability yourself before using any technique in production.

## Third-party software

This repository contains no third-party database software. The images and tools that the stacks pull
at run time are subject to their own licences, which apply to you. See
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) and [NOTICE](NOTICE). Product names are trademarks
of their owners and are used only to identify the products.
