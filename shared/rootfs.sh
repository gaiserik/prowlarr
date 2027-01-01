#!/bin/sh
# Builds a minimal rootfs from Alpine packages already installed elsewhere.
#
#   rootfs.sh SOURCE DEST PACKAGE...
#
# - copies only the files of the requested packages and their dependencies;
# - keeps an apk database reduced to those packages: without it, Trivy or Grype
#   would find no package in a scratch image and report "0 CVE";
# - creates the non-root user 65532.
#
# The script reads SOURCE without running anything from it, so it also works for
# another architecture, without QEMU emulation.
#
# Compose un rootfs minimal à partir de paquets Alpine déjà installés ailleurs.
#
#   rootfs.sh SOURCE DEST PAQUET...
#
# - copie uniquement les fichiers des paquets demandés et de leurs dépendances ;
# - conserve une base apk réduite à ces paquets : sans elle, Trivy ou Grype ne
#   verraient aucun paquet dans une image scratch et annonceraient « 0 CVE » ;
# - crée l'utilisateur non-root 65532.
#
# Le script lit SOURCE sans rien y exécuter : il fonctionne donc aussi pour une
# autre architecture, sans émulation QEMU.
set -eu

src=${1%/}; dest=${2%/}; shift 2
db=lib/apk/db/installed
[ -f "$src/$db" ] || { echo "apk database not found / base apk introuvable: $src/$db" >&2; exit 1; }
mkdir -p "$dest/lib/apk/db" "$dest/etc" "$dest/tmp"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

awk -v want="$*" -v files="$work/files" '
  function bare(s) { sub(/[<>=~].*/, "", s); return s }
  BEGIN { RS = ""; FS = "\n" }
  {
    for (i = 1; i <= NF; i++) if ($i ~ /^P:/) { name = substr($i, 3); break }
    record[name] = $0; order[++count] = name; provider[name] = name
    for (i = 1; i <= NF; i++) {
      if ($i ~ /^p:/) { n = split(substr($i, 3), a, " "); for (j = 1; j <= n; j++) provider[bare(a[j])] = name }
      if ($i ~ /^D:/) deps[name] = substr($i, 3)
    }
  }
  END {
    tail = split(want, queue, " ")
    for (head = 1; head <= tail; head++) {
      dep = bare(queue[head])
      if (dep ~ /^!/) continue
      if (!(dep in provider)) { print "package or dependency not found / paquet ou dépendance introuvable: " dep > "/dev/stderr"; exit 1 }
      name = provider[dep]
      if (name in keep) continue
      if (name ~ /^(busybox.*|apk-tools|libapk)$/) { print "not allowed in a hardened image / refusé dans une image hardened: " name > "/dev/stderr"; exit 1 }
      keep[name] = 1
      n = split(deps[name], a, " ")
      for (j = 1; j <= n; j++) queue[++tail] = a[j]
    }
    for (k = 1; k <= count; k++) {
      name = order[k]
      if (!(name in keep)) continue
      print record[name] "\n"
      n = split(record[name], line, "\n")
      for (i = 1; i <= n; i++) {
        if (line[i] ~ /^F:/) dir = substr(line[i], 3)
        if (line[i] ~ /^R:/) print (dir == "" ? "" : dir "/") substr(line[i], 3) > files
      }
    }
  }
' "$src/$db" > "$dest/$db"

tar -C "$src" -cf "$work/rootfs.tar" -T "$work/files"
tar -C "$dest" -xf "$work/rootfs.tar"

# Distribution identity, read by scanners.
# Identité de la distribution, lue par les scanners.
cp "$src/etc/alpine-release" "$dest/etc/alpine-release"
cp -L "$src/etc/os-release" "$dest/etc/os-release"

echo 'nonroot:x:65532:65532:nonroot:/nonexistent:/sbin/nologin' > "$dest/etc/passwd"
echo 'nonroot:x:65532:' > "$dest/etc/group"
chmod 1777 "$dest/tmp"

echo "packages kept / paquets retenus: $(sed -n 's/^P://p' "$dest/$db" | tr '\n' ' ')"
