#!/usr/bin/env bash
set -e

fail() {
  echo "错误：$1" >&2
  exit 1
}

echo "检查 Docker..."
docker --version >/dev/null 2>&1 || fail "Docker 未安装或 docker 命令不可用。"
docker info >/dev/null 2>&1 || fail "Docker 未启动，或当前用户没有 docker 权限。"

case "$(uname -s)" in
  Darwin)
    fail "CUDA Docker 后端不支持 macOS。请在 Linux，或 Windows + WSL2 + NVIDIA GPU 环境中使用。"
    ;;
esac

echo "检查 NVIDIA Driver..."
command -v nvidia-smi >/dev/null 2>&1 || fail "未安装 NVIDIA Driver，或 nvidia-smi 不可用。"
nvidia-smi >/dev/null 2>&1 || fail "NVIDIA Driver 不可用，请先在宿主机安装并确认 nvidia-smi 正常。"

echo "检查 NVIDIA Container Toolkit..."
docker run --rm --gpus all nvidia/cuda:12.4.1-base-ubuntu22.04 nvidia-smi >/dev/null 2>&1 || fail "CUDA 容器无法访问 GPU。请检查 NVIDIA Container Toolkit 是否安装，Docker 是否启动，以及当前用户是否有 docker 权限。"

echo "CUDA 预检通过。"
