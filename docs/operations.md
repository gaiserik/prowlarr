# Operations

**English** · [Français](operations.fr.md)

## Update

Prowlarr's built-in updater is disabled: replace the image, never the application inside the container.

1. [Back up](#back-up).
2. Read the [Prowlarr release notes](https://github.com/Prowlarr/Prowlarr/releases).
3. If `compose.yaml` names a version, change it.
4. `docker compose pull && docker compose up -d --wait`.

`--wait` only returns once the health check passes.

## Roll back

An update can change the database. To roll back, return to the old version **and** restore the backup made before the update.

## Back up

Prowlarr makes its own backups, listed in *System → Backup*. For a full copy of the volume:

```sh
docker compose stop
docker run --rm -v prowlarr_config:/config:ro -v "$PWD:/backup" alpine \
  tar -czf /backup/prowlarr-config.tar.gz -C /config .
docker compose start
```

The archive contains the API key and indexer credentials: keep it somewhere safe, outside the Git repository.

## Restore

These commands erase the current configuration.

```sh
docker compose stop
docker run --rm -v prowlarr_config:/config -v "$PWD:/backup:ro" alpine \
  sh -c 'tar -tzf /backup/prowlarr-config.tar.gz >/dev/null && find /config -mindepth 1 -delete && tar -xzf /backup/prowlarr-config.tar.gz -C /config'
docker compose up -d --wait
```

## Troubleshoot

The image has no shell, so `docker exec prowlarr sh` fails. Useful commands:

```sh
docker compose logs -f
docker inspect -f '{{json .State.Health}}' prowlarr
docker exec prowlarr /healthcheck 127.0.0.1:9696 /ping && echo OK
```

For a shell with the container's network and files, which appear under `/proc/1/root`:

```sh
docker run --rm -it --pid container:prowlarr --network container:prowlarr \
  --cap-add SYS_PTRACE alpine
```

| Symptom | Likely cause | Fix |
|---|---|---|
| `Access to the path '/config/...' is denied` | `/config` does not belong to the container user | Set `user:` to the owner of the folder |
| Stays `unhealthy` although the web UI responds | Internal port changed | Go back to port 9696 |
| Exit code 137 | Not enough memory, or forced stop | `docker inspect -f '{{.State.OOMKilled}}' prowlarr`, then raise `mem_limit` |
| Page unreachable from another machine | Port limited to `127.0.0.1`, or firewall | Check `ports` and the firewall |

Before reporting a bug to Prowlarr, reproduce it with an official release.

---

← [Configuration](configuration.md) · [Home](../README.md) · [Architecture](architecture.md) →
