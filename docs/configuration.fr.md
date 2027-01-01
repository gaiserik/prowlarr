# Configuration

[English](configuration.md) · **Français**

Prowlarr enregistre ses réglages dans `/config`. Ils se modifient dans l'interface, ou par variables d'environnement au format `PROWLARR__SECTION__CLE`. Une variable l'emporte sur la valeur de `config.xml`.

## Variables utiles

| Variable | Défaut | Rôle |
|---|---|---|
| `PROWLARR__SERVER__URLBASE` | vide | Sous-dossier derrière un reverse proxy |
| `PROWLARR__AUTH__APIKEY` | générée | Clé d'API |
| `PROWLARR__AUTH__METHOD` | choisi dans l'interface | `Forms`, `Basic` ou `External` |
| `PROWLARR__AUTH__REQUIRED` | choisi dans l'interface | `Enabled` ou `DisabledForLocalAddresses` |
| `PROWLARR__LOG__LEVEL` | `debug` | Niveau des fichiers de log |
| `PROWLARR__LOG__ANALYTICSENABLED` | `false` dans cette image | Rapports d'erreur envoyés à Prowlarr |
| `PROWLARR__APP__INSTANCENAME` | `Prowlarr` | Nom affiché |

La liste complète se trouve dans les classes [`Options`](https://github.com/Prowlarr/Prowlarr/tree/v3.2.1.5871/src/NzbDrone.Common/Options) de Prowlarr.

`PROWLARR__LOG__ANALYTICSENABLED` vaut `false` parce que ce binaire n'est pas celui de Prowlarr : ses erreurs fausseraient leurs statistiques.

Ne pas changer `PROWLARR__SERVER__PORT` : la sonde de santé interroge le port 9696. Changer plutôt le port de gauche dans `ports`.

Ne pas écrire de secret dans `compose.yaml`. Les placer dans un fichier `.env` à côté, comme dans l'exemple PostgreSQL ci-dessous.

## PostgreSQL

SQLite convient à la plupart des installations. Pour utiliser PostgreSQL, créer deux bases, `prowlarr-main` et `prowlarr-log`, puis définir :

```yaml
environment:
  PROWLARR__POSTGRES__HOST: postgres
  PROWLARR__POSTGRES__USER: prowlarr
  PROWLARR__POSTGRES__PASSWORD: ${POSTGRES_PASSWORD}
```

Le port par défaut est 5432. Prowlarr ne migre pas les données de SQLite vers PostgreSQL.

## Système de fichiers et ressources

| Chemin | Accès | Contenu |
|---|---|---|
| `/config` | lecture et écriture | Base, `config.xml`, logs, sauvegardes, définitions d'indexeurs |
| `/tmp` | lecture et écriture, en mémoire, 64 Mo | Fichiers temporaires |
| le reste | lecture seule | Application et bibliothèques |

`compose.yaml` limite le conteneur à 512 Mo de mémoire, 200 processus et 30 Mo de logs. Si Docker l'arrête par manque de mémoire, augmenter `mem_limit`.

---

← [Installation](installation.fr.md) · [Accueil](../README.fr.md) · [Exploitation](operations.fr.md) →
