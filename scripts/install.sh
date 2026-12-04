#!/usr/bin/env sh
set -eu

repo="${VOXRAY_INSTALL_REPO:-RoTorEx/voxray}"
version="${VOXRAY_VERSION:-latest}"
install_dir="${VOXRAY_INSTALL_DIR:-$HOME/.voxray}"
token_file_override="${VOXRAY_GITHUB_TOKEN_FILE:-}"
archive_path=""
update_path=1
updating=0

usage() {
    echo "Usage: voxray-install.sh [--version VERSION|latest] [--dir PATH] [--archive PATH] [--no-path-update]"
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --version) version="${2:?missing version}"; shift 2 ;;
        --dir|--install-dir) install_dir="${2:?missing directory}"; shift 2 ;;
        --archive) archive_path="${2:?missing archive}"; shift 2 ;;
        --no-path-update) update_path=0; shift ;;
        --update) updating=1; update_path=0; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "ERROR: unknown option: $1" >&2; usage >&2; exit 1 ;;
    esac
done

[ "$(uname -s)" = "Darwin" ] || { echo "ERROR: releases require Apple Silicon macOS" >&2; exit 1; }
case "$(uname -m)" in
    arm64|aarch64) arch=aarch64 ;;
    *) echo "ERROR: unsupported architecture: $(uname -m)" >&2; exit 1 ;;
esac

archive="voxray-macos-$arch.tar.gz"
temp_dir="$(mktemp -d "${TMPDIR:-/tmp}/voxray-install.XXXXXX")"
temporary=
pending_token=
trap 'rm -rf "$temp_dir"; if [ -n "$temporary" ]; then rm -f "$temporary"; fi; if [ -n "$pending_token" ]; then rm -f "$pending_token"; fi' EXIT HUP INT TERM
destination="$install_dir/bin/voxray"
if [ "$updating" -eq 1 ] && [ ! -x "$destination" ] && [ -x "$install_dir/voxray" ]; then
    destination="$install_dir/voxray"
fi
token_file="${token_file_override:-$install_dir/gh-token}"
token="${GH_INSTALLER_TOKEN:-${GH_TOKEN:-${GITHUB_TOKEN:-}}}"
if [ -z "$token" ] && [ -r "$token_file" ]; then
    token="$(sed -n '1{s/^[[:space:]]*//;s/[[:space:]]*$//;p;q;}' "$token_file")"
fi

github_curl() {
    if [ -n "$token" ]; then
        printf 'header = "Authorization: Bearer %s"\n' "$token" |
            curl --config - -fsSL "$@"
    else
        curl -fsSL "$@"
    fi
}

valid_version() {
    printf '%s\n' "$1" | grep -Eq '^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-(alpha|beta|rc)\.(0|[1-9][0-9]*))?$'
}

metadata="$temp_dir/release-metadata.json"
download() {
    if [ -f "$metadata" ]; then
        asset_api=$(python3 - "$metadata" "$1" "$repo" <<'PYASSET'
import json, sys
release = json.load(open(sys.argv[1]))
asset = next((a for a in release.get('assets', []) if a.get('name') == sys.argv[2]), None)
if asset is None or not isinstance(asset.get('id'), int):
    raise SystemExit('Requested asset is missing from the GitHub release: ' + sys.argv[2])
print('https://api.github.com/repos/' + sys.argv[3] + '/releases/assets/' + str(asset['id']))
PYASSET
        )
        github_curl -H 'Accept: application/octet-stream' -o "$2" "$asset_api"
    else
        github_curl -o "$2" "https://github.com/$repo/releases/download/v$version/$1"
    fi
}

version="${version#v}"
if [ "$version" != latest ]; then
    valid_version "$version" || { echo 'ERROR: invalid version' >&2; exit 1; }
fi
if [ -n "$archive_path" ]; then
    cp "$archive_path" "$temp_dir/$archive"
    if [ -f "$archive_path.sha256" ]; then
        cp "$archive_path.sha256" "$temp_dir/$archive.sha256"
    fi
else
    requested="$version"
    if [ -n "$token" ]; then
        command -v python3 >/dev/null 2>&1 || { echo 'Python 3 is required for authenticated GitHub asset downloads.' >&2; exit 1; }
        endpoint="tags/v$version"
        if [ "$version" = latest ]; then
            endpoint=latest
        fi
        github_curl -H 'Accept: application/vnd.github+json' -o "$metadata" "https://api.github.com/repos/$repo/releases/$endpoint"
        resolved="$(python3 - "$metadata" "$requested" <<'PYTAG'
import json
import sys

with open(sys.argv[1]) as source:
    release = json.load(source)
requested = sys.argv[2]
tag = release.get("tag_name", "")
if release.get("draft") or (requested == "latest" and release.get("prerelease")):
    raise SystemExit("ERROR: unexpected release channel")
if not tag.startswith("v") or (requested != "latest" and tag != "v" + requested):
    raise SystemExit("ERROR: GitHub returned an unexpected release tag")
print(tag[1:])
PYTAG
)"
        version="$resolved"
    elif [ "$version" = latest ]; then
        url="$(github_curl --output /dev/null --write-out '%{url_effective}' "https://github.com/$repo/releases/latest")"
        version="${url#"https://github.com/$repo/releases/tag/v"}"
    fi
    valid_version "$version" || { echo 'ERROR: could not resolve the release version' >&2; exit 1; }
    if [ "$requested" = latest ]; then
        case "$version" in *-*) echo 'ERROR: expected a stable release' >&2; exit 1 ;; esac
    fi
    if [ "$updating" -eq 1 ]; then
        [ -x "$destination" ] || { echo "ERROR: no voxray installation at $destination" >&2; exit 1; }
        current="$(VOXRAY_HOME="$temp_dir/probe" "$destination" -V)"
        if [ "$current" = "voxray $version" ]; then
            printf 'Already up to date: %s\n' "$current"
            exit 0
        fi
    fi
    download "$archive" "$temp_dir/$archive"
    download "$archive.sha256" "$temp_dir/$archive.sha256"
fi
if [ -f "$temp_dir/$archive.sha256" ]; then
    expected="$(awk 'NR == 1 { print $1 }' "$temp_dir/$archive.sha256")"
    actual="$(shasum -a 256 "$temp_dir/$archive" | awk '{ print $1 }')"
    [ "$actual" = "$expected" ] || { echo "ERROR: archive checksum mismatch" >&2; exit 1; }
fi

tar -xzf "$temp_dir/$archive" -C "$temp_dir" voxray
[ -f "$temp_dir/voxray" ] && [ ! -L "$temp_dir/voxray" ] && [ -x "$temp_dir/voxray" ] ||
    { echo "ERROR: archive does not contain a regular executable voxray" >&2; exit 1; }
candidate="$(VOXRAY_HOME="$temp_dir/probe" "$temp_dir/voxray" -V)"
case "$candidate" in
    'voxray '?*) ;;
    *) echo 'ERROR: invalid voxray version output' >&2; exit 1 ;;
esac
if [ "$version" != latest ] && [ "$candidate" != "voxray $version" ]; then
    echo "ERROR: archive does not contain voxray $version" >&2
    exit 1
fi

umask 077
mkdir -p "$install_dir/bin"
temporary="$(mktemp "$(dirname "$destination")/.voxray-install.XXXXXX")"
cp "$temp_dir/voxray" "$temporary"
chmod 0755 "$temporary"
marker="$install_dir/.voxray-install"
[ ! -L "$marker" ] || { echo "ERROR: expected a regular marker at $marker" >&2; exit 1; }
if [ ! -e "$marker" ]; then
    (set -C; : > "$marker") || [ -f "$marker" ]
fi
[ -f "$marker" ] || { echo "ERROR: expected a regular marker at $marker" >&2; exit 1; }
[ ! -d "$destination" ] || { echo "ERROR: executable path is a directory" >&2; exit 1; }

if [ "$updating" -eq 0 ] && [ -n "${GH_INSTALLER_TOKEN:-}" ]; then
    [ ! -d "$token_file" ] || { echo "ERROR: token path is a directory" >&2; exit 1; }
    pending_token="$(mktemp "$token_file.XXXXXX")"
    printf '%s\n' "$GH_INSTALLER_TOKEN" > "$pending_token"
    mv -f "$pending_token" "$token_file"
    pending_token=
fi

if [ "$update_path" -eq 1 ]; then
    case "${SHELL:-}" in */bash) profile="$HOME/.bashrc" ;; *) profile="$HOME/.zshrc" ;; esac
    if [ "$install_dir" = "$HOME/.toolbelt/voxray" ]; then
        line='export PATH="$HOME/.toolbelt/voxray/bin:$PATH"'
    elif [ "$install_dir" = "$HOME/.voxray" ]; then
        line='export PATH="$HOME/.voxray/bin:$PATH"'
    else
        escaped=$(printf '%s' "$install_dir" | sed 's/[\\"$`]/\\&/g')
        line="export PATH=\"$escaped/bin:\$PATH\""
    fi
    touch "$profile"
    grep -Fqx "$line" "$profile" || printf '\n# x-cli-voxray\n%s\n' "$line" >> "$profile"
fi

mv -f "$temporary" "$destination"
temporary=
printf 'Installed %s at %s\n' "$candidate" "$destination"
