#!/usr/bin/env bash
set -euo pipefail

MODE="${INSTALL_MODE:-ask}"
ARCH="$(uname -m)"
WORK="$HOME/.cache/chirp-next-build"
PREFIX="/opt/chirp-next"
PKG_NAME="chirp-next-local"
BASE_URL="https://archive.chirpmyradio.com/chirp_next"
GH_API="https://api.github.com/repos/kk7ds/chirp"
GH_ARCHIVE="https://github.com/kk7ds/chirp/archive"
SUM="SHA256SUM"

if [ "$MODE" = "ask" ]; then
  if [ -t 0 ]; then
    echo "CHIRP-next install method:"
    echo "  1) Build native distro package (.rpm/.deb)"
    echo "  2) Install directly to /opt/chirp-next"
    read -r -p "Select [1/2] (default 1): " CHOICE
    if [ "${CHOICE:-1}" = "2" ]; then
      MODE="direct"
    else
      MODE="package"
    fi
  else
    MODE="package"
  fi
fi

mkdir -p "$WORK/src" "$WORK/out"

VER=""
TAR=""
REL_DIR=""

INDEX_HTML="$(curl -fsSL "${BASE_URL}/" 2>/dev/null || true)"
DIR_PAT='next-[0-9]{8}'
TAR_PAT='chirp-[0-9]{8}\.tar\.gz'
REL_DIR="$(printf '%s\n' "$INDEX_HTML" | grep -oE "$DIR_PAT" | sort -u | tail -n1 || true)"

if [ -n "$REL_DIR" ]; then
  REL_URL="${BASE_URL}/${REL_DIR}/"
  DIR_HTML="$(curl -fsSL "$REL_URL" 2>/dev/null || true)"
  TAR="$(printf '%s\n' "$DIR_HTML" | grep -oE "$TAR_PAT" | sort -u | tail -n1 || true)"
  if [ -n "$TAR" ]; then
    VER="$(printf '%s\n' "$TAR" | sed -E 's/^chirp-([0-9]{8})\.tar\.gz$/\1/')"
    curl -fsSL "${REL_URL}${TAR}" -o "$WORK/$TAR" 2>/dev/null || true
    curl -fsSL "${REL_URL}${SUM}" -o "$WORK/$SUM" 2>/dev/null || true
  fi
fi

if [ -n "$TAR" ] && [ -f "$WORK/$TAR" ] && [ -f "$WORK/$SUM" ]; then
  (
    cd "$WORK"
    grep " ${TAR}$" "$SUM" | sha256sum -c -
  )
else
  TAR="chirp-master.tar.gz"
  SRC_URL="${GH_ARCHIVE}/refs/heads/master.tar.gz"
  curl -fL "$SRC_URL" -o "$WORK/$TAR"
  tar -tzf "$WORK/$TAR" >/dev/null

  HDRS=(-H "Accept: application/vnd.github+json")
  REL_JSON="$(curl -fsSL "${HDRS[@]}" "${GH_API}/releases?per_page=10" 2>/dev/null || true)"
  CMT_JSON="$(curl -fsSL "${HDRS[@]}" "${GH_API}/commits/master" 2>/dev/null || true)"
  VER="$(python3 - "$REL_JSON" "$CMT_JSON" << 'PY'
import json, re, sys

pat = re.compile(r"(20\d{2})-?(\d{2})-?(\d{2})")
for raw in sys.argv[1:3]:
    if not raw.strip():
        continue
    try:
        data = json.loads(raw)
    except Exception:
        continue
    if isinstance(data, list):
        dates = []
        for item in data:
            for k in ("tag_name", "name", "published_at"):
                m = pat.search(str(item.get(k) or ""))
                if m:
                    dates.append("".join(m.groups()))
                    break
        if dates:
            print(max(dates))
            sys.exit(0)
    elif isinstance(data, dict):
        cmt = data.get("commit") or {}
        for who in ("committer", "author"):
            dt = str((cmt.get(who) or {}).get("date") or "")
            m = pat.search(dt)
            if m:
                print("".join(m.groups()))
                sys.exit(0)
PY
)"
fi

if [ -z "$VER" ]; then
  echo "Could not determine upstream CHIRP-next version."
  exit 1
fi

STAGE_TMP="$WORK/src/unpack-${VER}"
mkdir -p "$STAGE_TMP"
tar -xzf "$WORK/$TAR" -C "$STAGE_TMP" --strip-components=1

if [ "$TAR" != "chirp-${VER}.tar.gz" ]; then
  cp -f "$WORK/$TAR" "$WORK/chirp-${VER}.tar.gz"
  TAR="chirp-${VER}.tar.gz"
fi

STAGE="$WORK/src/chirp-${VER}"
mkdir -p "$STAGE"
cp -a "$STAGE_TMP/." "$STAGE/"

WHL_DIR="$WORK/out/whl-${VER}"
mkdir -p "$WHL_DIR"
export SETUPTOOLS_SCM_PRETEND_VERSION="${VER}"
export SETUPTOOLS_SCM_PRETEND_VERSION_FOR_CHIRP="${VER}"
PIP_ARGS=(--no-deps --no-build-isolation -w "$WHL_DIR")
python3 -m pip wheel "${PIP_ARGS[@]}" "$STAGE"
WHL="$(ls -t "$WHL_DIR"/chirp-*.whl | head -n1)"

stage_opt_tree() {
  local root_dir="$1"
  mkdir -p "${root_dir}${PREFIX}"
  local inst=(--no-deps --force-reinstall --root "$root_dir")
  python3 -m pip install "${inst[@]}" --prefix "$PREFIX" "$WHL"
}

if [ "$MODE" = "package" ] && command -v rpmbuild >/dev/null 2>&1; then
  RPMTOP="$WORK/rpmbuild-opt"
  mkdir -p "$RPMTOP"/{BUILD,RPMS,SOURCES,SPECS,SRPMS}
  ROOT="$RPMTOP/BUILDROOT/${PKG_NAME}-${VER}-1.${ARCH}"
  mkdir -p "$ROOT"
  stage_opt_tree "$ROOT"

  cat << SPEC > "$RPMTOP/SPECS/${PKG_NAME}.spec"
%define _python_dist_allow_version_zero 1
%define __brp_linkdupes %{nil}
%global __requires_exclude ^python.*dist\\(chirp\\).*$
%global __provides_exclude ^python.*dist\\(chirp\\).*$
Name:           ${PKG_NAME}
Version:        ${VER}
Release:        1%{?dist}
Summary:        Isolated side-by-side CHIRP-next build
License:        GPL-3.0-or-later
BuildArch:      ${ARCH}
AutoReqProv:    no
Requires:       python3, python3-wxpython4
Requires:       python3-pyserial, python3-yattag

%description
Side-by-side CHIRP-next ${VER} (${ARCH}) in ${PREFIX}.

%install
cp -a "${ROOT}/." "%{buildroot}/"

%files
${PREFIX}/*

%changelog
* Sun Dec 13 2026 local-build <local@localhost> - ${VER}-1
- Isolated side-by-side CHIRP-next ${VER} build
SPEC

  SPEC_FILE="$RPMTOP/SPECS/${PKG_NAME}.spec"
  rpmbuild --define "_topdir $RPMTOP" --target "$ARCH" -bb "$SPEC_FILE"
  PAT="${PKG_NAME}-${VER}-1*.${ARCH}.rpm"
  PKG="$(find "$RPMTOP/RPMS" -name "$PAT" | head -n1)"
  sudo dnf install -y "$PKG" || sudo dnf upgrade -y "$PKG"
elif [ "$MODE" = "package" ] && command -v dpkg-deb >/dev/null 2>&1; then
  case "$ARCH" in
    x86_64) DEB_ARCH="amd64" ;;
    aarch64|arm64) DEB_ARCH="arm64" ;;
    *) DEB_ARCH="$ARCH" ;;
  esac
  DEBDIR="$WORK/deb/${PKG_NAME}_${VER}-1_${DEB_ARCH}"
  mkdir -p "$DEBDIR/DEBIAN"
  stage_opt_tree "$DEBDIR"
  cat << CTRL > "$DEBDIR/DEBIAN/control"
Package: ${PKG_NAME}
Version: ${VER}-1
Section: hamradio
Priority: optional
Architecture: ${DEB_ARCH}
Depends: python3, python3-wxgtk4.0, python3-serial
Maintainer: local-build
Description: Isolated CHIRP-next ${VER} in ${PREFIX}
CTRL
  PKG="$WORK/out/${PKG_NAME}_${VER}-1_${DEB_ARCH}.deb"
  dpkg-deb --build "$DEBDIR" "$PKG"
  sudo apt-get install -y "$PKG"
else
  sudo mkdir -p "$PREFIX"
  DIRECT_ARGS=(--no-deps --force-reinstall --prefix "$PREFIX")
  sudo python3 -m pip install "${DIRECT_ARGS[@]}" "$WHL"
fi
echo "Installed ${PKG_NAME} ${VER} (${ARCH}) [${MODE}]"
