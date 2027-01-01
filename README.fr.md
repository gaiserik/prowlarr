<div align="center">

# Prowlarr · hardened

Une petite image Docker verrouillée pour [Prowlarr](https://github.com/Prowlarr/Prowlarr), compilée depuis les sources.

[![build](https://github.com/gaiserik/prowlarr/actions/workflows/build.yml/badge.svg)](https://github.com/gaiserik/prowlarr/actions/workflows/build.yml)
![Prowlarr 3.2.1.5871](https://img.shields.io/badge/Prowlarr-3.2.1.5871-orange)
![amd64 | arm64](https://img.shields.io/badge/arch-amd64%20%7C%20arm64-blue)
[![GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-green)](LICENSE)

[English](README.md) · **Français**

[Pourquoi cette image](#pourquoi-cette-image) · [Démarrage rapide](#démarrage-rapide) · [Configuration](#configuration) · [Sécurité](#sécurité) · [Fabrication](#fabrication) · [Documentation](#documentation)

</div>

---

Prowlarr gère vos indexeurs et les synchronise avec Sonarr, Radarr et les applications du même type. Ce projet le livre dans une image qui contient **uniquement ce dont Prowlarr a besoin pour tourner**, et rien qui puisse servir à un attaquant.

## Pourquoi cette image

| | |
|---|---|
| 📦 **Minimale** | `FROM scratch` : ni shell, ni gestionnaire de paquets |
| 🔒 **Verrouillée** | Jamais en root (UID 65532), racine en lecture seule, aucune capability |
| 🔍 **Traçable** | Sources figées par commit, images de base par digest, [SBOM et provenance](https://github.com/gaiserik/prowlarr/attestations) publiés |
| 🧪 **Testée** | Démarrée réellement dans ces conditions et scannée avant chaque publication |
| 🩹 **Rapide à corriger** | Compilée depuis les sources : une dépendance vulnérable se corrige sans attendre Prowlarr |

## Démarrage rapide

Enregistrer ce fichier sous le nom `compose.yaml`, puis lancer `docker compose up -d` :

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

Ouvrir **http://votre-serveur:9696** et choisir un identifiant : c'est tout.

<details>
<summary><b>Plutôt <code>docker run</code> ?</b></summary>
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
> Le port 9696 est ouvert à tout le réseau. Définir l'identifiant tout de suite, et ne pas exposer ce port directement à Internet. Pour le limiter à la machine locale, écrire `"127.0.0.1:9696:9696"`.

## Configuration

| À changer | Dans `compose.yaml` |
|---|---|
| Port | Nombre de gauche dans `"9696:9696"` |
| Fuseau horaire | `TZ` |
| Dossier des données | `/srv/prowlarr:/config` au lieu de `config:/config`, et `user: "1000:1000"` avec le propriétaire de ce dossier |
| Version | `:3.2.1.5871` au lieu de `:latest`, pour choisir quand mettre à jour |

Les réglages propres à Prowlarr et PostgreSQL sont décrits dans [Configuration](docs/configuration.fr.md).

## Sécurité

Chaque build passe ces contrôles, et rien n'est publié si l'un d'eux échoue :

| Contrôle | Outil | Quand |
|---|---|---|
| Vulnérabilités connues et secrets dans l'image | [Trivy](https://trivy.dev) | À chaque build, et chaque lundi |
| Code des workflows et de la sonde de santé | CodeQL | À chaque changement, et chaque lundi |
| Ni shell, ni fichier setuid, utilisateur non-root | `scripts/test.sh` | À chaque build |
| Démarrage, API, redémarrage et arrêt en mode verrouillé, en amd64 et arm64 | `scripts/test.sh` | À chaque build |
| Mise à jour depuis l'image publiée, avec ses données | `scripts/test.sh` | À chaque build |
| Qualité du Dockerfile et des scripts | hadolint, ShellCheck, `go vet` | À chaque build |

Toute vulnérabilité **haute ou critique** qui a un correctif bloque la publication. Le rapport du scan est en bas de chaque [build](https://github.com/gaiserik/prowlarr/actions/workflows/build.yml?query=branch%3Amain). Chaque image est signée. Détails et limites dans [Sécurité](SECURITY.fr.md).

## Fabrication

```mermaid
flowchart LR
  S["Sources de Prowlarr<br>commit figé"] --> F["Interface web<br>Node"]
  S --> B["Serveur<br>.NET"]
  P["patches/"] --> B
  A["Bibliothèques Alpine<br>digest figé"] --> I
  F --> I["Image<br>FROM scratch"]
  B --> I
  I --> T["Tests"] --> V["Scan Trivy"] --> R["ghcr.io"]
```

Les nouvelles versions stables de Prowlarr et les images de base sont testées, fusionnées et publiées automatiquement. Une nouvelle version majeure vous est laissée, car elle modifie la base sans retour possible. Si un contrôle échoue, rien n'est publié. Le détail se trouve dans [Architecture](docs/architecture.fr.md).

## Documentation

| Page | Contenu |
|---|---|
| 🚀 [Installation](docs/installation.fr.md) | Image publiée, accès réseau, reprise d'une installation existante |
| ⚙️ [Configuration](docs/configuration.fr.md) | Variables d'environnement, PostgreSQL, ressources |
| 🛠️ [Exploitation](docs/operations.fr.md) | Mise à jour, retour arrière, sauvegarde, dépannage |
| 🏗️ [Architecture](docs/architecture.fr.md) | Étapes du build, arborescence, choix techniques |
| 🛡️ [Sécurité](SECURITY.fr.md) | Mesures, limites, gestion des CVE |
| 🤝 [Contribuer](CONTRIBUTING.fr.md) | Développement, correctifs, CI |
| 📝 [Changements](CHANGELOG.fr.md) | Historique de l'image |

## Questions fréquentes

<details>
<summary><b>Puis-je garder ma configuration actuelle de Prowlarr ?</b></summary>
<br>

Oui. Arrêter l'ancien conteneur, sauvegarder son dossier, puis l'indiquer dans `compose.yaml` et mettre dans `user:` le propriétaire de ce dossier. Voir [Reprendre une installation existante](docs/installation.fr.md#reprendre-une-installation-existante).

</details>

<details>
<summary><b>Où sont PUID et PGID ?</b></summary>
<br>

Ils sont inutiles. **Cette image ne tourne jamais en root** : par défaut, elle utilise l'UID 65532, sans privilèges.

D'autres images démarrent en root pour lire `PUID`/`PGID`, puis abandonnent leurs privilèges. Ici, pour utiliser votre propre utilisateur, ajouter `user: "1000:1000"` dans `compose.yaml`.

</details>

<details>
<summary><b>Pourquoi <code>docker exec … sh</code> échoue-t-il ?</b></summary>
<br>

L'image n'a pas de shell, volontairement. [Dépanner](docs/operations.fr.md#dépanner) montre comment attacher un conteneur de débogage temporaire.

</details>

<details>
<summary><b>Comment mettre à jour ?</b></summary>
<br>

Lancer `docker compose pull && docker compose up -d`. Voir [Mettre à jour](docs/operations.fr.md#mettre-à-jour).

</details>

---

<div align="center">
<sub>Projet non affilié à l'équipe Prowlarr · <a href="LICENSE">GPL-3.0</a></sub>
</div>
