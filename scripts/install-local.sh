#!/usr/bin/env sh
set -eu

binary="${1:?binary path is required}"
install_dir="${2:?install directory is required}"
[ -x "$binary" ] || { echo "ERROR: missing binary $binary" >&2; exit 1; }

stage="$(mktemp -d "${TMPDIR:-/tmp}/voxray-local.XXXXXX")"
trap 'rm -rf "$stage"' EXIT HUP INT TERM
cp "$binary" "$stage/voxray"
tar -czf "$stage/voxray.tar.gz" -C "$stage" voxray
GH_INSTALLER_TOKEN= sh scripts/install.sh --version latest --archive "$stage/voxray.tar.gz" --dir "$install_dir"
