#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
. "${SCRIPT_DIR}/common.sh"

print_usage() {
  local default_dir
  default_dir="$(default_data_dir)"

  cat <<'EOF'
用法：
  bash scripts/init_dirs.sh [--data-dir PATH]
EOF

  cat <<EOF

说明：
  创建 ComfyUI 宿主机持久化目录。当前系统默认目录是 ${default_dir}。

参数：
  --data-dir PATH           可选。宿主机持久化目录，默认 ${default_dir}。
  -h, --help                显示帮助。
EOF
}

parse_runtime_args optional "$@"

mkdir -p \
  "${COMFYUI_DATA_DIR}/models" \
  "${COMFYUI_DATA_DIR}/custom_nodes" \
  "${COMFYUI_DATA_DIR}/input" \
  "${COMFYUI_DATA_DIR}/output" \
  "${COMFYUI_DATA_DIR}/user"

echo "ComfyUI 数据目录已准备完成：${COMFYUI_DATA_DIR}"
