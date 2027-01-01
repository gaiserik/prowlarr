# Contribuer

[English](CONTRIBUTING.md) · **Français**

## Développer

Prérequis : Docker avec BuildKit, Bash, Make, curl et Git. `make update` demande aussi jq. Node, .NET et Go restent dans les conteneurs de build.

| Commande | Effet |
|---|---|
| `make build` | Construit `prowlarr:dev` |
| `make run` | Lance `prowlarr:dev` sur <http://127.0.0.1:9696>, avec des données effacées à l'arrêt |
| `make test` | Démarre l'image verrouillée et vérifie son contenu, l'API, le redémarrage et l'arrêt. Avec `PREVIOUS=ghcr.io/gaiserik/prowlarr:latest`, teste aussi la mise à jour depuis cette image |
| `make scan` | Cherche les CVE hautes et critiques |
| `make lint` | hadolint, ShellCheck, tests de la sonde, et README comparé à `compose.yaml` |
| `make check` | Tout ce qui précède |
| `make update` | Passe à la dernière version stable de Prowlarr |

Lancer `make check` avant d'ouvrir une PR, et noter dans le changelog tout changement visible à l'usage. La documentation existe en anglais (`X.md`) et en français (`X.fr.md`) : mettre à jour les deux.

## Corriger Prowlarr

Un fichier `patches/*.patch` s'applique aux sources avant la compilation du serveur. Il n'agit pas sur l'interface web.

```sh
git clone --branch v3.2.1.5871 --depth 1 https://github.com/Prowlarr/Prowlarr /tmp/prowlarr
# modifier /tmp/prowlarr, puis depuis ce dépôt :
git -C /tmp/prowlarr diff > patches/nom-du-correctif.patch
```

Ajouter le correctif au tableau de [SECURITY.fr.md](SECURITY.fr.md#gestion-des-cve). S'il ne s'applique plus après une mise à jour, le build échoue : vérifier si Prowlarr l'a intégré, puis le supprimer ou l'adapter.

## CI

| Workflow | Déclenchement | Effet |
|---|---|---|
| `build` | PR, `main`, lundi, manuel | Lint, puis build, tests et scan en amd64 et arm64. Sur `main`, publie ensuite sur ghcr.io, signe l'image et crée une release à chaque nouvelle version |
| `codeql` | PR, `main`, lundi | Analyse les workflows et la sonde de santé |
| `update` | deux fois par jour, manuel | Fusionne les PR des bots dont tous les contrôles sont passés et publie, puis ouvre une PR si Prowlarr a une nouvelle version stable dans la même version majeure |
| Dependabot | chaque semaine | Ouvre des PR pour les images de base et les actions, sauf les versions majeures de Node et .NET, qui suivent Prowlarr |

Les PR qui modifient `.github/` ne sont jamais fusionnées automatiquement. Pour arrêter la fusion automatique, supprimer le job `merge` et `needs: merge` dans `update.yml`.

Pour une nouvelle version majeure, lancer `make update VERSION=x.y.z.n` et vérifier le `Dockerfile` et `patches/`.

Réglage à activer une fois pour `update` : *Settings → Actions → General → Allow GitHub Actions to create and approve pull requests*.

---

← [Sécurité](SECURITY.fr.md) · [Accueil](README.fr.md) · [Changements](CHANGELOG.fr.md) →
