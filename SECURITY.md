# Security

**English** · [Français](SECURITY.fr.md)

## Report a vulnerability

- In the image or this repository: use the [private report form](https://github.com/gaiserik/prowlarr/security/advisories/new). Do not open a public issue.
- In Prowlarr itself: follow the [Prowlarr policy](https://github.com/Prowlarr/Prowlarr/security/policy).

Only the latest published image is maintained.

## Measures

| Risk | Measure | Where |
|---|---|---|
| Tools useful to an attacker | No shell, no busybox, no package manager | `Dockerfile` |
| Privilege escalation | UID 65532, no capabilities, `no-new-privileges`, no setuid file | `Dockerfile`, `compose.yaml` |
| Tampering with the application | Files owned by root, read-only root filesystem, non-executable `/tmp` | `Dockerfile`, `compose.yaml` |
| Resource exhaustion | Memory, process and log limits | `compose.yaml` |
| Replaced sources or images | Pinned commit, digests and action SHAs | `Dockerfile`, `.github/` |
| Known vulnerability | Scan on every build and every week | `scripts/scan.sh`, report at the bottom of each [build](https://github.com/gaiserik/prowlarr/actions/workflows/build.yml?query=branch%3Amain) |

The measures in `compose.yaml` do not apply to a plain `docker run`: copy the options used in `scripts/test.sh` in that case.

## Limits

- Prowlarr has no NuGet lock file. Direct versions are fixed, but this repository does not verify package hashes.
- Prowlarr needs Internet access: outgoing traffic from the container is not filtered.
- `/config` contains secrets in clear text. Protect this volume and its backups.

## Verify the image

Every published image is signed with [cosign](https://docs.sigstore.dev/cosign/) by this repository's CI:

```sh
cosign verify ghcr.io/gaiserik/prowlarr:latest \
  --certificate-identity https://github.com/gaiserik/prowlarr/.github/workflows/build.yml@refs/heads/main \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
```

The [SBOM and provenance](https://github.com/gaiserik/prowlarr/attestations) are kept on GitHub. The SBOM is made from the amd64 image. To check where an image was built:

```sh
gh attestation verify oci://ghcr.io/gaiserik/prowlarr:latest --repo gaiserik/prowlarr
```

## CVE handling

CI blocks on any high or critical CVE that has a fix. In order:

1. Update the base images or Prowlarr.
2. Otherwise, fix the dependency with a file in [`patches/`](CONTRIBUTING.md#patch-prowlarr).
3. As a last resort, add an exception to `.trivyignore.yaml` with a reason and an expiry date.

Active patches:

| File | Reason |
|---|---|
| `yamldotnet-CVE-2026-142212.patch` | YamlDotNet 18.1.1 → 18.1.2. Can cause a crash through `YamlStream`, which Prowlarr does not call directly. |

---

← [Architecture](docs/architecture.md) · [Home](README.md) · [Contributing](CONTRIBUTING.md) →
