#!/usr/bin/env bash
set -e

fail() {
  echo "错误：$1" >&2
  exit 1
}

warn() {
  echo "警告：$1" >&2
}

echo "检查 Docker..."
docker --version >/dev/null 2>&1 || fail "Docker 未安装或 docker 命令不可用。"
docker info >/dev/null 2>&1 || fail "Docker 未启动，或当前用户没有 docker 权限。"

case "$(uname -s)" in
  Linux)
    if grep -qi microsoft /proc/version 2>/dev/null; then
      fail "ROCm Docker 后端当前只支持 Linux 宿主机，不支持 Windows WSL2。"
    fi
    ;;
  *)
    fail "ROCm Docker 后端当前只支持 Linux 宿主机。macOS 和原生 Windows 不支持 /dev/kfd、/dev/dri 这套 ROCm 设备挂载。"
    ;;
esac

echo "检查 AMD GPU..."
command -v lspci >/dev/null 2>&1 || fail "lspci 不可用，无法检测 AMD GPU。请安装 pciutils 后重试。"
lspci | grep -Ei "(VGA|3D|Display).*?(AMD|Advanced Micro Devices|ATI)" >/dev/null 2>&1 || fail "未检测到 AMD GPU。"

echo "检查 ROCm 设备..."
[ -e /dev/kfd ] || fail "/dev/kfd 不存在，ROCm 环境不可用。"
[ -e /dev/dri ] || fail "/dev/dri 不存在，ROCm 环境不可用。"

echo "检查 rocm-smi..."
if command -v rocm-smi >/dev/null 2>&1; then
  rocm-smi >/dev/null 2>&1 || warn "rocm-smi 命令存在但执行失败，请确认宿主机 ROCm 状态。"
else
  warn "宿主机没有 rocm-smi，跳过该项；这不会阻止 Docker ROCm 测试继续执行。"
fi

echo "检查 ROCm PyTorch 容器..."
docker run --rm \
  --device=/dev/kfd \
  --device=/dev/dri \
  --group-add video \
  --group-add render \
  --security-opt seccomp=unconfined \
  --ipc=host \
  rocm/pytorch:latest \
  python -c "import torch; print(torch.__version__); print(torch.version.hip); print(torch.cuda.is_available()); print(torch.cuda.get_device_name(0) if torch.cuda.is_available() else 'none')" >/dev/null 2>&1 || fail "ROCm 环境不可用，或当前用户没有 docker 权限。请检查 AMD GPU、/dev/kfd、/dev/dri、ROCm Runtime 和 Docker 权限。"

echo "ROCm 预检通过。"
