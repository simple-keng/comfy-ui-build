# ComfyUI Docker uv 部署项目

这是一个单机单容器的 ComfyUI Docker 部署项目。ComfyUI 源码在镜像构建时从官方仓库拉取：

```bash
https://github.com/Comfy-Org/ComfyUI.git
```

项目不依赖 `.env` 文件。后端类型通过脚本参数 `--tag` 显式选择：

- `--tag cuda`：NVIDIA GPU / CUDA。
- `--tag rocm`：AMD GPU / ROCm。
- `--tag cpu`：无 GPU 或只做部署验证。

这里的 `--tag` 是本项目脚本的后端选择参数，不是 Docker 镜像 tag。

AMD Radeon RX 7900 XT 应该使用：

```bash
./comfy --tag rocm
```

## 为什么使用 Docker + uv

Docker 负责隔离系统依赖、运行库和启动方式，避免直接污染宿主机环境。`uv` 负责管理 Python 3.12 和虚拟环境，并使用 `uv pip` 安装 ComfyUI 的 `requirements.txt`，不使用 conda，也不把依赖安装到系统 Python。

## 为什么手动选择 --tag

GPU 环境不能靠脚本猜测。CUDA 和 ROCm 的基础镜像、设备挂载、运行参数完全不同，自动猜测容易启动到错误方案。项目要求用户启动时显式设置：

```bash
./comfy --tag cuda
./comfy --tag rocm
./comfy --tag cpu
```

`--tag` 不允许为空，也不允许使用其他值。

## 目录结构

```text
.
├── .python-version
├── Dockerfile.cuda
├── Dockerfile.rocm
├── Dockerfile.cpu
├── docker-compose.cuda.yml
├── docker-compose.rocm.yml
├── docker-compose.cpu.yml
├── comfy
├── comfy.ps1
├── scripts/
│   ├── common.sh
│   ├── install_cli.sh
│   ├── ensure_docker.sh
│   ├── init.sh
│   ├── init_dirs.sh
│   ├── clean.sh
│   ├── preflight_cuda.sh
│   ├── preflight_rocm.sh
│   ├── preflight_cpu.sh
│   ├── start.sh
│   ├── stop.sh
│   ├── rebuild.sh
│   └── logs.sh
└── README.md
```

## 启动参数

通用参数：

```text
--tag cuda|rocm|cpu       必填，选择后端。
--data-dir PATH           可选，宿主机持久化目录。
--port PORT               可选，宿主机端口，默认 8188。
--commit REF              可选，固定 ComfyUI commit / tag / branch。
```

默认数据目录：

```text
Linux / WSL2:      /data/comfyui
macOS / Windows:  ~/comfyui-data
```

## 平台支持

| 系统 | cpu | cuda | rocm | 说明 |
| --- | --- | --- | --- | --- |
| Linux | 支持 | 支持，需要 NVIDIA Driver + NVIDIA Container Toolkit | 支持，需要 ROCm、`/dev/kfd`、`/dev/dri` | 推荐生产环境 |
| Windows | 支持，推荐 WSL2 | 支持 NVIDIA GPU，但要求 Docker Desktop WSL2 backend | 不支持当前 ROCm compose 方案 | 推荐在 WSL2 里运行 `./comfy` |
| macOS | 支持 CPU | 不支持 | 不支持 | Docker Desktop for Mac 可跑 CPU，但不能用 CUDA/ROCm GPU 后端 |

Windows 原生 PowerShell 可以用：

```powershell
.\comfy.ps1 --tag cpu
```

Windows 更推荐在 WSL2 Ubuntu 里运行：

```bash
./comfy --tag cpu
./comfy --tag cuda
```

## 首次启动

进入项目目录：

```bash
cd /Users/user/PycharmProjects/comfy-ui-build
```

最快启动方式：

```bash
./comfy --tag rocm
```

这条命令会依次执行：

1. 检查 Docker 和 Docker Compose v2。
2. 如果缺少 Docker，尝试安装 Docker。
3. 创建宿主机持久化目录。
4. 执行对应后端的 preflight 检查。
5. 启动 Docker Compose。

如果是 AMD Radeon RX 7900 XT：

```bash
./comfy --tag rocm
```

如果是 NVIDIA：

```bash
./comfy --tag cuda
```

如果没有显卡，只验证部署：

```bash
./comfy --tag cpu
```

Windows PowerShell 下：

```powershell
.\comfy.ps1 --tag cpu
```

访问：

```bash
http://localhost:8188
```

如果要改端口和数据目录：

```bash
./comfy --tag rocm --data-dir /mnt/comfyui --port 18188
```

访问：

```bash
http://localhost:18188
```

## 安装 comfy 命令

克隆项目后，在项目目录中执行 `./comfy --tag rocm` 是零安装方式。Linux/macOS 默认不会把当前目录加入 `PATH`，所以如果想直接执行 `comfy --tag rocm`，先安装一个软链：

```bash
./scripts/install_cli.sh
```

安装后：

```bash
comfy --tag rocm
```

如果 shell 提示找不到 `comfy`，把下面这行加入 `~/.bashrc` 或 `~/.zshrc`：

```bash
export PATH="$HOME/.local/bin:$PATH"
```

然后重新打开终端，或执行：

```bash
source ~/.zshrc
```

## 初始化环境

只初始化环境，不启动 ComfyUI：

```bash
./comfy init
```

初始化环境并检查指定后端：

```bash
./comfy init --tag rocm
```

初始化时会检查 Docker 和 Docker Compose v2。Linux 上如果缺少 Docker，会尝试使用 Docker 官方安装脚本安装 Docker Engine；macOS 上如果缺少 Docker，会尝试通过 Homebrew 安装 Docker Desktop；Windows 上如果缺少 Docker，会尝试通过 `winget` 或 `choco` 安装 Docker Desktop。

如果是首次安装 Docker，Linux 用户可能需要重新登录，或执行：

```bash
newgrp docker
```

然后再运行：

```bash
./comfy --tag rocm
```

## 宿主机目录映射

Linux / WSL2 默认数据目录是：

```bash
/data/comfyui
```

macOS / Windows 默认数据目录是：

```bash
~/comfyui-data
```

容器内外映射关系：

```text
<data-dir>/models       -> /app/ComfyUI/models
<data-dir>/custom_nodes -> /app/ComfyUI/custom_nodes
<data-dir>/input        -> /app/ComfyUI/input
<data-dir>/output       -> /app/ComfyUI/output
<data-dir>/user         -> /app/ComfyUI/user
```

如果启动时指定：

```bash
--data-dir /mnt/comfyui
```

则映射变成：

```text
/mnt/comfyui/models       -> /app/ComfyUI/models
/mnt/comfyui/custom_nodes -> /app/ComfyUI/custom_nodes
/mnt/comfyui/input        -> /app/ComfyUI/input
/mnt/comfyui/output       -> /app/ComfyUI/output
/mnt/comfyui/user         -> /app/ComfyUI/user
```

## 配置文件和图片在哪里

生成图片、视频和其他输出文件在：

```bash
<data-dir>/output
```

ComfyUI 用户配置、工作流、前端用户数据在：

```bash
<data-dir>/user
```

输入图片放在：

```bash
<data-dir>/input
```

模型放在：

```bash
<data-dir>/models
```

custom nodes 放在：

```bash
<data-dir>/custom_nodes
```

如果你使用了 `--data-dir /mnt/comfyui`，上面所有路径都把 `<data-dir>` 替换成 `/mnt/comfyui`。

## 放模型

常见模型目录示例：

```text
/data/comfyui/models/checkpoints
/data/comfyui/models/clip
/data/comfyui/models/controlnet
/data/comfyui/models/loras
/data/comfyui/models/vae
```

## 安装 custom nodes

```bash
cd /data/comfyui/custom_nodes
git clone <custom-node-repo-url>
comfy rebuild --tag rocm
```

部分 custom node 有自己的 Python 依赖，建议先阅读对应仓库的安装说明。

## 查看日志

```bash
./comfy logs --tag rocm
```

## 停止

停止指定后端：

```bash
./comfy stop --tag rocm
```

不指定 `--tag` 时，会依次尝试停止 cuda、rocm、cpu 三个 Compose 配置：

```bash
./comfy stop
```

## 重建

```bash
./comfy rebuild --tag rocm
```

该命令会根据 `--tag` 选择对应 Compose 文件，并执行：

```bash
docker compose -f 对应compose build --no-cache
docker compose -f 对应compose up -d
```

## 固定 ComfyUI commit

默认 `--commit` 留空，镜像构建时会使用官方仓库默认分支的最新代码。生产环境建议固定 commit、tag 或明确的分支：

```bash
./comfy rebuild --tag rocm --commit <commit-sha-or-tag>
```

`latest` 不一定等于你期望的稳定最新版，建议用 `--commit` 固定版本。

## 清理工作空间

默认清理输入、产出物和用户配置：

```bash
./comfy clean
```

默认会清理：

```text
<data-dir>/input
<data-dir>/output
<data-dir>/user
```

也就是：

- 输入图片。
- 生成图片、视频和其他输出文件。
- ComfyUI 用户配置、工作流、前端用户数据。

默认保留：

```text
<data-dir>/models
<data-dir>/custom_nodes
```

也就是模型和插件不会被删。

非交互环境或脚本里执行清理：

```bash
./comfy clean --force
```

清理前停止指定后端容器：

```bash
./comfy clean --tag rocm --force
```

如果你确实要连模型和 custom nodes 一起清掉：

```bash
./comfy clean --all --force
```

使用自定义数据目录时：

```bash
./comfy clean --data-dir /mnt/comfyui --force
```

## 数据为什么不会丢

模型、插件、输入、输出和用户配置全部挂载到宿主机目录。容器删除或重建不会删除这些宿主机目录。只要不手动删除 `--data-dir` 指定的目录，数据都会保留。

## CUDA 注意事项

CUDA 后端使用 `nvidia/cuda:12.4.1-cudnn-runtime-ubuntu22.04`。容器内不安装 NVIDIA Driver。

NVIDIA Driver 必须安装在宿主机，且宿主机需要安装 NVIDIA Container Toolkit。

## ROCm 注意事项

ROCm 后端使用 `rocm/pytorch:latest`，不使用 `nvidia/cuda` 镜像，也不使用 `gpus: all`。

ROCm 需要宿主机支持：

```text
/dev/kfd
/dev/dri
```

AMD Radeon RX 7900 XT 使用：

```bash
./comfy --tag rocm
```

## CPU 注意事项

CPU 模式可以验证部署链路：

```bash
./comfy --tag cpu
```

但 CPU 生成图片或视频会非常慢，不适合作为正式生产方案。

## 常见问题

### 我是 AMD 7900 XT，应该选什么？

答：`--tag rocm`。

### 我是 NVIDIA，应该选什么？

答：`--tag cuda`。

### 我没有显卡，能不能跑？

答：可以选 `--tag cpu`，但速度很慢。

### Docker 容器里要不要安装显卡驱动？

答：不要。驱动在宿主机，容器只放运行环境。

### latest 一定是最新版吗？

答：不一定，建议用 `--commit` 固定版本。

### 模型放哪里？

答：在 `<data-dir>/models`。Linux / WSL2 默认是 `/data/comfyui/models`，macOS / Windows 默认是 `~/comfyui-data/models`。

### 生成结果在哪里？

答：在 `<data-dir>/output`。Linux / WSL2 默认是 `/data/comfyui/output`，macOS / Windows 默认是 `~/comfyui-data/output`。

### 配置文件在哪里？

答：在 `<data-dir>/user`。Linux / WSL2 默认是 `/data/comfyui/user`，macOS / Windows 默认是 `~/comfyui-data/user`。

### custom nodes 放哪里？

答：在 `<data-dir>/custom_nodes`。Linux / WSL2 默认是 `/data/comfyui/custom_nodes`，macOS / Windows 默认是 `~/comfyui-data/custom_nodes`。

## 生产环境提醒

- 不要直接公网暴露 8188。
- 建议前面加 Nginx。
- 建议加鉴权。
- 建议后续由 Go 后端封装任务提交 API。
- `output` 目录需要定期清理或上传 OSS。
