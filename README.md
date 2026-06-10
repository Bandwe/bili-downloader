# bili-downloader

> 使用 yt-dlp 下载 B 站视频的 Windows 命令行工具，支持最高画质、自动合并音视频。

## 功能特点

- 自动检测并引导配置 Cookie（解决 HTTP 412 限制）
- 支持最高画质（4K/HDR，需大会员）
- 音视频自动合并为 MP4
- 自动查找已保存的 Cookie 文件
- 安装检查与一键安装提示

## 依赖

| 工具 | 说明 | 安装方式 |
|------|------|----------|
| [yt-dlp](https://github.com/yt-dlp/yt-dlp) | 视频下载核心 | `pip install yt-dlp` 或 `winget install yt-dlp` |
| [ffmpeg](https://ffmpeg.org/) | 音视频合并 | `winget install ffmpeg` |
| PowerShell 5.1+ | 脚本运行环境 | Windows 内置 |

> 运行 `install.ps1` 可自动完成上述安装。

## 快速开始

### 第一步：获取 Cookie

B 站对未登录请求返回 HTTP 412 错误，需要提供登录 Cookie。

1. 在 Chrome 或 Edge 安装扩展 [Get cookies.txt LOCALLY](https://chrome.google.com/webstore/detail/get-cookiestxt-locally/cclelndahbckbenkjhflpdbgdldlbecc)
2. 打开 [bilibili.com](https://www.bilibili.com) 并登录账号
3. 在任意视频页面点击扩展图标 → **Export** → 保存为 `cookies.txt`

### 第二步：下载视频

```powershell
# 基本用法（脚本会自动查找常见位置的 cookies.txt）
.\bili-download.ps1 "https://www.bilibili.com/video/BV1bM411P742/"

# 指定 Cookie 文件和输出目录
.\bili-download.ps1 "https://www.bilibili.com/video/BVxxxxxxxx" -Cookies "D:\download\cookies.txt" -Output "D:\Videos"
```

## 参数说明

| 参数 | 类型 | 默认值 | 说明 |
|------|------|--------|------|
| `URL` | 必填 | — | B 站视频链接（支持 BV 号、av 号、番剧等） |
| `-Cookies` | 可选 | 自动查找 | cookies.txt 文件路径 |
| `-Output` | 可选 | `~/Downloads` | 视频保存目录 |

**Cookie 自动查找顺序：**
1. `-Cookies` 参数指定的路径
2. `D:\download\www.bilibili.com_cookies.txt`
3. 当前目录下的 `cookies.txt`
4. `%USERPROFILE%\Downloads\www.bilibili.com_cookies.txt`

## 常见问题

**Q: 下载时报 HTTP 412 错误？**
A: Cookie 缺失或已过期，重新从浏览器导出 `cookies.txt`。

**Q: 画质最高只有 480P？**
A: 使用大会员账号登录后导出 Cookie，即可解锁 1080P/4K。

**Q: 提示 "无法合并" 或缺少音频？**
A: 安装 ffmpeg：`winget install ffmpeg`，安装后重新下载。

**Q: `--cookies-from-browser` 报 DPAPI 错误？**
A: 关闭所有浏览器窗口后重试，或改用手动导出 cookies.txt 的方式。

## 项目结构

```
bili-downloader/
├── README.md           # 说明文档
├── .gitignore
├── bili-download.ps1   # 主下载脚本
└── install.ps1         # 依赖一键安装脚本
```

## License

MIT
