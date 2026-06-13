#Requires -Version 5.1
<#
.SYNOPSIS
    bili-downloader 依赖一键安装脚本
.DESCRIPTION
    检查并安装 yt-dlp 和 ffmpeg（通过 winget 或 pip）
#>

$ErrorActionPreference = "Stop"

function Test-Command($cmd) {
    return [bool](Get-Command $cmd -ErrorAction SilentlyContinue)
}

Write-Host "bili-downloader 依赖安装" -ForegroundColor Cyan
Write-Host "─────────────────────────────" -ForegroundColor DarkGray

# ── yt-dlp ────────────────────────────────────────────────────────────────────
Write-Host "`n[1/3] yt-dlp" -ForegroundColor Cyan
if (Test-Command "yt-dlp") {
    $v = yt-dlp --version 2>&1
    Write-Host "  已安装：$v" -ForegroundColor Green
} else {
    Write-Host "  未安装，正在安装..." -ForegroundColor Yellow
    $ok = $false
    if (Test-Command "winget") {
        winget install yt-dlp.yt-dlp --silent
        if ($LASTEXITCODE -eq 0) { $ok = $true }
    }
    if (-not $ok -and (Test-Command "pip")) {
        pip install -U yt-dlp
        if ($LASTEXITCODE -eq 0) { $ok = $true }
    }
    if ($ok) { Write-Host "  安装成功" -ForegroundColor Green }
    else {
        Write-Host "  自动安装失败，请手动运行：" -ForegroundColor Red
        Write-Host "    winget install yt-dlp.yt-dlp" -ForegroundColor Yellow
    }
}

# ── ffmpeg ────────────────────────────────────────────────────────────────────
Write-Host "`n[2/3] ffmpeg" -ForegroundColor Cyan
if (Test-Command "ffmpeg") {
    Write-Host "  已安装" -ForegroundColor Green
} else {
    Write-Host "  未安装，正在安装..." -ForegroundColor Yellow
    $ok = $false
    if (Test-Command "winget") {
        winget install Gyan.FFmpeg --silent
        if ($LASTEXITCODE -eq 0) { $ok = $true }
    }
    if ($ok) { Write-Host "  安装成功（需重启终端后生效）" -ForegroundColor Green }
    else {
        Write-Host "  自动安装失败，请手动安装：" -ForegroundColor Red
        Write-Host "    winget install Gyan.FFmpeg" -ForegroundColor Yellow
    }
}

# ── Node.js（YouTube 推荐）────────────────────────────────────────────────────
# YouTube 需要执行 JS 解决 n-challenge，缺少 JS 运行时可能导致格式缺失或下载失败。
# B 站下载不需要此项。
Write-Host "`n[3/3] Node.js（YouTube 推荐）" -ForegroundColor Cyan
if ((Test-Command "node") -or (Test-Command "deno") -or (Test-Command "bun")) {
    Write-Host "  已检测到 JS 运行时" -ForegroundColor Green
} else {
    Write-Host "  未安装（仅 YouTube 需要）" -ForegroundColor Yellow
    Write-Host "  如需下载 YouTube，请安装：winget install OpenJS.NodeJS" -ForegroundColor Yellow
}

Write-Host "`n─────────────────────────────" -ForegroundColor DarkGray
Write-Host "完成！运行示例：" -ForegroundColor Green
Write-Host '  B 站   : .\bili-download.ps1 "https://www.bilibili.com/video/BVxxxxxxxx"' -ForegroundColor White
Write-Host '  YouTube: .\youtube-download.ps1 "https://www.youtube.com/watch?v=xxxxxxxxxxx"' -ForegroundColor White
