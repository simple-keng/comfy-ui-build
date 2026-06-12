#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
. "${SCRIPT_DIR}/common.sh"

print_usage() {
  cat <<'EOF'
用法：
  bash scripts/rebuild.sh --tag rocm
  bash scripts/rebuild.sh --tag cuda --data-dir /data/comfyui --port 8188 --commit <commit-or-tag>

说明：
  根据 --tag 选择对应 Compose 文件，无缓存重建镜像并启动。

EOF
  print_common_usage
}

parse_runtime_args required "$@"
select_compose_file

bash "${SCRIPT_DIR}/ensure_docker.sh"
bash "${SCRIPT_DIR}/init_dirs.sh" --data-dir "${COMFYUI_DATA_DIR}"

cd "${PROJECT_DIR}"
run_compose_file "${COMPOSE_FILE}" build --no-cache
run_compose_file "${COMPOSE_FILE}" up -d

echo "ComfyUI 已重建并启动。"
echo "数据目录：${COMFYUI_DATA_DIR}"
