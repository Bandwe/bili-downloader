# bili-downloader

> 使用 yt-dlp 下载 B 站视频的 Windows 命令行工具，支持最高画质、自动合并音视频。  
> **无需安装任何浏览器插件**，内置 Cookie 自动提取工具。

## 功能特点

- 内置 `get-cookies.py`，直接从 Chrome/Edge 读取 Cookie，无需插件
- 支持最高画质（4K/HDR，需大会员账号）
- 音视频自动合并为 MP4
- Cookie 找不到时自动触发提取流程
- 一键安装脚本，开箱即用

## 依赖

| 工具 | 说明 | 安装方式 |
|------|------|----------|
| [yt-dlp](https://github.com/yt-dlp/yt-dlp) | 视频下载核心 | 见下方一键安装 |
| [ffmpeg](https://ffmpeg.org/) | 音视频合并 | 见下方一键安装 |
| Python 3.8+ | Cookie 提取脚本 | 见下方一键安装 |
| pycryptodome | Cookie AES 解密 | `pip install pycryptodome` |

> 运行 `install.ps1` 可自动完成全部安装。

## 快速开始

### 第一步：安装依赖

```powershell
.\install.ps1
```

### 第二步：下载视频

```powershell
# Cookie 不存在时会自动从浏览器提取，无需任何额外操作
.\bili-download.ps1 "https://www.bilibili.com/video/BV1bM411P742/"
```

就这两步。

---

## Cookie 提取工具（get-cookies.py）

内置脚本，直接读取本机 Chrome 或 Edge 的 Cookie 数据库，无需安装任何浏览器插件。

```powershell
# 自动检测浏览器，输出 cookies.txt（推荐）
python get-cookies.py

# 指定浏览器
python get-cookies.py -b edge
python get-cookies.py -b chrome

# 指定输出路径
python get-cookies.py -o "D:\my-cookies.txt"
```

**工作原理：**
1. 定位 Chrome/Edge 的 Cookie 数据库（SQLite 文件）
2. 复制到临时目录（避开浏览器文件锁，浏览器开着也能用）
3. 用 Windows DPAPI + AES-256-GCM 解密每条 Cookie
4. 筛选 `bilibili.com` 相关 Cookie，导出为 Netscape 格式

> **注意：** 需要先在浏览器中登录 bilibili.com，否则提取的 Cookie 无效。

---

## 完整参数说明

```powershell
.\bili-download.ps1 <URL> [-Cookies <路径>] [-Output <目录>]
```

| 参数 | 默认值 | 说明 |
|------|--------|------|
| `URL` | 必填 | B 站视频链接 |
| `-Cookies` | 自动查找 | cookies.txt 路径（省略则自动查找或自动提取） |
| `-Output` | `~/Downloads` | 视频保存目录 |

**Cookie 自动查找顺序：**
1. `-Cookies` 参数指定的路径
2. `D:\download\www.bilibili.com_cookies.txt`
3. 脚本同目录下的 `cookies.txt`
4. `%USERPROFILE%\Downloads\cookies.txt`
5. 以上都没找到 → 自动运行 `get-cookies.py` 提取

---

## 常见问题

**Q: 提示"Cookie 自动提取失败"？**  
A: 确保已在 Chrome 或 Edge 中登录 bilibili.com，然后重试。Chrome 127+ 若失败，换用 Edge。

**Q: 画质最高只有 480P？**  
A: 使用大会员账号登录后提取 Cookie。

**Q: 提示"无法合并"或缺少音频？**  
A: 安装 ffmpeg：`winget install ffmpeg`，重启终端后重试。

**Q: Cookie 过期了怎么办？**  
A: 重新运行 `python get-cookies.py` 即可。

---

## 项目结构

```
bili-downloader/
├── README.md           # 说明文档
├── .gitignore          # 排除 cookies.txt 和视频文件
├── requirements.txt    # Python 依赖
├── get-cookies.py      # 从浏览器自动提取 Cookie
├── bili-download.ps1   # 主下载脚本
└── install.ps1         # 依赖一键安装
```

## License

MIT
