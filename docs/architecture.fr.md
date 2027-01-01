# Architecture

[English](architecture.md) · **Français**

## Étapes du build

| Étape | Rôle |
|---|---|
| `source` | Récupère le tag `VERSION` de Prowlarr ; échoue s'il ne pointe plus sur `COMMIT` |
| `frontend` | Compile l'interface avec Node et le `yarn.lock` de Prowlarr |
| `backend` | Applique `patches/`, puis compile le serveur et le runtime .NET qu'il embarque |
| `libs` | Fournit les paquets Alpine de l'architecture cible ; rien n'y est exécuté |
| `healthcheck` | Compile la sonde de santé |
| `rootfs` | Extrait les seuls paquets nécessaires, avec `shared/rootfs.sh` |
| `app` | Assemble l'application et retire ce qui ne sert pas à l'exécution |
| finale | `FROM scratch`, reçoit `rootfs`, la sonde et `app` |

Les compilateurs tournent sur l'architecture de la machine de build et visent celle de l'image : arm64 se construit sans émulation.

## Arborescence

```text
Dockerfile              compilation et image finale
compose.yaml            déploiement verrouillé
patches/                correctifs appliqués aux sources de Prowlarr
shared/rootfs.sh        extraction des paquets Alpine
shared/healthcheck/     sonde de santé en Go
scripts/                lint, tests, scan, mise à jour
.github/                CI, Dependabot, modèle de PR
```

## Choix techniques

**Compiler plutôt que reprendre le binaire officiel.** On peut corriger une dépendance ou .NET sans attendre une version de Prowlarr. En échange, le build est plus long et peut casser quand Prowlarr change le sien.

**Runtime .NET embarqué.** Prowlarr est publié ainsi par son équipe, et l'image garde la même forme. La version du runtime suit le digest de l'image du SDK.

**`global.json` supprimé.** Il impose un SDK précis et bloquerait les mises à jour de sécurité. Le digest de l'image du SDK joue ce rôle.

**Base apk conservée.** Sans elle, un scanner ne trouve aucun paquet dans une image `scratch` et annonce à tort zéro vulnérabilité. `rootfs.sh` en garde une version réduite aux paquets présents.

**Dossier `/app/bin`.** Prowlarr ne lit `package_info`, qui désactive sa mise à jour intégrée, que si son dossier s'appelle `bin`.

**ICU complet.** Ces données de langues occupent environ 30 Mo. Prowlarr analyse des dates et des textes d'indexeurs dans de nombreuses langues : les réduire pourrait causer des erreurs discrètes.

---

← [Exploitation](operations.fr.md) · [Accueil](../README.fr.md) · [Sécurité](../SECURITY.fr.md) →
