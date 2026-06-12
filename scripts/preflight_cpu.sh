#!/usr/bin/env bash
set -e

fail() {
  echo "错误：$1" >&2
  exit 1
}

echo "检查 Docker..."
docker --version >/dev/null 2>&1 || fail "Docker 未安装或 docker 命令不可用。"
docker info >/dev/null 2>&1 || fail "Docker 未启动，或当前用户没有 docker 权限。"

echo "CPU 预检通过。"
