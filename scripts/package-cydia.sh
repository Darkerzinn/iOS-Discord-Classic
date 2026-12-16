#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Uso: $0 /caminho/para/Aplicativo.app [versão]" >&2
  exit 2
}

[[ $# -ge 1 && $# -le 2 ]] || usage
APP_INPUT=$1
VERSION=${2:-0.1.0}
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
dpkg-deb --build "$STAGE" "$DEB" >/dev/null
(
  cd "$DOCS"
  dpkg-scanpackages . /dev/null > Packages
  gzip -n -kf Packages
)
printf 'Pacote gerado: %s\nÍndices: %s/Packages e %s/Packages.gz\n' "$DEB" "$DOCS" "$DOCS"
