# Installation

[English](installation.md) · **Français**

## Choisir l'image

| Image | Usage |
|---|---|
| `ghcr.io/gaiserik/prowlarr:latest` | Toujours la dernière publication ; le plus simple |
| `ghcr.io/gaiserik/prowlarr:3.2.1.5871` | Une version précise de Prowlarr ; vous choisissez quand mettre à jour |
| `ghcr.io/gaiserik/prowlarr:3.2.1.5871-rN` | Un build précis, qui ne change jamais |

Toutes fonctionnent en amd64 et arm64, sans connexion à un compte. Les deux premiers tags changent quand l'image est reconstruite avec des images de base plus récentes. Un tag terminé par `-rN`, où `N` est le numéro du build, ne change pas. Les [releases](https://github.com/gaiserik/prowlarr/releases) et le résumé de la CI donnent le dernier, avec son digest.

Utiliser le [`compose.yaml`](../compose.yaml) de ce dépôt :

```sh
curl -fsSLO https://raw.githubusercontent.com/gaiserik/prowlarr/main/compose.yaml
docker compose up -d
```

## Accès réseau

Le port 9696 est ouvert sur toutes les adresses de l'hôte. Définir l'identifiant au premier démarrage, et ne pas exposer Prowlarr directement à Internet : Docker peut ouvrir un port même si un pare-feu comme ufw le bloque.

Pour le limiter à la machine locale, écrire `"127.0.0.1:9696:9696"` dans `ports`.

Avec un reverse proxy en conteneur, supprimer la section `ports` et rattacher les deux services à un même réseau Docker : le proxy joint alors `http://prowlarr:9696`. Pour servir Prowlarr dans un sous-dossier, définir `PROWLARR__SERVER__URLBASE=/prowlarr`.

## Reprendre une installation existante

Cette image ne tourne jamais en root et n'utilise donc pas `PUID`/`PGID`. Elle tourne avec l'UID 65532 par défaut, et `user:` permet d'en choisir un autre.

1. Arrêter l'ancien conteneur. Deux instances ne doivent jamais partager la même base SQLite.
2. Sauvegarder le dossier de configuration.
3. Relever son propriétaire : `stat -c '%u:%g' /srv/prowlarr`.
4. Adapter `compose.yaml` :

   ```yaml
   user: "1000:1000"        # valeur relevée à l'étape 3
   volumes:
     - /srv/prowlarr:/config
   ```

5. Lancer `docker compose up -d --wait`, puis vérifier les indexeurs dans l'interface.

Ne pas reprendre la base d'une version de Prowlarr plus récente que celle de l'image : Prowlarr ne sait pas revenir en arrière.

---

[Accueil](../README.fr.md) · [Configuration](configuration.fr.md) →
