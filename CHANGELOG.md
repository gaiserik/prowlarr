# Changelog

**English** · [Français](CHANGELOG.fr.md)

This file covers the image. For the application, see the [Prowlarr release notes](https://github.com/Prowlarr/Prowlarr/releases).

## 2027-01-01

- First version: Prowlarr 3.2.1.5871 built from source, hardened `FROM scratch` image for amd64 and arm64.
- YamlDotNet 18.1.2, which fixes CVE-2026-142212.
- The arm64 image is tested and scanned like the amd64 one, and every build tests the update of an existing installation.
- New `-rN` tags, which always give the same build.
- `compose.yaml` limits the container logs to 30 MB, and the README shows all its settings.
- New major versions of Prowlarr are no longer merged automatically.

---

← [Contributing](CONTRIBUTING.md) · [Home](README.md)
