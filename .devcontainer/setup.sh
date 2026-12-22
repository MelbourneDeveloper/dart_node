#!/usr/bin/env bash
# Shared Linux bootstrap for the devcontainer and cloud sessions.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
# shellcheck source=.devcontainer/toolchain.env
source ./toolchain.env

readonly toolchain_dir=/opt/dart-node
readonly bin_dir=/usr/local/bin
readonly dart_dir="$toolchain_dir/dart-$DART_VERSION"
readonly node_dir="$toolchain_dir/node-$NODE_VERSION"
readonly npm_tools_dir="$toolchain_dir/npm-$NPM_VERSION-cspell-$CSPELL_VERSION"
readonly profile_path=/etc/profile.d/dart-node.sh
readonly profile="case \"\$PATH\" in \"$bin_dir:\$HOME/.pub-cache/bin:\"*) ;; *) export PATH=\"$bin_dir:\$HOME/.pub-cache/bin:\$PATH\" ;; esac"
export PATH="$bin_dir:$HOME/.pub-cache/bin:$PATH"
root=()
if (( EUID != 0 )); then root=(sudo); fi

install_packages() {
  local package missing=()
  for package in bc build-essential ca-certificates curl git jq lsof make python3 unzip xz-utils; do
    if [[ "$(dpkg-query -W -f='${db:Status-Status}' "$package" 2>/dev/null)" != installed ]]; then
      missing+=("$package")
    fi
  done
  if (( ${#missing[@]} )); then
    "${root[@]}" apt-get update -qq
    "${root[@]}" env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${missing[@]}"
  fi
}

install_dart() {
  local archive="dartsdk-linux-$arch-release.zip"
  local base="https://storage.googleapis.com/dart-archive/channels/stable/release/$DART_VERSION/sdk"
  if [[ ! -x "$dart_dir/dart-sdk/bin/dart" ]]; then
    curl -fsSL --retry 3 "$base/$archive" -o "$archive"
    curl -fsSL --retry 3 "$base/$archive.sha256sum" | sha256sum --check --quiet
    unzip -q "$archive"
    "${root[@]}" mkdir -p "$dart_dir"
    "${root[@]}" mv dart-sdk "$dart_dir/"
  fi
  "${root[@]}" ln -sfn "$dart_dir/dart-sdk" "$toolchain_dir/dart-sdk"
  "${root[@]}" ln -sfn "$dart_dir/dart-sdk/bin/dart" "$bin_dir/dart"
}

install_node() {
  local archive="node-v$NODE_VERSION-linux-$arch.tar.xz"
  local base="https://nodejs.org/dist/v$NODE_VERSION"
  if [[ ! -x "$node_dir/bin/node" ]]; then
    curl -fsSL --retry 3 "$base/$archive" -o "$archive"
    curl -fsSL --retry 3 "$base/SHASUMS256.txt" |
      awk -v archive="$archive" '$2 == archive' | sha256sum --check --quiet
    "${root[@]}" mkdir -p "$node_dir"
    "${root[@]}" tar -xJf "$archive" -C "$node_dir" --strip-components=1 --no-same-owner
  fi
  "${root[@]}" ln -sfn "$node_dir/bin/node" "$bin_dir/node"
  if [[ ! -x "$npm_tools_dir/bin/npm" || ! -x "$npm_tools_dir/bin/cspell" ]]; then
    "${root[@]}" env PATH="$PATH" "$node_dir/bin/npm" install --global --prefix "$npm_tools_dir" \
      "npm@$NPM_VERSION" "cspell@$CSPELL_VERSION"
  fi
  local tool
  for tool in npm npx cspell; do "${root[@]}" ln -sfn "$npm_tools_dir/bin/$tool" "$bin_dir/$tool"; done
}

install_system() {
  case "$(uname -m)" in
    x86_64) arch=x64 ;;
    aarch64|arm64) arch=arm64 ;;
    *) printf 'Unsupported architecture: %s\n' "$(uname -m)" >&2; return 1 ;;
  esac
  install_packages
  scratch=$(mktemp -d)
  trap 'rm -rf "$scratch"' EXIT
  cd "$scratch"
  install_dart
  install_node
  printf '%s\n' "$profile" | "${root[@]}" tee "$profile_path" >/dev/null
}

persist_cloud_path() {
  local login_file="$HOME/.profile" file
  local hook=". $profile_path"
  for file in "$HOME/.bash_profile" "$HOME/.bash_login"; do
    if [[ -r "$file" ]]; then
      login_file="$file"
      break
    fi
  done
  for file in "$login_file" "$HOME/.bashrc"; do
    if ! grep -Fqx "$hook" "$file" 2>/dev/null; then printf '\n%s\n' "$hook" >> "$file"; fi
  done
  if [[ -n "${CLAUDE_ENV_FILE:-}" ]] && ! grep -Fqx "$hook" "$CLAUDE_ENV_FILE" 2>/dev/null; then
    printf '\n%s\n' "$hook" >> "$CLAUDE_ENV_FILE"
  fi
}

case "${1:-}" in
  --system-only) install_system ;;
  --user-only) dart pub global activate coverage "$COVERAGE_VERSION" ;;
  "")
    install_system
    dart pub global activate coverage "$COVERAGE_VERSION"
    persist_cloud_path
    ;;
  *) printf 'Unknown setup option: %s\n' "$1" >&2; exit 2 ;;
esac
