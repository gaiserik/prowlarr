# Configuration

**English** · [Français](configuration.fr.md)

Prowlarr stores its settings in `/config`. Change them in the web UI, or with environment variables named `PROWLARR__SECTION__KEY`. A variable overrides the value in `config.xml`.

## Useful variables

| Variable | Default | Purpose |
|---|---|---|
| `PROWLARR__SERVER__URLBASE` | empty | Subfolder behind a reverse proxy |
| `PROWLARR__AUTH__APIKEY` | generated | API key |
| `PROWLARR__AUTH__METHOD` | chosen in the web UI | `Forms`, `Basic` or `External` |
| `PROWLARR__AUTH__REQUIRED` | chosen in the web UI | `Enabled` or `DisabledForLocalAddresses` |
| `PROWLARR__LOG__LEVEL` | `debug` | Log file level |
| `PROWLARR__LOG__ANALYTICSENABLED` | `false` in this image | Error reports sent to Prowlarr |
| `PROWLARR__APP__INSTANCENAME` | `Prowlarr` | Displayed name |

The full list is in Prowlarr's [`Options`](https://github.com/Prowlarr/Prowlarr/tree/v3.2.1.5871/src/NzbDrone.Common/Options) classes.

`PROWLARR__LOG__ANALYTICSENABLED` is `false` because this is not Prowlarr's own binary: its errors would skew their statistics.

Do not change `PROWLARR__SERVER__PORT`: the health check queries port 9696. Change the left-hand port in `ports` instead.

Do not write secrets in `compose.yaml`. Put them in a `.env` file next to it, as in the PostgreSQL example below.

## PostgreSQL

SQLite suits most installations. To use PostgreSQL, create two databases, `prowlarr-main` and `prowlarr-log`, then set:

```yaml
environment:
  PROWLARR__POSTGRES__HOST: postgres
  PROWLARR__POSTGRES__USER: prowlarr
  PROWLARR__POSTGRES__PASSWORD: ${POSTGRES_PASSWORD}
```

The default port is 5432. Prowlarr does not migrate data from SQLite to PostgreSQL.

## File system and resources

| Path | Access | Content |
|---|---|---|
| `/config` | read and write | Database, `config.xml`, logs, backups, indexer definitions |
| `/tmp` | read and write, in memory, 64 MB | Temporary files |
| everything else | read-only | Application and libraries |

`compose.yaml` limits the container to 512 MB of memory, 200 processes and 30 MB of logs. If Docker stops it for lack of memory, raise `mem_limit`.

---

← [Installation](installation.md) · [Home](../README.md) · [Operations](operations.md) →
