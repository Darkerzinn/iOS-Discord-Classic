#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Uso: $0 /caminho/para/Aplicativo.app [versão]" >&2
  exit 2
}

[[ $# -ge 1 && $# -le 2 ]] || usage
APP_INPUT=$1
VERSION=${2:-1.4-1}
[[ -d "$APP_INPUT" ]] || { echo "Erro: .app não encontrado: $APP_INPUT" >&2; exit 1; }
[[ -f "$APP_INPUT/Info.plist" ]] || { echo "Erro: Info.plist ausente no .app" >&2; exit 1; }
[[ "$VERSION" =~ ^[0-9A-Za-z][0-9A-Za-z.+:~-]*$ ]] || { echo "Erro: versão inválida" >&2; exit 2; }
command -v dpkg-deb >/dev/null || { echo "Erro: dpkg-deb é necessário" >&2; exit 1; }
command -v dpkg-scanpackages >/dev/null || { echo "Erro: dpkg-scanpackages é necessário" >&2; exit 1; }
command -v gzip >/dev/null || { echo "Erro: gzip é necessário" >&2; exit 1; }

ROOT=$(cd "$(dirname "$0")/.." && pwd)
CONTROL_TEMPLATE="$ROOT/packaging/control"
DOCS="$ROOT/docs"
PACKAGE_ID=$(awk -F': ' '$1 == "Package" { print $2; exit }' "$CONTROL_TEMPLATE")
[[ "$PACKAGE_ID" =~ ^[a-z0-9][a-z0-9.+-]+$ ]] || { echo "Erro: identificador Package inválido em packaging/control" >&2; exit 1; }
APP_NAME=$(basename "$APP_INPUT")
[[ "$APP_NAME" == *.app ]] || { echo "Erro: caminho precisa apontar para uma pasta .app" >&2; exit 1; }
STAGE=$(mktemp -d "${TMPDIR:-/tmp}/discordclassic-package.XXXXXX")
cleanup() { rm -rf "$STAGE"; }
trap cleanup EXIT

mkdir -p "$STAGE/DEBIAN" "$STAGE/Applications" "$DOCS"
cp -R "$APP_INPUT" "$STAGE/Applications/"
sed "s/^Version: .*/Version: $VERSION/" "$CONTROL_TEMPLATE" > "$STAGE/DEBIAN/control"
DEB="$DOCS/${PACKAGE_ID}_${VERSION}_iphoneos-arm.deb"
chmod 0755 "$STAGE"
# iOS 9's Cydia/dpkg cannot read the zstd format used by modern dpkg-deb defaults.
dpkg-deb --root-owner-group -Zgzip -z9 --build "$STAGE" "$DEB" >/dev/null
if ! ar t "$DEB" | grep -Fxq 'control.tar.gz' || ! ar t "$DEB" | grep -Fxq 'data.tar.gz'; then
  echo "Erro: pacote não usa compressão gzip compatível com Cydia legado." >&2
  exit 1
fi
dpkg-deb --info "$DEB" >/dev/null
dpkg-deb --field "$DEB" Package Version Architecture >/dev/null
(
  cd "$DOCS"
  dpkg-scanpackages . /dev/null | awk 'NF { last = NR } { lines[NR] = $0 } END { for (i = 1; i <= last; i++) print lines[i] }' > Packages
  gzip -n -kf Packages
)
printf 'Pacote gerado: %s\nÍndices: %s/Packages e %s/Packages.gz\n' "$DEB" "$DOCS" "$DOCS"
