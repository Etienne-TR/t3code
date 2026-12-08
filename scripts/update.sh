#!/usr/bin/env bash
# Met sources.json à la dernière version stable de T3 Code publiée sur
# github.com/pingdotgg/t3code (les nightlies, marquées pre-release, sont
# ignorées). L'empreinte du .deb est celle que GitHub calcule pour l'asset,
# recoupée avec le fichier SHA256SUMS de la release ; Nix la vérifie au
# téléchargement.
#
# Usage : scripts/update.sh (dans `nix develop`, ou avec curl, jq et nix dans
# le PATH). Code 0, sources.json écrit seulement s'il change. GITHUB_TOKEN,
# s'il est défini, évite la limite de l'API anonyme.
set -euo pipefail

repo="pingdotgg/t3code"
root="$(cd "$(dirname "$0")/.." && pwd)"

die() { echo "erreur : $*" >&2; exit 1; }

auth=()
[ -n "${GITHUB_TOKEN:-}" ] && auth=(-H "Authorization: Bearer $GITHUB_TOKEN")

release=$(curl -fsSL --retry 3 "${auth[@]}" -H "Accept: application/vnd.github+json" \
  "https://api.github.com/repos/$repo/releases/latest")

tag=$(jq -r .tag_name <<<"$release")
version=${tag#v}
[[ "$version" =~ ^[0-9]+(\.[0-9]+)+$ ]] || die "version inattendue : $tag"

name="T3-Code-$version-amd64.deb"
url=$(jq -r --arg n "$name" '.assets[] | select(.name == $n) | .browser_download_url' <<<"$release")
digest=$(jq -r --arg n "$name" '.assets[] | select(.name == $n) | .digest' <<<"$release")
[ -n "$url" ] && [ "${digest#sha256:}" != "$digest" ] || die "$name absent de la release $tag"
sha=${digest#sha256:}

# Recoupement avec SHA256SUMS publié dans la release, s'il liste le .deb.
sums=$(jq -r '.assets[] | select(.name == "SHA256SUMS") | .browser_download_url' <<<"$release")
if [ -n "$sums" ]; then
  listed=$(curl -fsSL --retry 3 "$sums" | awk -v n="$name" '$2 == n || $2 == "*" n { print $1 }')
  [ -z "$listed" ] || [ "$listed" = "$sha" ] || die "SHA256SUMS ($listed) diffère de GitHub ($sha)"
fi

current=$(jq -r .version "$root/sources.json" 2>/dev/null || echo "aucune")
if [ "$current" = "$version" ]; then
  echo "Déjà à jour : $version"
  exit 0
fi
jq -n --arg v "$version" --arg u "$url" --arg h "$(nix hash convert --hash-algo sha256 --to sri "$sha")" \
  '{version: $v, url: $u, hash: $h}' >"$root/sources.json"
echo "T3 Code : $current -> $version"
