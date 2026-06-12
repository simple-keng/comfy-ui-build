#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "${SCRIPT_DIR}/common.sh"

print_usage() {
  cat <<'EOF'
用法：
  bash scripts/ensure_docker.sh

说明：
  检查 Docker 和 Docker Compose v2。
  如果 Linux 上缺少 Docker，会尝试使用 Docker 官方安装脚本安装。
  如果 macOS 上缺少 Docker，会尝试通过 Homebrew 安装 Docker Desktop。
  如果 Windows 上缺少 Docker，会尝试通过 winget 或 choco 安装 Docker Desktop。
EOF
}

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
  print_usage
  exit 0
fi

run_as_root() {
  if [ "$(id -u)" -eq 0 ]; then
    "$@"
  elif command -v sudo >/dev/null 2>&1; then
    sudo "$@"
  else
    fail "需要 root 权限或 sudo 才能安装 Docker。"
  fi
}

has_docker_cli() {
  command -v docker >/dev/null 2>&1
}

has_compose_v2() {
  has_docker_cli && docker compose version >/dev/null 2>&1
}

docker_daemon_ready() {
  has_docker_cli && docker info >/dev/null 2>&1
}

try_start_docker() {
  case "$(detect_host_os)" in
    linux|wsl)
      if command -v systemctl >/dev/null 2>&1; then
        run_as_root systemctl enable --now docker || true
      elif command -v service >/dev/null 2>&1; then
        run_as_root service docker start || true
      fi
      ;;
    macos)
      open -a Docker >/dev/null 2>&1 || true
      ;;
    windows)
      powershell.exe -NoProfile -Command "Start-Process 'Docker Desktop' -ErrorAction SilentlyContinue" >/dev/null 2>&1 || true
      ;;
  esac
}

wait_for_docker() {
  local waited=0
  local timeout="${1:-120}"

  while [ "${waited}" -lt "${timeout}" ]; do
    if docker_daemon_ready; then
      return 0
    fi
    sleep 2
    waited=$((waited + 2))
  done

  return 1
}

install_docker_linux() {
  echo "未检测到 Docker，开始安装 Docker Engine..."

  if ! command -v curl >/dev/null 2>&1; then
    if command -v apt-get >/dev/null 2>&1; then
      run_as_root apt-get update
      run_as_root apt-get install -y curl ca-certificates
    elif command -v dnf >/dev/null 2>&1; then
      run_as_root dnf install -y curl ca-certificates
    elif command -v yum >/dev/null 2>&1; then
      run_as_root yum install -y curl ca-certificates
    elif command -v pacman >/dev/null 2>&1; then
      run_as_root pacman -Sy --noconfirm curl ca-certificates
    else
      fail "未检测到 curl，也无法识别包管理器，请先手动安装 curl。"
    fi
  fi

  curl -fsSL https://get.docker.com -o /tmp/get-docker.sh
  run_as_root sh /tmp/get-docker.sh
  rm -f /tmp/get-docker.sh

  try_start_docker

  if getent group docker >/dev/null 2>&1 && [ -n "${USER:-}" ] && [ "${USER}" != "root" ]; then
    run_as_root usermod -aG docker "${USER}" || true
    echo "已把当前用户加入 docker 组。首次安装后可能需要重新登录，或执行：newgrp docker"
  fi
}

install_docker_macos() {
  echo "未检测到 Docker，开始安装 Docker Desktop..."

  if command -v brew >/dev/null 2>&1; then
    brew install --cask docker
    open -a Docker >/dev/null 2>&1 || true
  else
    fail "macOS 需要 Docker Desktop。未检测到 Homebrew，请先安装 Docker Desktop：https://www.docker.com/products/docker-desktop/"
  fi
}

install_docker() {
  case "$(detect_host_os)" in
    linux|wsl)
      install_docker_linux
      ;;
    macos)
      install_docker_macos
      ;;
    windows)
      install_docker_windows
      ;;
    *)
      fail "当前系统暂不支持自动安装 Docker，请先手动安装 Docker 和 Docker Compose v2。"
      ;;
  esac
}

install_docker_windows() {
  echo "未检测到 Docker，开始安装 Docker Desktop..."

  if command -v winget >/dev/null 2>&1; then
    winget install --id Docker.DockerDesktop -e --accept-package-agreements --accept-source-agreements
    try_start_docker
  elif command -v winget.exe >/dev/null 2>&1; then
    winget.exe install --id Docker.DockerDesktop -e --accept-package-agreements --accept-source-agreements
    try_start_docker
  elif command -v choco >/dev/null 2>&1; then
    choco install docker-desktop -y
    try_start_docker
  elif command -v choco.exe >/dev/null 2>&1; then
    choco.exe install docker-desktop -y
    try_start_docker
  else
    fail "Windows 需要 Docker Desktop。未检测到 winget 或 choco，请先安装 Docker Desktop：https://docs.docker.com/desktop/setup/install/windows-install/"
  fi
}

if ! has_docker_cli; then
  install_docker
fi

if ! has_compose_v2; then
  fail "Docker 已安装，但未检测到 Docker Compose v2。请确认 docker compose version 可用。"
fi

if ! docker_daemon_ready; then
  echo "Docker daemon 未就绪，尝试启动 Docker..."
  try_start_docker
  wait_for_docker 120 || {
    if has_docker_cli && command -v sudo >/dev/null 2>&1 && sudo docker info >/dev/null 2>&1; then
      fail "Docker 需要 sudo 权限。请执行 newgrp docker 或重新登录后再运行 comfy。"
    fi
    fail "Docker 未启动，或当前用户没有 docker 权限。"
  }
fi

echo "Docker 环境检查通过。"
