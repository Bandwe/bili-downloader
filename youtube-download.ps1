#Requires -Version 5.1
<#
.SYNOPSIS
    YouTube 视频下载工具

.DESCRIPTION
    使用 yt-dlp 下载 YouTube 视频，默认最高画质（bestvideo+bestaudio）并合并为 MP4。
    自动检测 JS 运行时（node/deno/bun）以解决 YouTube 的 n-challenge，
    支持年龄限制 / 会员视频（需提供 Cookie）。

.PARAMETER Urls
    一个或多个 YouTube 视频链接（必填，可用空格分隔多个）

.PARAMETER Cookies
    cookies.txt 文件路径（可选，下载年龄限制 / 会员视频时需要）

.PARAMETER Output
    视频保存目录（可选，默认为用户下载文件夹）

.EXAMPLE
    .\youtube-download.ps1 "https://www.youtube.com/watch?v=cvrBl99fZgI"

.EXAMPLE
    .\youtube-download.ps1 "https://youtu.be/aaa" "https://youtu.be/bbb" -Output "D:\Videos"

.EXAMPLE
    # 年龄限制视频：提供 Cookie
    .\youtube-download.ps1 "https://www.youtube.com/watch?v=HLMX2w3cwuE" -Cookies "D:\download\www.youtube.com_cookies.txt"
#>

param(
    [Parameter(Mandatory = $true, Position = 0, ValueFromRemainingArguments = $true, HelpMessage = "YouTube 视频链接")]
    [string[]]$Urls,

    [Parameter(HelpMessage = "cookies.txt 文件路径（年龄限制 / 会员视频需要）")]
    [string]$Cookies = "",

    [Parameter(HelpMessage = "视频保存目录")]
    [string]$Output = "$env:USERPROFILE\Downloads"
)

$ErrorActionPreference = "Stop"
$Host.UI.RawUI.WindowTitle = "youtube-downloader"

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
Write-Step 1 5 "检查依赖"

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

# ── 2. 检测 JS 运行时 ─────────────────────────────────────────────────────────
# YouTube 现在需要执行 JS 来解决 n-challenge，否则可能只能拿到低清格式甚至失败。
# yt-dlp 支持的运行时：deno / node / bun / quickjs。
Write-Step 2 5 "检测 JS 运行时"

$jsRuntime = ""
foreach ($rt in @("node", "deno", "bun")) {
    if (Get-Command $rt -ErrorAction SilentlyContinue) {
        $jsRuntime = $rt
        Write-OK "使用 JS 运行时: $rt"
        break
    }
}

if (-not $jsRuntime) {
    Write-Warn "未找到 JS 运行时（node/deno/bun），部分格式可能缺失或下载失败"
    Write-Warn "推荐安装 Node.js: winget install OpenJS.NodeJS"
}

# ── 3. 定位 Cookie 文件（可选）────────────────────────────────────────────────
# 普通视频无需 Cookie；年龄限制 / 会员 / 私享视频需要登录 Cookie。
Write-Step 3 5 "查找 Cookie 文件（年龄限制视频需要）"

$cookieCandidates = @(
    $Cookies,
    "D:\download\www.youtube.com_cookies.txt",
    "$PSScriptRoot\youtube-cookies.txt",
    "$PSScriptRoot\cookies.txt",
    "$env:USERPROFILE\Downloads\www.youtube.com_cookies.txt",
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
    Write-Warn "未提供 Cookie（普通视频可正常下载；年龄限制 / 会员视频会失败）"
    Write-Warn "如需下载受限视频，用 -Cookies 指定从浏览器导出的 cookies.txt"
}

# ── 4. 准备输出目录 ───────────────────────────────────────────────────────────
Write-Step 4 5 "准备输出目录"

if (-not (Test-Path $Output)) {
    New-Item -ItemType Directory -Force -Path $Output | Out-Null
    Write-OK "已创建目录: $Output"
} else {
    Write-OK "输出目录: $Output"
}

# ── 5. 下载视频 ───────────────────────────────────────────────────────────────
Write-Step 5 5 "下载视频"
Write-Host "  共 $($Urls.Count) 个链接`n"

$outputTemplate = Join-Path $Output "%(title)s.%(ext)s"

$ytdlpArgs = @(
    "-f", "bestvideo+bestaudio/best",
    "-o", $outputTemplate
)

if ($ffmpeg) {
    $ytdlpArgs += "--merge-output-format", "mp4"
}

# 有 JS 运行时时，启用并从 GitHub 拉取 EJS 挑战解算脚本（解决 n-challenge / 年龄限制取流）
if ($jsRuntime) {
    $ytdlpArgs += "--js-runtimes", $jsRuntime, "--remote-components", "ejs:github"
}

if ($cookiePath) {
    $ytdlpArgs += "--cookies", $cookiePath
}

$ytdlpArgs += $Urls

yt-dlp @ytdlpArgs

if ($LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Fail "下载失败（或部分失败）！常见原因："
    Write-Warn "  · 年龄限制视频    → 用 -Cookies 提供登录 Cookie"
    Write-Warn "  · 格式不可用      → 安装 JS 运行时（node/deno），脚本会自动启用"
    Write-Warn "  · Cookie 已过期   → 重新从浏览器导出 cookies.txt"
    Write-Warn "  · 网络问题        → 检查网络或代理设置"
    exit 1
}

# ── 完成汇报 ──────────────────────────────────────────────────────────────────
Write-Host "`n完成！" -ForegroundColor Green
Write-Host "  保存目录：$Output"
