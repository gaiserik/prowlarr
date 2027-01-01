<div align="center">

# Prowlarr · hardened

A small, locked-down Docker image for [Prowlarr](https://github.com/Prowlarr/Prowlarr), built from source.

[![build](https://github.com/gaiserik/prowlarr/actions/workflows/build.yml/badge.svg)](https://github.com/gaiserik/prowlarr/actions/workflows/build.yml)
![Prowlarr 3.2.1.5871](https://img.shields.io/badge/Prowlarr-3.2.1.5871-orange)
![amd64 | arm64](https://img.shields.io/badge/arch-amd64%20%7C%20arm64-blue)
[![GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-green)](LICENSE)

**English** · [Français](README.fr.md)

[Why this image](#why-this-image) · [Quick start](#quick-start) · [Configuration](#configuration) · [Security](#security) · [How it is built](#how-it-is-built) · [Documentation](#documentation)

</div>

---

Prowlarr manages your indexers and syncs them with Sonarr, Radarr and similar apps. This project packages it in an image that contains **only what Prowlarr needs to run**, and nothing an attacker could use.

## Why this image

| | |
|---|---|
| 📦 **Minimal** | `FROM scratch`: no shell, no package manager |
| 🔒 **Locked down** | Never runs as root (UID 65532), read-only root filesystem, no capabilities |
| 🔍 **Traceable** | Sources pinned by commit, base images by digest, [SBOM and provenance](https://github.com/gaiserik/prowlarr/attestations) published |
| 🧪 **Tested** | Started for real under these settings and scanned before every release |
| 🩹 **Quick to patch** | Built from source, so a vulnerable dependency can be fixed without waiting for Prowlarr |

## Quick start

Save this as `compose.yaml`, then run `docker compose up -d`:

```yaml
services:
  prowlarr:
    image: ghcr.io/gaiserik/prowlarr:latest
    container_name: prowlarr
    restart: unless-stopped
    ports:
      - "9696:9696"
    environment:
      TZ: Europe/Paris
    volumes:
      - config:/config
    read_only: true
    tmpfs:
      - /tmp:size=64m,mode=1777,noexec,nosuid,nodev
    cap_drop:
      - ALL
    security_opt:
      - no-new-privileges:true
    mem_limit: 512m
    pids_limit: 200
    logging:
      driver: json-file
      options:
        max-size: 10m
        max-file: "3"

volumes:
  config:
    name: prowlarr_config
```

Open **http://your-server:9696** and choose a login: that's it.

<details>
<summary><b>Prefer <code>docker run</code>?</b></summary>
<br>

```sh
docker run -d --name prowlarr --restart unless-stopped \
  -p 9696:9696 -v prowlarr_config:/config \
  --read-only --tmpfs /tmp --cap-drop ALL --security-opt no-new-privileges:true \
  --memory 512m --pids-limit 200 --log-opt max-size=10m --log-opt max-file=3 \
  ghcr.io/gaiserik/prowlarr:latest
```

</details>

> [!WARNING]
> Port 9696 is open to your whole network. Set up the login right away, and do not expose it directly to the Internet. To keep it on the local machine, write `"127.0.0.1:9696:9696"`.

## Configuration

| To change | Edit in `compose.yaml` |
|---|---|
| Port | Left-hand number in `"9696:9696"` |
| Time zone | `TZ` |
| Data folder | `/srv/prowlarr:/config` instead of `config:/config`, and `user: "1000:1000"` with the owner of that folder |
| Version | `:3.2.1.5871` instead of `:latest`, to choose when you update |

Prowlarr's own settings and PostgreSQL are covered in [Configuration](docs/configuration.md).

## Security

Every build goes through these checks, and nothing is published if one of them fails:

| Check | Tool | When |
|---|---|---|
| Known vulnerabilities and secrets in the image | [Trivy](https://trivy.dev) | Every build, and every Monday |
| Workflow and health probe code | CodeQL | Every change, and every Monday |
| No shell, no setuid file, non-root user | `scripts/test.sh` | Every build |
| Start, API, restart and stop under locked-down settings, on amd64 and arm64 | `scripts/test.sh` | Every build |
| Update from the published image, with its data | `scripts/test.sh` | Every build |
| Dockerfile and script quality | hadolint, ShellCheck, `go vet` | Every build |

Any **high or critical** vulnerability that has a fix blocks the release. The scan report is at the bottom of each [build](https://github.com/gaiserik/prowlarr/actions/workflows/build.yml?query=branch%3Amain). Every image is signed. Details and limits are in [Security](SECURITY.md).

## How it is built

```mermaid
flowchart LR
  S["Prowlarr sources<br>pinned commit"] --> F["Web UI<br>Node"]
  S --> B["Server<br>.NET"]
  P["patches/"] --> B
  A["Alpine libraries<br>pinned digest"] --> I
  F --> I["FROM scratch<br>image"]
  B --> I
  I --> T["Tests"] --> V["Trivy scan"] --> R["ghcr.io"]
```

New stable Prowlarr versions and base images are tested, merged and published automatically. A new major version is left to you, because it changes the database with no way back. If a check fails, nothing is published. The full picture is in [Architecture](docs/architecture.md).

## Documentation

| Page | What you will find |
|---|---|
| 🚀 [Installation](docs/installation.md) | Published image, network access, moving an existing installation |
| ⚙️ [Configuration](docs/configuration.md) | Environment variables, PostgreSQL, resources |
| 🛠️ [Operations](docs/operations.md) | Updates, rollback, backup, troubleshooting |
| 🏗️ [Architecture](docs/architecture.md) | Build stages, file layout, technical choices |
| 🛡️ [Security](SECURITY.md) | Measures, limits, CVE handling |
| 🤝 [Contributing](CONTRIBUTING.md) | Development, patches, CI |
| 📝 [Changelog](CHANGELOG.md) | Image history |

## FAQ

<details>
<summary><b>Can I keep my current Prowlarr configuration?</b></summary>
<br>

Yes. Stop the old container, back up its folder, then point `compose.yaml` to it and set `user:` to the owner of the folder. See [Move an existing installation](docs/installation.md#move-an-existing-installation).

</details>

<details>
<summary><b>Where are PUID and PGID?</b></summary>
<br>

They are not needed. **This image never runs as root**: by default it uses the unprivileged UID 65532.

Other images start as root to read `PUID`/`PGID`, then drop their privileges. Here, to use your own user, add `user: "1000:1000"` to `compose.yaml`.

</details>

<details>
<summary><b>Why does <code>docker exec … sh</code> fail?</b></summary>
<br>

The image has no shell, on purpose. [Troubleshoot](docs/operations.md#troubleshoot) shows how to attach a temporary debugging container.

</details>

<details>
<summary><b>How do I update?</b></summary>
<br>

Run `docker compose pull && docker compose up -d`. See [Update](docs/operations.md#update).

</details>

---

<div align="center">
<sub>Not affiliated with the Prowlarr team · <a href="LICENSE">GPL-3.0</a></sub>
</div>
