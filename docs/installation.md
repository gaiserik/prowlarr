# Installation

**English** · [Français](installation.fr.md)

## Choose the image

| Image | Use |
|---|---|
| `ghcr.io/gaiserik/prowlarr:latest` | Always the newest release; simplest |
| `ghcr.io/gaiserik/prowlarr:3.2.1.5871` | A given Prowlarr version; you choose when to update |
| `ghcr.io/gaiserik/prowlarr:3.2.1.5871-rN` | One exact build, which never changes |

All support amd64 and arm64, and no login is required. The first two tags move when the image is rebuilt with newer base images. A tag ending in `-rN`, where `N` is the build number, does not. The [releases](https://github.com/gaiserik/prowlarr/releases) and the CI summary give the latest one, with its digest.

Use the [`compose.yaml`](../compose.yaml) of this repository:

```sh
curl -fsSLO https://raw.githubusercontent.com/gaiserik/prowlarr/main/compose.yaml
docker compose up -d
```

## Network access

Port 9696 is open on all the addresses of the host. Set up the login on first start, and do not expose Prowlarr directly to the Internet: Docker can open a port even when a firewall such as ufw blocks it.

To keep it on the local machine, write `"127.0.0.1:9696:9696"` in `ports`.

With a reverse proxy running in a container, remove the `ports` section and attach both services to the same Docker network: the proxy then reaches `http://prowlarr:9696`. To serve Prowlarr from a subfolder, set `PROWLARR__SERVER__URLBASE=/prowlarr`.

## Move an existing installation

This image never runs as root, so it does not use `PUID`/`PGID`. It runs as UID 65532 by default, and `user:` sets another identity.

1. Stop the old container. Two instances must never share the same SQLite database.
2. Back up the configuration folder.
3. Find its owner: `stat -c '%u:%g' /srv/prowlarr`.
4. Edit `compose.yaml`:

   ```yaml
   user: "1000:1000"        # value from step 3
   volumes:
     - /srv/prowlarr:/config
   ```

5. Run `docker compose up -d --wait`, then check your indexers in the web UI.

Do not reuse a database from a Prowlarr version newer than the image: Prowlarr cannot downgrade it.

---

[Home](../README.md) · [Configuration](configuration.md) →
