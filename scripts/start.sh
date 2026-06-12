#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
. "${SCRIPT_DIR}/common.sh"

print_usage() {
  cat <<'EOF'
用法：
  bash scripts/start.sh --tag rocm
  bash scripts/start.sh --tag cuda --data-dir /data/comfyui --port 8188
  bash scripts/start.sh --tag cpu --commit <commit-or-tag>

说明：
  --tag 必填，脚本不会自动猜测显卡类型。

EOF
  print_common_usage
}

parse_runtime_args required "$@"
select_compose_file

bash "${SCRIPT_DIR}/ensure_docker.sh"
bash "${SCRIPT_DIR}/init_dirs.sh" --data-dir "${COMFYUI_DATA_DIR}"
bash "${PREFLIGHT}"

cd "${PROJECT_DIR}"
run_compose_file "${COMPOSE_FILE}" up -d

echo "ComfyUI 已启动：http://localhost:${COMFYUI_PORT:-8188}"
echo "数据目录：${COMFYUI_DATA_DIR}"
