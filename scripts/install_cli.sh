#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
TARGET_DIR="${COMFY_CLI_DIR:-${HOME}/.local/bin}"
TARGET_PATH="${TARGET_DIR}/comfy"

mkdir -p "${TARGET_DIR}"
ln -sf "${PROJECT_DIR}/comfy" "${TARGET_PATH}"

cat <<EOF
已安装 comfy 命令：
  ${TARGET_PATH} -> ${PROJECT_DIR}/comfy

如果当前 shell 还不能直接执行 comfy，请把下面这行加入 ~/.bashrc 或 ~/.zshrc：
  export PATH="\$HOME/.local/bin:\$PATH"

然后执行：
  comfy --tag rocm
EOF
