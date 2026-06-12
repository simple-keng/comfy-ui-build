#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
. "${SCRIPT_DIR}/common.sh"

print_usage() {
  cat <<'EOF'
用法：
  bash scripts/stop.sh --tag rocm
  bash scripts/stop.sh

说明：
  指定 --tag 时只停止对应后端。
  不指定 --tag 时依次尝试停止 cuda、rocm、cpu 三套 Compose 配置。

EOF
  print_common_usage optional
}

cd "${PROJECT_DIR}"

parse_runtime_args optional "$@"

if [ -n "${COMFYUI_TAG}" ]; then
  select_compose_file
  run_compose_file "${COMPOSE_FILE}" down
else
  echo "未指定 --tag，尝试停止所有 ComfyUI compose 配置。"
  run_compose_file "${PROJECT_DIR}/docker-compose.cuda.yml" down || true
  run_compose_file "${PROJECT_DIR}/docker-compose.rocm.yml" down || true
  run_compose_file "${PROJECT_DIR}/docker-compose.cpu.yml" down || true
fi

echo "ComfyUI 已停止。"
