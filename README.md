# bili-downloader

> 基于 yt-dlp 的 Windows 命令行视频下载工具，支持 **B 站** 与 **YouTube**，默认最高画质、自动合并音视频为 MP4。

## 功能特点

- **B 站**：支持最高画质（4K/HDR，需大会员账号），音视频自动合并 MP4
- **YouTube**：默认 `bestvideo+bestaudio` 最高画质，自动检测 JS 运行时解决 n-challenge，支持年龄限制 / 会员视频（需 Cookie）
- 自动查找已保存的 Cookie 文件
- 安装检查与一键安装提示
- 两个脚本风格一致，参数互通

## 依赖

| 工具 | 说明 | 适用 | 安装方式 |
|------|------|------|----------|
| [yt-dlp](https://github.com/yt-dlp/yt-dlp) | 视频下载核心 | B 站 / YouTube | 见下方一键安装 |
| [ffmpeg](https://ffmpeg.org/) | 音视频合并 | B 站 / YouTube | 见下方一键安装 |
| [Node.js](https://nodejs.org/) | 执行 JS 解决 n-challenge | **仅 YouTube 推荐** | `winget install OpenJS.NodeJS` |
| PowerShell 5.1+ | 脚本运行环境 | — | Windows 内置 |

> 运行 `install.ps1` 可自动检查 / 安装上述依赖。

## 快速开始

### 第一步：安装依赖

```powershell
.\install.ps1
```

### 第二步：下载视频

#### B 站

B 站对未登录请求返回 HTTP 412 错误，**必须**提供登录 Cookie。

1. 在 Chrome 或 Edge 安装扩展 [Get cookies.txt LOCALLY](https://chrome.google.com/webstore/detail/get-cookiestxt-locally/cclelndahbckbenkjhflpdbgdldlbecc)
2. 打开 [bilibili.com](https://www.bilibili.com) 并登录账号
3. 在任意视频页面点击扩展图标 → **Export** → 保存为 `cookies.txt`

```powershell
# 基本用法（脚本会自动查找常见位置的 cookies.txt）
.\bili-download.ps1 "https://www.bilibili.com/video/BV1bM411P742/"

# 指定 Cookie 文件和输出目录
.\bili-download.ps1 "https://www.bilibili.com/video/BVxxxxxxxx" -Cookies "D:\download\cookies.txt" -Output "D:\Videos"
```

#### YouTube

普通视频**无需** Cookie，直接下载即可：

```powershell
# 单个视频（默认最高画质）
.\youtube-download.ps1 "https://www.youtube.com/watch?v=cvrBl99fZgI"

# 一次下载多个
.\youtube-download.ps1 "https://youtu.be/aaa" "https://youtu.be/bbb" -Output "D:\Videos"
```

年龄限制 / 会员视频需要登录 Cookie（导出方式同上，登录 [youtube.com](https://www.youtube.com) 后导出）：

```powershell
.\youtube-download.ps1 "https://www.youtube.com/watch?v=HLMX2w3cwuE" -Cookies "D:\download\www.youtube.com_cookies.txt"
```

## 参数说明

两个脚本参数一致：

| 参数 | 类型 | 默认值 | 说明 |
|------|------|--------|------|
| `URL` | 必填 | — | 视频链接（`youtube-download.ps1` 支持空格分隔多个） |
| `-Cookies` | 可选 | 自动查找 | cookies.txt 文件路径 |
| `-Output` | 可选 | `~/Downloads` | 视频保存目录 |

**Cookie 自动查找顺序：**
1. `-Cookies` 参数指定的路径
2. `D:\download\www.bilibili.com_cookies.txt`（B 站）/ `D:\download\www.youtube.com_cookies.txt`（YouTube）
3. 脚本同目录下的 `cookies.txt`
4. `%USERPROFILE%\Downloads\cookies.txt`

> ⚠️ Cookie 文件含登录凭据，已被 `.gitignore` 排除，**切勿提交到仓库**。

## 常见问题

### B 站

**Q: 下载时报 HTTP 412 错误？**
A: Cookie 缺失或已过期，重新从浏览器导出 `cookies.txt`。

**Q: 画质最高只有 480P？**
A: 使用大会员账号登录后导出 Cookie，即可解锁 1080P/4K。

### YouTube

**Q: 报 "Sign in to confirm your age"？**
A: 该视频有年龄限制，需用 `-Cookies` 提供登录后导出的 Cookie。

**Q: 报 "Requested format is not available" 或只能下到图片？**
A: 缺少 JS 运行时导致 n-challenge 解算失败。安装 Node.js（`winget install OpenJS.NodeJS`），脚本会自动启用 `--js-runtimes` 与 `--remote-components ejs:github`。

**Q: 用浏览器 Cookie（`--cookies-from-browser`）失败？**
A: 浏览器正在运行会锁定 Cookie 数据库。请改用导出的 cookies.txt 文件，或先关闭浏览器。

### 通用

**Q: 提示"无法合并"或缺少音频？**
A: 安装 ffmpeg：`winget install ffmpeg`，安装后重新下载。

## 项目结构

```
bili-downloader/
├── README.md            # 说明文档
├── CHANGELOG.md         # 变更记录
├── .gitignore           # 排除 cookies.txt 和视频文件
├── install.ps1          # 依赖一键安装脚本
├── bili-download.ps1    # B 站下载脚本
└── youtube-download.ps1 # YouTube 下载脚本
```

## License

MIT
