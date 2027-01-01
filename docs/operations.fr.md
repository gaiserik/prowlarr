# Exploitation

[English](operations.md) · **Français**

## Mettre à jour

La mise à jour intégrée de Prowlarr est désactivée : on remplace l'image, jamais l'application dans le conteneur.

1. [Sauvegarder](#sauvegarder).
2. Lire les [notes de version de Prowlarr](https://github.com/Prowlarr/Prowlarr/releases).
3. Si `compose.yaml` indique une version, la changer.
4. `docker compose pull && docker compose up -d --wait`.

`--wait` ne rend la main que lorsque la sonde de santé réussit.

## Revenir en arrière

Une mise à jour peut modifier la base. Il faut donc remettre l'ancienne version **et** restaurer la sauvegarde faite avant la mise à jour.

## Sauvegarder

Prowlarr crée ses propres sauvegardes, visibles dans *System → Backup*. Pour une copie complète du volume :

```sh
docker compose stop
docker run --rm -v prowlarr_config:/config:ro -v "$PWD:/backup" alpine \
  tar -czf /backup/prowlarr-config.tar.gz -C /config .
docker compose start
```

L'archive contient la clé d'API et les identifiants des indexeurs : la conserver en lieu sûr et hors du dépôt Git.

## Restaurer

Ces commandes effacent la configuration actuelle.

```sh
docker compose stop
docker run --rm -v prowlarr_config:/config -v "$PWD:/backup:ro" alpine \
  sh -c 'tar -tzf /backup/prowlarr-config.tar.gz >/dev/null && find /config -mindepth 1 -delete && tar -xzf /backup/prowlarr-config.tar.gz -C /config'
docker compose up -d --wait
```

## Dépanner

L'image n'a pas de shell, donc `docker exec prowlarr sh` échoue. Commandes utiles :

```sh
docker compose logs -f
docker inspect -f '{{json .State.Health}}' prowlarr
docker exec prowlarr /healthcheck 127.0.0.1:9696 /ping && echo OK
```

Pour un shell avec le réseau et les fichiers du conteneur, visibles dans `/proc/1/root` :

```sh
docker run --rm -it --pid container:prowlarr --network container:prowlarr \
  --cap-add SYS_PTRACE alpine
```

| Symptôme | Cause probable | Solution |
|---|---|---|
| `Access to the path '/config/...' is denied` | `/config` n'appartient pas à l'utilisateur du conteneur | Aligner `user:` sur le propriétaire du dossier |
| Reste `unhealthy` alors que l'interface répond | Port interne modifié | Revenir au port 9696 |
| Code de sortie 137 | Mémoire insuffisante, ou arrêt forcé | `docker inspect -f '{{.State.OOMKilled}}' prowlarr`, puis augmenter `mem_limit` |
| Page inaccessible depuis une autre machine | Port limité à `127.0.0.1`, ou pare-feu | Vérifier `ports` et le pare-feu |

Avant de signaler un bug à Prowlarr, le reproduire avec une version officielle.

---

← [Configuration](configuration.fr.md) · [Accueil](../README.fr.md) · [Architecture](architecture.fr.md) →
