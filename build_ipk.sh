#!/bin/sh
# Builds an installable IPK package of the PLi-FullNightHD skin for OpenATV.
# Usage: ./build_ipk.sh [version] [output_dir]
set -e

SRC_DIR="$(cd "$(dirname "$0")" && pwd)"
PKG_NAME="enigma2-plugin-skins-plihd-fullnighthd"
VERSION="${1:-$(date +%Y%m%d)}"
OUT_DIR="${2:-$SRC_DIR}"
ARCH="all"
IPK="$OUT_DIR/${PKG_NAME}_${VERSION}_${ARCH}.ipk"

[ -d "$SRC_DIR/usr/share/enigma2/PLi-FullNightHD" ] || { echo "Skin directory not found" >&2; exit 1; }

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/control" "$WORK/data"

cp -a "$SRC_DIR/usr" "$WORK/data/"

INSTALLED_SIZE="$(du -sk "$WORK/data" | cut -f1)"
cat > "$WORK/control/control" <<EOF
Package: $PKG_NAME
Version: $VERSION
Architecture: $ARCH
Maintainer: PLi-FullNightHD
Section: extra
Priority: optional
Installed-Size: $INSTALLED_SIZE
Description: PLi-FullNightHD skin for OpenATV
EOF

cat > "$WORK/control/postinst" <<'EOF'
#!/bin/sh
[ -z "$D" ] && echo "Skin installed. Select it in Menu > Setup > System > Skin setup and restart enigma2."
exit 0
EOF

cat > "$WORK/control/postrm" <<'EOF'
#!/bin/sh
rm -rf "$D/usr/share/enigma2/PLi-FullNightHD" 2>/dev/null
exit 0
EOF
chmod 755 "$WORK/control/postinst" "$WORK/control/postrm"

TAR_OPTS="--owner=0 --group=0 --numeric-owner"
(cd "$WORK/control" && tar $TAR_OPTS -czf "$WORK/control.tar.gz" .)
(cd "$WORK/data" && tar $TAR_OPTS -czf "$WORK/data.tar.gz" .)
echo "2.0" > "$WORK/debian-binary"

mkdir -p "$OUT_DIR"
rm -f "$IPK"
(cd "$WORK" && ar rc "$IPK" debian-binary control.tar.gz data.tar.gz)

echo "Created $IPK"
