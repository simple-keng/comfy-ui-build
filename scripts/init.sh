#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
. "${SCRIPT_DIR}/common.sh"

print_usage() {
  cat <<'EOF'
用法：
  ./comfy init
  ./comfy init --tag rocm
  ./comfy init --tag cuda --data-dir /data/comfyui

说明：
  安装或检查 Docker 环境，并创建 ComfyUI 宿主机持久化目录。
  如果传入 --tag，会额外执行对应后端的 preflight 检查。

EOF
  print_common_usage optional
}

parse_runtime_args optional "$@"

bash "${SCRIPT_DIR}/ensure_docker.sh"
bash "${SCRIPT_DIR}/init_dirs.sh" --data-dir "${COMFYUI_DATA_DIR}"

if [ -n "${COMFYUI_TAG}" ]; then
  select_compose_file
  bash "${PREFLIGHT}"
fi

echo "ComfyUI 初始化完成。"
echo "数据目录：${COMFYUI_DATA_DIR}"
