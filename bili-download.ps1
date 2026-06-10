#Requires -Version 5.1
<#
.SYNOPSIS
    B 站视频下载工具

.DESCRIPTION
    使用 yt-dlp 下载 Bilibili 视频，自动查找 Cookie 文件，
    合并音视频为 MP4 格式。

.PARAMETER Url
    B 站视频链接（必填）

.PARAMETER Cookies
    cookies.txt 文件路径（可选，未指定时自动查找）

.PARAMETER Output
    视频保存目录（可选，默认为用户下载文件夹）

.EXAMPLE
    .\bili-download.ps1 "https://www.bilibili.com/video/BV1bM411P742/"

.EXAMPLE
    .\bili-download.ps1 "https://www.bilibili.com/video/BVxxxxxxxx" -Cookies "D:\download\cookies.txt" -Output "D:\Videos"
#>

param(
    [Parameter(Mandatory = $true, Position = 0, HelpMessage = "B站视频链接")]
    [string]$Url,

    [Parameter(HelpMessage = "cookies.txt 文件路径")]
    [string]$Cookies = "",

    [Parameter(HelpMessage = "视频保存目录")]
    [string]$Output = "$env:USERPROFILE\Downloads"
)

$ErrorActionPreference = "Stop"
$Host.UI.RawUI.WindowTitle = "bili-downloader"

function Write-Step($n, $total, $msg) {
    Write-Host "`n[$n/$total] $msg" -ForegroundColor Cyan
}

function Write-OK($msg) {
    Write-Host "  $msg" -ForegroundColor Green
}

function Write-Warn($msg) {
    Write-Host "  $msg" -ForegroundColor Yellow
}

function Write-Fail($msg) {
    Write-Host "  $msg" -ForegroundColor Red
}

# ── 1. 检查 yt-dlp ────────────────────────────────────────────────────────────
Write-Step 1 4 "检查依赖"

$ytdlp = Get-Command yt-dlp -ErrorAction SilentlyContinue
if (-not $ytdlp) {
    Write-Warn "未找到 yt-dlp，尝试安装..."
    try {
        pip install -U yt-dlp 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) { throw }
    } catch {
        Write-Fail "自动安装失败。请手动运行以下命令之一后重试："
        Write-Fail "  pip install yt-dlp"
        Write-Fail "  winget install yt-dlp"
        exit 1
    }
}

$ytdlpVersion = yt-dlp --version 2>&1
Write-OK "yt-dlp $ytdlpVersion"

$ffmpeg = Get-Command ffmpeg -ErrorAction SilentlyContinue
if ($ffmpeg) {
    Write-OK "ffmpeg 已就绪（音视频合并可用）"
} else {
    Write-Warn "未找到 ffmpeg，视频将以原始格式保存，无法合并为 MP4"
    Write-Warn "安装命令: winget install ffmpeg"
}

# ── 2. 定位 Cookie 文件 ───────────────────────────────────────────────────────
Write-Step 2 4 "查找 Cookie 文件"

$cookieCandidates = @(
    $Cookies,
    "D:\download\www.bilibili.com_cookies.txt",
    "$PSScriptRoot\cookies.txt",
    ".\cookies.txt",
    "$env:USERPROFILE\Downloads\www.bilibili.com_cookies.txt",
    "$env:USERPROFILE\Downloads\cookies.txt"
)

$cookiePath = ""
foreach ($candidate in $cookieCandidates) {
    if ($candidate -and (Test-Path $candidate -PathType Leaf)) {
        $cookiePath = (Resolve-Path $candidate).Path
        Write-OK "使用 Cookie: $cookiePath"
        break
    }
}

if (-not $cookiePath) {
    # 尝试用 get-cookies.py 自动提取
    $getCookiesScript = Join-Path $PSScriptRoot "get-cookies.py"
    $autoCookiePath   = Join-Path $PSScriptRoot "cookies.txt"
    $python = Get-Command python -ErrorAction SilentlyContinue

    if ($python -and (Test-Path $getCookiesScript)) {
        Write-Warn "未找到 Cookie 文件，尝试自动从浏览器提取..."
        python $getCookiesScript -o $autoCookiePath
        if ($LASTEXITCODE -eq 0 -and (Test-Path $autoCookiePath)) {
            $cookiePath = $autoCookiePath
            Write-OK "自动提取成功：$cookiePath"
        }
    }

    if (-not $cookiePath) {
        Write-Host @"

  未找到 Cookie 文件！请选择以下任一方式获取：

  方式一（推荐）：运行自动提取脚本
    python get-cookies.py
    .\bili-download.ps1 "$Url" -Cookies ".\cookies.txt"

  方式二：浏览器扩展手动导出
    1. Chrome/Edge 安装扩展 "Get cookies.txt LOCALLY"
    2. 登录 B 站，在视频页面点击扩展 → Export
    3. .\bili-download.ps1 "$Url" -Cookies "你的cookies.txt路径"

"@ -ForegroundColor Yellow
        exit 1
    }
}

# ── 3. 准备输出目录 ───────────────────────────────────────────────────────────
Write-Step 3 4 "准备输出目录"

if (-not (Test-Path $Output)) {
    New-Item -ItemType Directory -Force -Path $Output | Out-Null
    Write-OK "已创建目录: $Output"
} else {
    Write-OK "输出目录: $Output"
}

# ── 4. 下载视频 ───────────────────────────────────────────────────────────────
Write-Step 4 4 "下载视频"
Write-Host "  URL: $Url`n"

$outputTemplate = Join-Path $Output "%(title)s.%(ext)s"

$ytdlpArgs = @(
    $Url,
    "--cookies", $cookiePath,
    "-o", $outputTemplate
)

if ($ffmpeg) {
    $ytdlpArgs += "--merge-output-format", "mp4"
}

yt-dlp @ytdlpArgs

if ($LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Fail "下载失败！常见原因："
    Write-Warn "  · Cookie 已过期  → 重新从浏览器导出 cookies.txt"
    Write-Warn "  · 视频需要大会员 → 使用大会员账号的 Cookie"
    Write-Warn "  · 网络问题       → 检查网络或代理设置"
    exit 1
}

# ── 完成汇报 ──────────────────────────────────────────────────────────────────
$ext = if ($ffmpeg) { "mp4" } else { "*" }
$latest = Get-ChildItem $Output -Filter "*.$ext" -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime -Descending |
    Select-Object -First 1

Write-Host "`n完成！" -ForegroundColor Green
if ($latest) {
    $sizeMB = "{0:N1} MB" -f ($latest.Length / 1MB)
    Write-Host "  文件：$($latest.Name)"
    Write-Host "  大小：$sizeMB"
    Write-Host "  路径：$($latest.FullName)"
}
