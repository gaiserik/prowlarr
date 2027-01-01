# Sécurité

[English](SECURITY.md) · **Français**

## Signaler une vulnérabilité

- Dans l'image ou ce dépôt : utiliser le [formulaire de signalement privé](https://github.com/gaiserik/prowlarr/security/advisories/new). Ne pas ouvrir d'issue publique.
- Dans Prowlarr lui-même : suivre la [politique de Prowlarr](https://github.com/Prowlarr/Prowlarr/security/policy).

Seule la dernière image publiée est maintenue.

## Mesures

| Risque | Mesure | Où |
|---|---|---|
| Outils utiles à un attaquant | Ni shell, ni busybox, ni gestionnaire de paquets | `Dockerfile` |
| Élévation de privilèges | UID 65532, aucune capability, `no-new-privileges`, aucun fichier setuid | `Dockerfile`, `compose.yaml` |
| Modification de l'application | Fichiers appartenant à root, racine en lecture seule, `/tmp` non exécutable | `Dockerfile`, `compose.yaml` |
| Épuisement des ressources | Limites de mémoire, de processus et de logs | `compose.yaml` |
| Sources ou images remplacées | Commit, digests et SHA des actions figés | `Dockerfile`, `.github/` |
| Vulnérabilité connue | Scan à chaque build et chaque semaine | `scripts/scan.sh`, rapport en bas de chaque [build](https://github.com/gaiserik/prowlarr/actions/workflows/build.yml?query=branch%3Amain) |

Les mesures de `compose.yaml` ne s'appliquent pas à un simple `docker run` : il faut alors reprendre les options utilisées dans `scripts/test.sh`.

## Limites

- Prowlarr n'a pas de fichier de verrouillage NuGet. Les versions directes sont fixes, mais ce dépôt ne vérifie pas l'empreinte des paquets.
- Prowlarr doit joindre Internet : le conteneur n'a pas de filtrage réseau sortant.
- `/config` contient des secrets en clair. Protéger ce volume et ses sauvegardes.

## Vérifier l'image

Chaque image publiée est signée avec [cosign](https://docs.sigstore.dev/cosign/) par la CI de ce dépôt :

```sh
cosign verify ghcr.io/gaiserik/prowlarr:latest \
  --certificate-identity https://github.com/gaiserik/prowlarr/.github/workflows/build.yml@refs/heads/main \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com
```

Le [SBOM et la provenance](https://github.com/gaiserik/prowlarr/attestations) sont conservés sur GitHub. Le SBOM est tiré de l'image amd64. Pour vérifier où une image a été construite :

```sh
gh attestation verify oci://ghcr.io/gaiserik/prowlarr:latest --repo gaiserik/prowlarr
```

## Gestion des CVE

La CI bloque sur toute CVE haute ou critique qui a un correctif. Dans l'ordre :

1. Mettre à jour les images de base ou Prowlarr.
2. Sinon, corriger la dépendance avec un fichier dans [`patches/`](CONTRIBUTING.fr.md#corriger-prowlarr).
3. En dernier recours, ajouter dans `.trivyignore.yaml` une exception avec une justification et une date d'expiration.

Correctifs actifs :

| Fichier | Raison |
|---|---|
| `yamldotnet-CVE-2026-142212.patch` | YamlDotNet 18.1.1 → 18.1.2. Peut provoquer un arrêt brutal via `YamlStream`, que Prowlarr n'appelle pas directement. |

---

← [Architecture](docs/architecture.fr.md) · [Accueil](README.fr.md) · [Contribuer](CONTRIBUTING.fr.md) →
