# syntax=docker/dockerfile:1
# Prowlarr built from source, on a FROM scratch image.
# Prowlarr compilé depuis les sources, sur une image FROM scratch.

# Rewritten by scripts/update.sh. The build fails if the tag no longer points to
# this commit.
# Réécrits par scripts/update.sh. Le build échoue si le tag ne pointe plus sur
# ce commit.
ARG VERSION=3.2.1.5871
ARG COMMIT=51c6aab6474b4c24578b015a620e46743ea5d78b

# All compile stages run on the build machine architecture: node and dotnet
# produce the arm64 image without emulation.
# Toutes les étapes de compilation tournent sur l'architecture de la machine de
# build : node et dotnet produisent l'image arm64 sans émulation.

FROM scratch AS source
ARG VERSION COMMIT
ADD --checksum=$COMMIT https://github.com/Prowlarr/Prowlarr.git#v$VERSION /

# --- Web UI / Interface web --------------------------------------------------
FROM --platform=$BUILDPLATFORM node:24-alpine@sha256:deb5d6677935319519001805859a80efb24b45a7e9e291f574809f3b938eba6f AS frontend
WORKDIR /src
COPY --from=source /package.json /yarn.lock /.yarnrc ./
RUN --mount=type=cache,target=/yarn-cache \
    yarn install --frozen-lockfile --ignore-scripts --network-timeout 120000 --cache-folder /yarn-cache
COPY --from=source / ./
RUN yarn run build --env production

# The bundled .NET runtime comes from this SDK: updating this digest also applies
# .NET security fixes.
# --- .NET server / Serveur .NET ----------------------------------------------
# Le runtime .NET embarqué est celui de ce SDK : mettre à jour ce digest
# applique aussi les correctifs de sécurité de .NET.
FROM --platform=$BUILDPLATFORM mcr.microsoft.com/dotnet/sdk:10.0-alpine@sha256:044eb0d119adb0b9f8a2a9ad039742d61aa70ff17a8e9d67648464250da0193e AS backend
ARG VERSION TARGETARCH
ENV DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
WORKDIR /src
COPY --from=source / ./
COPY patches/ /patches/
# global.json pins an exact SDK; the digest above is the reference instead.
# global.json fige un SDK précis ; c'est le digest ci-dessus qui fait foi.
RUN rm global.json \
    && for p in /patches/*.patch; do \
         [ -e "$p" ] || continue; echo "patch: $p"; git apply --verbose "$p" || exit 1; \
       done
# Prowlarr.Mono is loaded dynamically, so it must be published explicitly.
# NuGetAudit is off because Trivy scans the final image.
# Prowlarr.Mono est chargé dynamiquement : il faut le publier explicitement.
# NuGetAudit est coupé car le scan Trivy s'en charge sur l'image finale.
RUN --mount=type=cache,target=/root/.nuget/packages \
    case "$TARGETARCH" in amd64) rid=linux-musl-x64 ;; *) rid="linux-musl-$TARGETARCH" ;; esac \
    && for project in NzbDrone.Console/Prowlarr.Console NzbDrone.Mono/Prowlarr.Mono; do \
         dotnet publish "src/$project.csproj" -c Release -f net10.0 -r "$rid" --self-contained \
           -p:Platform=Posix -p:AssemblyVersion="$VERSION" -p:AssemblyConfiguration=master \
           -p:EnableAnalyzers=false -p:NuGetAudit=false \
           -o /publish || exit 1; \
       done

# .NET native libraries for the target architecture. Nothing runs in this stage.
# --- Assembly / Assemblage ---------------------------------------------------
# Bibliothèques natives de .NET pour l'architecture cible. Rien n'y est exécuté.
FROM mcr.microsoft.com/dotnet/runtime-deps:10.0-alpine-extra@sha256:3cbe25f1191732382e57618b43441c81fe08aee21e5a69efc18e5054c85a2b53 AS libs

FROM --platform=$BUILDPLATFORM mcr.microsoft.com/dotnet/runtime-deps:10.0-alpine-extra@sha256:3cbe25f1191732382e57618b43441c81fe08aee21e5a69efc18e5054c85a2b53 AS tools

FROM --platform=$BUILDPLATFORM golang:1.27-alpine@sha256:8a75a689dd0c842764e6df05ff6d8a06fd2c2824f3668352f747bef28e6b39fa AS healthcheck
ARG TARGETOS TARGETARCH
WORKDIR /src
COPY shared/healthcheck/go.mod shared/healthcheck/main.go ./
RUN CGO_ENABLED=0 GOOS=$TARGETOS GOARCH=$TARGETARCH \
    go build -trimpath -ldflags='-s -w -buildid=' -o /healthcheck .

FROM tools AS rootfs
COPY shared/rootfs.sh /rootfs.sh
RUN --mount=type=bind,from=libs,target=/libs \
    sh /rootfs.sh /libs /rootfs \
      libstdc++ libssl3 zlib icu-libs icu-data-full tzdata ca-certificates-bundle

FROM tools AS app
ARG VERSION
WORKDIR /out/app/bin
# The folder must be named "bin": only then does Prowlarr read ../package_info and
# disable its built-in updater.
# Le dossier doit s'appeler « bin » : c'est la condition pour que Prowlarr lise
# ../package_info et désactive sa mise à jour intégrée.
COPY --from=backend /publish/ ./
COPY --from=frontend /src/_output/UI/ ./UI/
COPY --from=source /LICENSE ./
RUN mkdir /config \
    && rm -f createdump libmscordaccore.so libmscordbi.so libcoreclrtraceptprovider.so \
    && find . \( -name '*.pdb' -o -name '*.js.map' -o -name 'Prowlarr*.xml' \) -delete \
    && chmod -R u=rwX,go=rX /out/app \
    && printf 'PackageVersion=%s\nPackageAuthor=gaiserik\nUpdateMethod=docker\nBranch=master\n' "$VERSION" > /out/app/package_info

FROM scratch
ARG VERSION
LABEL org.opencontainers.image.title="prowlarr" \
      org.opencontainers.image.description="Prowlarr built from source, hardened FROM scratch image" \
      org.opencontainers.image.version="$VERSION" \
      org.opencontainers.image.licenses="GPL-3.0-only" \
      org.opencontainers.image.url="https://prowlarr.com"

# Everything belongs to root: the process can change neither its code nor its
# libraries. It only owns /config.
# Tout appartient à root : le processus ne peut modifier ni son code ni ses
# bibliothèques. Seul /config lui appartient.
COPY --from=rootfs /rootfs/ /
COPY --from=healthcheck /healthcheck /healthcheck
COPY --from=app /out/ /
COPY --from=app --chown=65532:65532 /config /config

# This is a rebuilt version: its error reports should not go to Prowlarr, hence
# ANALYTICSENABLED=false.
# Cette version est recompilée : ses rapports d'erreur n'ont pas à partir chez
# Prowlarr, d'où ANALYTICSENABLED=false.
ENV DOTNET_RUNNING_IN_CONTAINER=true \
    PROWLARR__LOG__ANALYTICSENABLED=false \
    DOTNET_EnableDiagnostics=0 \
    HOME=/config \
    TMPDIR=/tmp

USER 65532:65532
VOLUME /config
EXPOSE 9696
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --start-interval=2s --retries=3 \
    CMD ["/healthcheck", "127.0.0.1:9696", "/ping"]
ENTRYPOINT ["/app/bin/Prowlarr", "-nobrowser", "-data=/config"]
