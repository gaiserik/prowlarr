# Architecture

**English** · [Français](architecture.fr.md)

## Build stages

| Stage | Role |
|---|---|
| `source` | Fetches the Prowlarr tag `VERSION`; fails if it no longer points to `COMMIT` |
| `frontend` | Builds the web UI with Node and Prowlarr's `yarn.lock` |
| `backend` | Applies `patches/`, then builds the server and the .NET runtime it bundles |
| `libs` | Provides the Alpine packages for the target architecture; nothing runs in it |
| `healthcheck` | Builds the health probe |
| `rootfs` | Extracts only the required packages, with `shared/rootfs.sh` |
| `app` | Assembles the application and removes what is not needed at run time |
| final | `FROM scratch`, receives `rootfs`, the probe and `app` |

Compilers run on the build machine architecture and target that of the image: arm64 is built without emulation.

## File layout

```text
Dockerfile              build and final image
compose.yaml            locked-down deployment
patches/                fixes applied to the Prowlarr sources
shared/rootfs.sh        Alpine package extraction
shared/healthcheck/     health probe in Go
scripts/                lint, tests, scan, update
.github/                CI, Dependabot, PR template
```

## Technical choices

**Build from source instead of reusing the official binary.** A dependency or .NET can be fixed without waiting for a Prowlarr release. In return, the build takes longer and can break when Prowlarr changes its own.

**Bundled .NET runtime.** The Prowlarr team ships it this way, and the image keeps the same layout. The runtime version follows the SDK image digest.

**`global.json` removed.** It requires an exact SDK and would block security updates. The SDK image digest plays that role.

**apk database kept.** Without it, a scanner finds no package in a `scratch` image and wrongly reports zero vulnerabilities. `rootfs.sh` keeps a version reduced to the packages present.

**`/app/bin` folder.** Prowlarr only reads `package_info`, which disables its built-in updater, if its folder is named `bin`.

**Full ICU data.** This language data takes about 30 MB. Prowlarr parses dates and text from indexers in many languages: reducing it could cause silent errors.

---

← [Operations](operations.md) · [Home](../README.md) · [Security](../SECURITY.md) →
