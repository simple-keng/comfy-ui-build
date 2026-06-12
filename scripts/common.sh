#!/usr/bin/env bash
set -e

fail() {
  echo "错误：$1" >&2
  exit 1
}

require_value() {
  local flag="$1"
  local value="${2:-}"

  [ -n "${value}" ] || fail "${flag} 需要一个值。"
}

detect_host_os() {
  case "$(uname -s)" in
    Linux)
      if grep -qi microsoft /proc/version 2>/dev/null; then
        echo "wsl"
      else
        echo "linux"
      fi
      ;;
    Darwin)
      echo "macos"
      ;;
    MINGW*|MSYS*|CYGWIN*)
      echo "windows"
      ;;
    *)
      echo "unknown"
      ;;
  esac
}

default_data_dir() {
  case "$(detect_host_os)" in
    linux|wsl)
      echo "/data/comfyui"
      ;;
    macos)
      echo "${HOME}/comfyui-data"
      ;;
    windows)
      if command -v cygpath >/dev/null 2>&1; then
        echo "$(cygpath -m "${HOME}")/comfyui-data"
      else
        echo "${HOME}/comfyui-data"
      fi
      ;;
    *)
      echo "${HOME:-/tmp}/comfyui-data"
      ;;
  esac
}

print_common_usage() {
  local tag_mode="${1:-required}"
  local tag_desc="必填。选择启动后端。"
  local default_dir
  default_dir="$(default_data_dir)"

  if [ "${tag_mode}" = "optional" ]; then
    tag_desc="可选。选择后端。"
  fi

  cat <<EOF
通用参数：
  --tag cuda|rocm|cpu       ${tag_desc}
  --data-dir PATH           可选。宿主机持久化目录，默认 ${default_dir}。
  --port PORT               可选。宿主机端口，默认 8188。
  --commit REF              可选。固定 ComfyUI commit / tag / branch。
  -h, --help                显示帮助。
EOF
}

parse_runtime_args() {
  local tag_required="${1:-required}"
  shift || true

  COMFYUI_TAG=""
  COMFYUI_DATA_DIR="${COMFYUI_DATA_DIR:-$(default_data_dir)}"
  COMFYUI_PORT="${COMFYUI_PORT:-8188}"
  COMFYUI_COMMIT="${COMFYUI_COMMIT:-}"

  while [ "$#" -gt 0 ]; do
    case "$1" in
      --tag|-t)
        require_value "$1" "${2:-}"
        COMFYUI_TAG="$2"
        shift 2
        ;;
      --data-dir)
        require_value "$1" "${2:-}"
        COMFYUI_DATA_DIR="$2"
        shift 2
        ;;
      --port)
        require_value "$1" "${2:-}"
        COMFYUI_PORT="$2"
        shift 2
        ;;
      --commit)
        require_value "$1" "${2:-}"
        COMFYUI_COMMIT="$2"
        shift 2
        ;;
      -h|--help)
        if declare -F print_usage >/dev/null 2>&1; then
          print_usage
        else
          print_common_usage
        fi
        exit 0
        ;;
      *)
        fail "未知参数：$1"
        ;;
    esac
  done

  if [ "${tag_required}" = "required" ] && [ -z "${COMFYUI_TAG}" ]; then
    fail "必须通过 --tag 显式指定后端：cuda、rocm 或 cpu。"
  fi

  if [ -n "${COMFYUI_TAG}" ]; then
    case "${COMFYUI_TAG}" in
      cuda|rocm|cpu)
        ;;
      *)
        fail "--tag=${COMFYUI_TAG} 不合法，必须是 cuda、rocm 或 cpu。"
        ;;
    esac
  fi

  [ "${COMFYUI_DATA_DIR}" != "/" ] || fail "--data-dir 不能是根目录 /。"
}

select_compose_file() {
  case "${COMFYUI_TAG}" in
    cuda)
      PREFLIGHT="${SCRIPT_DIR}/preflight_cuda.sh"
      COMPOSE_FILE="${PROJECT_DIR}/docker-compose.cuda.yml"
      ;;
    rocm)
      PREFLIGHT="${SCRIPT_DIR}/preflight_rocm.sh"
      COMPOSE_FILE="${PROJECT_DIR}/docker-compose.rocm.yml"
      ;;
    cpu)
      PREFLIGHT="${SCRIPT_DIR}/preflight_cpu.sh"
      COMPOSE_FILE="${PROJECT_DIR}/docker-compose.cpu.yml"
      ;;
    *)
      fail "必须通过 --tag 显式指定后端：cuda、rocm 或 cpu。"
      ;;
  esac
}

run_compose_file() {
  local compose_file="$1"
  shift

  COMFYUI_DATA_DIR="${COMFYUI_DATA_DIR}" \
  COMFYUI_PORT="${COMFYUI_PORT}" \
  COMFYUI_COMMIT="${COMFYUI_COMMIT}" \
  docker compose -f "${compose_file}" "$@"
}
