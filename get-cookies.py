#!/usr/bin/env python3
"""
get-cookies.py - 从 Chrome / Edge 自动提取 Bilibili Cookie
用法：
  python get-cookies.py                    # 自动检测浏览器，输出 cookies.txt
  python get-cookies.py -o D:/my.txt       # 指定输出路径
  python get-cookies.py -b chrome          # 指定浏览器
"""

import os
import sys
import json
import sqlite3
import shutil
import tempfile
import base64
import ctypes
import ctypes.wintypes
import argparse
from pathlib import Path

# ── 浏览器路径配置 ─────────────────────────────────────────────────────────────

BROWSERS = {
    'Edge': {
        'cookies':     Path(os.environ['LOCALAPPDATA']) / 'Microsoft/Edge/User Data/Default/Network/Cookies',
        'local_state': Path(os.environ['LOCALAPPDATA']) / 'Microsoft/Edge/User Data/Local State',
    },
    'Chrome': {
        'cookies':     Path(os.environ['LOCALAPPDATA']) / 'Google/Chrome/User Data/Default/Network/Cookies',
        'local_state': Path(os.environ['LOCALAPPDATA']) / 'Google/Chrome/User Data/Local State',
    },
}

TARGET_DOMAIN = 'bilibili.com'

# ── Windows DPAPI 解密 ────────────────────────────────────────────────────────

class _BLOB(ctypes.Structure):
    _fields_ = [('cbData', ctypes.wintypes.DWORD),
                ('pbData', ctypes.POINTER(ctypes.c_char))]

def _dpapi_decrypt(data: bytes) -> bytes:
    buf = ctypes.create_string_buffer(data)
    blob_in  = _BLOB(len(data), buf)
    blob_out = _BLOB()
    ok = ctypes.windll.crypt32.CryptUnprotectData(
        ctypes.byref(blob_in), None, None, None, None, 0, ctypes.byref(blob_out))
    if not ok:
        raise RuntimeError(f'DPAPI 解密失败 (错误码 {ctypes.GetLastError()})')
    result = ctypes.string_at(blob_out.pbData, blob_out.cbData)
    ctypes.windll.kernel32.LocalFree(blob_out.pbData)
    return result

# ── 获取浏览器主密钥 ──────────────────────────────────────────────────────────

def _master_key(local_state_path: Path) -> bytes:
    data = json.loads(local_state_path.read_text(encoding='utf-8'))
    b64  = data.get('os_crypt', {}).get('encrypted_key', '')
    if not b64:
        return b''
    raw = base64.b64decode(b64)
    return _dpapi_decrypt(raw[5:])  # 去掉 "DPAPI" 前缀

# ── 解密单条 Cookie ───────────────────────────────────────────────────────────

def _decrypt_value(enc: bytes, key: bytes) -> str:
    if not enc:
        return ''
    if enc[:3] in (b'v10', b'v11'):
        try:
            from Cryptodome.Cipher import AES
        except ImportError:
            try:
                from Crypto.Cipher import AES
            except ImportError:
                sys.exit('缺少依赖，请运行：pip install pycryptodome')
        nonce      = enc[3:15]
        ciphertext = enc[15:-16]
        tag        = enc[-16:]
        cipher = AES.new(key, AES.MODE_GCM, nonce=nonce)
        return cipher.decrypt_and_verify(ciphertext, tag).decode('utf-8', errors='replace')
    else:
        return _dpapi_decrypt(enc).decode('utf-8', errors='replace')

# ── 从单个浏览器提取 ──────────────────────────────────────────────────────────

def extract(browser_name: str, paths: dict) -> list | None:
    cookies_db = paths['cookies']
    if not cookies_db.exists():
        return None  # 未安装此浏览器

    print(f'  [{browser_name}] 正在提取...', flush=True)
    key = _master_key(paths['local_state'])

    # 复制到临时文件，避开浏览器文件锁
    tmp = tempfile.mktemp(suffix='.db')
    try:
        shutil.copy2(cookies_db, tmp)
        con = sqlite3.connect(tmp)
        cur = con.cursor()
        cur.execute('''
            SELECT host_key, name, encrypted_value, path, expires_utc, is_secure
            FROM cookies
            WHERE host_key LIKE ?
        ''', (f'%{TARGET_DOMAIN}',))

        rows = []
        for host, name, enc_val, path, expires_utc, secure in cur.fetchall():
            value = _decrypt_value(enc_val, key)
            # Chrome 纪元：微秒，起点 1601-01-01 → 转 Unix 时间戳
            unix_ts = max(0, (expires_utc - 11644473600_000000) // 1_000000) if expires_utc else 0
            rows.append({
                'domain':             host if host.startswith('.') else host,
                'include_subdomains': 'TRUE' if host.startswith('.') else 'FALSE',
                'path':   path,
                'secure': 'TRUE' if secure else 'FALSE',
                'expires': unix_ts,
                'name':   name,
                'value':  value,
            })
        con.close()
        return rows
    finally:
        try: os.unlink(tmp)
        except: pass

# ── 生成 Netscape 格式 ────────────────────────────────────────────────────────

def to_netscape(cookies: list) -> str:
    header = [
        '# Netscape HTTP Cookie File',
        '# https://curl.haxx.se/rfc/cookie_spec.html',
        '# This is a generated file! Do not edit.',
        '',
    ]
    lines = ['\t'.join([
        c['domain'], c['include_subdomains'], c['path'],
        c['secure'], str(c['expires']), c['name'], c['value'],
    ]) for c in cookies]
    return '\n'.join(header + lines) + '\n'

# ── 主流程 ────────────────────────────────────────────────────────────────────

def main():
    parser = argparse.ArgumentParser(description='从 Chrome/Edge 提取 Bilibili Cookie')
    parser.add_argument('-o', '--output',  default='cookies.txt',
                        help='输出文件路径（默认：cookies.txt）')
    parser.add_argument('-b', '--browser', choices=['auto', 'edge', 'chrome'], default='auto',
                        help='指定浏览器（默认：auto，优先 Edge）')
    args = parser.parse_args()

    print('Bilibili Cookie 提取工具')
    print('─' * 32)

    order = list(BROWSERS.items())
    if args.browser == 'chrome':
        order = [('Chrome', BROWSERS['Chrome'])]
    elif args.browser == 'edge':
        order = [('Edge', BROWSERS['Edge'])]

    cookies = []
    for name, paths in order:
        try:
            result = extract(name, paths)
            if result is None:
                print(f'  [{name}] 未安装，跳过')
            elif result:
                cookies = result
                print(f'  [{name}] 成功提取 {len(result)} 条 Cookie')
                break
            else:
                print(f'  [{name}] 未找到 bilibili.com Cookie（是否已登录？）')
        except Exception as e:
            print(f'  [{name}] 失败：{e}')

    if not cookies:
        print('\n提取失败。请确保：')
        print('  1. 已安装 Chrome 或 Edge')
        print('  2. 已在浏览器中登录 bilibili.com')
        print('  3. 如果失败，也可手动安装扩展 "Get cookies.txt LOCALLY" 导出')
        sys.exit(1)

    out = Path(args.output)
    out.write_text(to_netscape(cookies), encoding='utf-8')
    print(f'\n已保存：{out.resolve()}  （共 {len(cookies)} 条）')

if __name__ == '__main__':
    main()
