#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
. "${SCRIPT_DIR}/common.sh"

COMFYUI_TAG=""
COMFYUI_DATA_DIR="${COMFYUI_DATA_DIR:-$(default_data_dir)}"
FORCE=0
CLEAN_ALL=0
STOP_CONTAINERS=1

print_usage() {
  local default_dir
  default_dir="$(default_data_dir)"

  cat <<'EOF'
用法：
  ./comfy clean
  ./comfy clean --force
  ./comfy clean --tag rocm --data-dir /data/comfyui --force
  ./comfy clean --all --force

说明：
  默认清理 input、output、user，也就是输入、产出物和用户配置。
  默认保留 models 和 custom_nodes。
  使用 --all 会同时清理 models 和 custom_nodes。

参数：
  --tag cuda|rocm|cpu       可选。清理前先停止指定后端容器。
EOF

  cat <<EOF
  --data-dir PATH           可选。宿主机持久化目录，默认 ${default_dir}。
EOF

  cat <<'EOF'
  --force                   跳过确认直接清理。
  --all                     同时清理 models 和 custom_nodes。
  --no-stop                 清理前不尝试停止容器。
  -h, --help                显示帮助。
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --tag|-t)
      require_value "$1" "${2:-}"
      COMFYUI_TAG="$2"
      case "${COMFYUI_TAG}" in
        cuda|rocm|cpu)
          ;;
        *)
          fail "--tag=${COMFYUI_TAG} 不合法，必须是 cuda、rocm 或 cpu。"
          ;;
      esac
      shift 2
      ;;
    --data-dir)
      require_value "$1" "${2:-}"
      COMFYUI_DATA_DIR="$2"
      shift 2
      ;;
    --force|-f|--yes|-y)
      FORCE=1
      shift
      ;;
    --all)
      CLEAN_ALL=1
      shift
      ;;
    --no-stop)
      STOP_CONTAINERS=0
      shift
      ;;
    -h|--help)
      print_usage
      exit 0
      ;;
    *)
      fail "未知参数：$1"
      ;;
  esac
done

[ "${COMFYUI_DATA_DIR}" != "/" ] || fail "--data-dir 不能是根目录 /。"

safe_dir() {
  local dir="$1"
  [ -n "${dir}" ] || fail "清理目录不能为空。"
  [ "${dir}" != "/" ] || fail "拒绝清理根目录 /。"
}

delete_contents() {
  local dir="$1"
  safe_dir "${dir}"

  mkdir -p "${dir}"
  find "${dir}" -mindepth 1 -maxdepth 1 -exec rm -rf {} +
}

confirm_clean() {
  local targets=("$@")

  echo "即将清理以下宿主机目录内容："
  printf '  %s\n' "${targets[@]}"

  if [ "${FORCE}" -eq 1 ]; then
    return 0
  fi

  if [ ! -t 0 ]; then
    fail "非交互环境清理必须显式传入 --force。"
  fi

  echo
  read -r -p "确认清理请键入 DELETE： " answer
  [ "${answer}" = "DELETE" ] || fail "已取消清理。"
}

TARGETS=(
  "${COMFYUI_DATA_DIR}/input"
  "${COMFYUI_DATA_DIR}/output"
  "${COMFYUI_DATA_DIR}/user"
)

if [ "${CLEAN_ALL}" -eq 1 ]; then
  TARGETS=(
    "${COMFYUI_DATA_DIR}/models"
    "${COMFYUI_DATA_DIR}/custom_nodes"
    "${TARGETS[@]}"
  )
fi

confirm_clean "${TARGETS[@]}"

if [ "${STOP_CONTAINERS}" -eq 1 ] && command -v docker >/dev/null 2>&1; then
  if [ -n "${COMFYUI_TAG}" ]; then
    bash "${SCRIPT_DIR}/stop.sh" --tag "${COMFYUI_TAG}" --data-dir "${COMFYUI_DATA_DIR}" || true
  else
    bash "${SCRIPT_DIR}/stop.sh" --data-dir "${COMFYUI_DATA_DIR}" || true
  fi
fi

for target in "${TARGETS[@]}"; do
  delete_contents "${target}"
done

bash "${SCRIPT_DIR}/init_dirs.sh" --data-dir "${COMFYUI_DATA_DIR}"

echo "清理完成。"
echo "数据目录：${COMFYUI_DATA_DIR}"
