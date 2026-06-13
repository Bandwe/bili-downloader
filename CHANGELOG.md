# 变更记录

本项目所有重要变更都会记录在此文件。

格式参考 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.0.0/)。

## [Unreleased]

### 新增
- **YouTube 下载支持**（`youtube-download.ps1`）
  - 默认 `bestvideo+bestaudio/best` 最高画质，自动合并为 MP4
  - 自动检测 JS 运行时（node/deno/bun），启用 `--js-runtimes` 与
    `--remote-components ejs:github` 解决 YouTube 的 n-challenge
  - 支持年龄限制 / 会员视频（通过 `-Cookies` 提供登录 Cookie）
  - 支持一次传入多个链接批量下载
- `CHANGELOG.md` 变更记录文件

### 变更
- `install.ps1` 增加 Node.js（YouTube 推荐依赖）检测，结尾示例同时展示两个脚本
- `README.md` 重写为同时覆盖 B 站与 YouTube 的统一文档
- `.gitignore` 增加 `*_cookies.txt`、`youtube-cookies.txt`、
  `www.youtube.com_cookies.txt`，更全面地排除各站点 Cookie 文件

### 背景
YouTube 下载能力源于一次实际下载任务中摸索出的可靠流程，现固化为脚本并入主项目。
关键经验：年龄限制视频需要「登录 Cookie + 本地 JS 运行时 + 远程 EJS 挑战解算脚本」
三者齐备才能取到最高画质流。

## [0.1.0] - 初始发布

### 新增
- `bili-download.ps1`：B 站视频下载脚本，支持最高画质、自动合并 MP4、自动查找 Cookie
- `install.ps1`：yt-dlp / ffmpeg 一键安装脚本
- `README.md`、`.gitignore`
