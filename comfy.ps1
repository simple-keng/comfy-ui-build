param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]] $ComfyArgs
)

$ErrorActionPreference = "Stop"
$RootDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$Comfy = Join-Path $RootDir "comfy"
$ComfyForBash = $Comfy -replace "\\", "/"

function Show-Usage {
    Write-Host @"
用法：
  .\comfy.ps1 --tag cpu
  .\comfy.ps1 --tag cuda
  .\comfy.ps1 init
  .\comfy.ps1 clean --force

说明：
  Windows 原生 PowerShell 入口。内部仍调用 bash 脚本。
  推荐 Windows 用户优先使用 WSL2；如果使用 PowerShell，请安装 Git for Windows 或其他可用的 bash。
"@
}

if ($ComfyArgs.Count -eq 0 -or $ComfyArgs[0] -eq "--help" -or $ComfyArgs[0] -eq "-h" -or $ComfyArgs[0] -eq "help") {
    Show-Usage
    exit 0
}

$bash = Get-Command bash -ErrorAction SilentlyContinue
if (-not $bash) {
    throw "未找到 bash。请安装 Git for Windows，或在 WSL2 里运行 ./comfy。"
}

& $bash.Source $ComfyForBash @ComfyArgs
exit $LASTEXITCODE
