#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
. "${SCRIPT_DIR}/common.sh"

print_usage() {
  cat <<'EOF'
用法：
  bash scripts/logs.sh --tag rocm
  bash scripts/logs.sh --tag cuda

说明：
  根据 --tag 查看对应 ComfyUI 容器日志。

EOF
  print_common_usage
}

parse_runtime_args required "$@"
select_compose_file

cd "${PROJECT_DIR}"
run_compose_file "${COMPOSE_FILE}" logs -f comfyui
