# Changements

[English](CHANGELOG.md) · **Français**

Ce fichier suit l'image. Pour l'application, voir les [notes de version de Prowlarr](https://github.com/Prowlarr/Prowlarr/releases).

## 2027-01-01

- Première version : Prowlarr 3.2.1.5871 compilé depuis les sources, image `FROM scratch` hardened pour amd64 et arm64.
- YamlDotNet 18.1.2, qui corrige CVE-2026-142212.
- L'image arm64 est testée et scannée comme l'image amd64, et chaque build teste la mise à jour d'une installation existante.
- Nouveaux tags `-rN`, qui donnent toujours le même build.
- `compose.yaml` limite les logs du conteneur à 30 Mo, et le README montre tous ses réglages.
- Les nouvelles versions majeures de Prowlarr ne sont plus fusionnées automatiquement.

---

← [Contribuer](CONTRIBUTING.fr.md) · [Accueil](README.fr.md)
