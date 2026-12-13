#!/usr/bin/env bash
set -euo pipefail

ARCH="$(uname -m)"
WORK="$HOME/.cache/chirp-next-build"
INDEX="https://archive.chirpmyradio.com/chirp_next/"
mkdir -p "$WORK/src" "$WORK/out"

VER=$(curl -fsSL "$INDEX" \
  | grep -oE 'next-[0-9]{8}' \

  | sort -u | tail -n1 | sed 's/^next-//')
if [ -z "$VER" ]; then
  echo "Failed to resolve latest CHIRP-next date."
  exit 1
fi

REL_URL="${INDEX}next-${VER}/"
TAR="chirp-${VER}.tar.gz"
SUM="SHA256SUM"

curl -fL "${REL_URL}${TAR}" -o "$WORK/$TAR"
curl -fL "${REL_URL}${SUM}" -o "$WORK/$SUM"
(
  cd "$WORK"
  grep " ${TAR}$" "$SUM" | sha256sum -c -
)

STAGE="$WORK/src/chirp-${VER}"
rm -rf "$STAGE"
mkdir -p "$STAGE"
tar -xzf "$WORK/$TAR" -C "$STAGE" --strip-components=1

# Build pure-Python wheel for this host arch
python3 -m pip wheel --no-deps --no-build-isolation \
  -w "$WORK/out" "$STAGE"
WHL=$(ls -t "$WORK/out/chirp-${VER}"*.whl | head -n1)

if command -v rpmbuild >/dev/null 2>&1; then
  RPMTOP="$WORK/rpmbuild"
  mkdir -p "$RPMTOP"/{BUILD,RPMS,SOURCES,SPECS,SRPMS}
  ROOT="$RPMTOP/BUILDROOT/chirp-${VER}-1.${ARCH}"
  rm -rf "$ROOT"
  mkdir -p "$ROOT"
  python3 -m pip install --no-deps --root "$ROOT" \
    --prefix /usr "$WHL"

  cat << SPEC > "$RPMTOP/SPECS/chirp.spec"
Name:           chirp
Version:        ${VER}
Release:        1%{?dist}
Summary:        CHIRP-next radio programming tool
License:        GPL-3.0-or-later
BuildArch:      ${ARCH}
Requires:       python3, python3-wxpython4
Requires:       python3-pyserial, python3-yattag

%description
Locally built CHIRP-next ${VER} (${ARCH}) package.

%install
cp -a "${ROOT}/." "%{buildroot}/"

%files
/usr/*
SPEC

  rpmbuild --define "_topdir $RPMTOP" \
    --target "$ARCH" -bb "$RPMTOP/SPECS/chirp.spec"
  PKG=$(find "$RPMTOP/RPMS" \
    -name "chirp-${VER}-1*.${ARCH}.rpm" | head -n1)
  sudo dnf upgrade -y --allowerasing "$PKG" \
    || sudo dnf install -y "$PKG"
elif command -v dpkg-deb >/dev/null 2>&1; then
  case "$ARCH" in
    x86_64) DEB_ARCH="amd64" ;;
    aarch64|arm64) DEB_ARCH="arm64" ;;
    *) DEB_ARCH="$ARCH" ;;
  esac
  DEBDIR="$WORK/deb/chirp_${VER}-1_${DEB_ARCH}"
  rm -rf "$DEBDIR"
  mkdir -p "$DEBDIR/DEBIAN"
  python3 -m pip install --no-deps --root "$DEBDIR" \
    --prefix /usr "$WHL"
  cat << CTRL > "$DEBDIR/DEBIAN/control"
Package: chirp
Version: 1:${VER}-1
Section: hamradio
Priority: optional
Architecture: ${DEB_ARCH}
Depends: python3, python3-wxgtk4.0, python3-serial
Maintainer: local-build
Description: Local CHIRP-next ${VER} (${ARCH}) build
CTRL
  PKG="$WORK/out/chirp_${VER}-1_${DEB_ARCH}.deb"
  dpkg-deb --build "$DEBDIR" "$PKG"
  sudo apt-get install -y "$PKG"
else
  echo "No rpmbuild/dpkg-deb found; built wheel: $WHL"
  exit 1
fi
echo "Upgraded system chirp to ${VER} (${ARCH})."
