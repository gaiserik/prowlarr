# Contributing

**English** · [Français](CONTRIBUTING.fr.md)

## Develop

Requirements: Docker with BuildKit, Bash, Make, curl and Git. `make update` also needs jq. Node, .NET and Go stay inside the build containers.

| Command | Effect |
|---|---|
| `make build` | Builds `prowlarr:dev` |
| `make run` | Runs `prowlarr:dev` on <http://127.0.0.1:9696>, with data deleted on stop |
| `make test` | Starts the locked-down image and checks its content, the API, restart and stop. With `PREVIOUS=ghcr.io/gaiserik/prowlarr:latest`, also tests the update from that image |
| `make scan` | Looks for high and critical CVEs |
| `make lint` | hadolint, ShellCheck, probe tests, and the README against `compose.yaml` |
| `make check` | All of the above |
| `make update` | Moves to the latest stable Prowlarr version |

Run `make check` before opening a PR, and record any user-visible change in the changelog. Documentation exists in English (`X.md`) and French (`X.fr.md`): update both.

## Patch Prowlarr

A `patches/*.patch` file is applied to the sources before the server is compiled. It does not affect the web UI.

```sh
git clone --branch v3.2.1.5871 --depth 1 https://github.com/Prowlarr/Prowlarr /tmp/prowlarr
# edit /tmp/prowlarr, then from this repository:
git -C /tmp/prowlarr diff > patches/patch-name.patch
```

Add the patch to the table in [SECURITY.md](SECURITY.md#cve-handling). If it no longer applies after an update, the build fails: check whether Prowlarr has included it, then remove or adapt it.

## CI

| Workflow | Trigger | Effect |
|---|---|---|
| `build` | PR, `main`, Monday, manual | Lint, then build, tests and scan on amd64 and arm64. On `main`, then publishes to ghcr.io, signs the image and creates a release for each new version |
| `codeql` | PR, `main`, Monday | Analyzes the workflows and the health probe |
| `update` | twice a day, manual | Merges the bot PRs whose checks have all passed and publishes, then opens a PR if Prowlarr has a new stable version within the same major version |
| Dependabot | every week | Opens PRs for base images and actions, except Node and .NET major versions, which follow Prowlarr |

PRs that change `.github/` are never merged automatically. To stop automatic merging, delete the `merge` job and `needs: merge` in `update.yml`.

For a new major version, run `make update VERSION=x.y.z.n` and check the `Dockerfile` and `patches/`.

One-time setting for `update`: *Settings → Actions → General → Allow GitHub Actions to create and approve pull requests*.

---

← [Security](SECURITY.md) · [Home](README.md) · [Changelog](CHANGELOG.md) →
