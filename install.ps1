#Requires -Version 5.1
<#
.SYNOPSIS
    bili-downloader 依赖一键安装脚本
.DESCRIPTION
    检查并安装 yt-dlp、ffmpeg、Python 及 pycryptodome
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

# ── Python + pycryptodome ────────────────────────────────────────────────────
Write-Host "`n[3/3] Python + pycryptodome（Cookie 自动提取所需）" -ForegroundColor Cyan
if (-not (Test-Command "python")) {
    Write-Host "  未找到 Python，正在安装..." -ForegroundColor Yellow
    if (Test-Command "winget") {
        winget install Python.Python.3 --silent
        if ($LASTEXITCODE -eq 0) { Write-Host "  Python 安装成功（需重启终端后生效）" -ForegroundColor Green }
        else { Write-Host "  请从 https://www.python.org 手动安装 Python" -ForegroundColor Red }
    }
} else {
    $pyver = python --version 2>&1
    Write-Host "  $pyver 已就绪" -ForegroundColor Green
    Write-Host "  安装 pycryptodome..." -ForegroundColor Yellow
    pip install -q pycryptodome
    if ($LASTEXITCODE -eq 0) { Write-Host "  pycryptodome 安装成功" -ForegroundColor Green }
    else { Write-Host "  pycryptodome 安装失败，请手动运行：pip install pycryptodome" -ForegroundColor Red }
}

Write-Host "`n─────────────────────────────" -ForegroundColor DarkGray
Write-Host "完成！使用方法：" -ForegroundColor Green
Write-Host ""
Write-Host "  # 自动提取 Cookie 并下载" -ForegroundColor DarkGray
Write-Host '  .\bili-download.ps1 "https://www.bilibili.com/video/BVxxxxxxxx"' -ForegroundColor White
Write-Host ""
Write-Host "  # 单独提取 Cookie（首次或 Cookie 过期时）" -ForegroundColor DarkGray
Write-Host '  python get-cookies.py' -ForegroundColor White
