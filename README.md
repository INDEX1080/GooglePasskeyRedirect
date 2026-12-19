# GooglePasskeyRedirect

![Version](https://img.shields.io/badge/version-v1.0-blue)
![OS](https://img.shields.io/badge/OS-HyperOS%204%20(Android%2017)-orange)
![Root](https://img.shields.io/badge/root-KernelSU%20%7C%20Magisk%20%2B%20LSPosed-green)

在 HyperOS 4（Android 17，haotian，KernelSU + LSPosed 2.2.2）上，把**通行密钥（Passkey / 密码金钥）与自动填充**从「小米密码箱」切到 Google 密码管理器，并防止手机管家把配置改回小米。做成可重复安装的模块化方案。

> [!NOTE]
> 上游 LSPosed 模块 [HyperNative](https://github.com/freefrank/hypernative) 未附带开源协议，本仓库**不包含**其 APK 或源码副本（详情见 [hypernative/UPSTREAM.md](hypernative/UPSTREAM.md)）；使用前请自行前往 [freefrank/hypernative Releases](https://github.com/freefrank/hypernative/releases/tag/v1.6) 下载 `hypernative-v1.6.apk` 放入 `hypernative/` 目录或直接安装。

## 根因（2026-12-19 定位）

1. **国行系统把凭据提供器白名单写死为小米组件。** 本机原始值为：
   - `credential_service` 与 `credential_service_primary` 都是
     `com.miui.contentcatcher/com.miui.credential.provider.XiaomiCredentialProviderService:com.miui.passwords/com.miui.passwords.credential.provider.XiaomiCredentialProviderService`
   - Google 的 `com.google.android.gms/.auth.api.credentials.credman.service.PasswordAndPasskeyService` 不在白名单中。
   - 因此 Outlook 等应用请求通行密钥时，Android Credential Manager 只能落到小米密码箱；小米组件给不出 Google 的通行密钥，表现为「卡在白屏、拉不起 Google 验证界面」。
2. **手机管家会回写设置。** `com.miui.securitycenter`（MIUI 安全中心 APK 内可见这些键）会写回 `autofill_service`、`credential_service`、`credential_service_primary`，所以只改设置「锁不住」，设置界面里也关不掉小米密码箱。
3. **系统凭据选择界面与跨设备 passkey 的 OEM 指向缺失。** HyperOS 国行把 OEM 组件留空；HyperNative 将其指向 GMS 的 `CredentialChooserActivity`，并将跨设备 passkey 服务指向 GMS `RemoteService`。

## 已验证结论

- **仅修改** `credential_service` 与 `credential_service_primary` 为 Google 的 `PasswordAndPasskeyService` 后，**用户实测 Outlook 的通行密钥登录从白屏变为正常弹出 Google 验证并完成登录**（2026-12-19）。
- 修改后查询：
  - `android.service.autofill.AutofillService`：只剩 GMS、CredentialManager 自动填充、Edge（小米密码箱的自动填充服务已消失）。
  - `android.service.credentials.CredentialProviderService`：只剩 GMS 与 Edge（小米密码箱的凭据提供器已消失）。
- 已禁用的小米组件（只禁用这两个组件，不动密码箱 App 本体、数据、Wi-Fi 密码同步等其他功能）：
  - `com.miui.passwords/.newautofill.MiuiAutofillService`
  - `com.miui.passwords/.credential.provider.XiaomiCredentialProviderService`
  - `com.miui.contentcatcher` 在 `credential_service` 里声明的组件在本机 manifest 中并不存在，无需处理。

## 方案组成

| 组件 | 类型 | 作用 |
| --- | --- | --- |
| **HyperNative v1.6**（上游开源，未修改） | LSPosed 模块 | 阻止手机管家回写三个 provider 设置；凭据选择界面改用 GMS；跨设备 passkey 走 GMS；设置页列出全部提供方 |
| **GooglePasskeyRedirect v1.0**（本项目） | KernelSU 模块 | 每次开机后把三个 provider 设置固定为 Google；禁用小米密码箱的两个组件；支持 KernelSU 动作按钮随时重应用 |
| `scripts/install.sh` | 安装脚本 | 一键安装 APK、KSU 模块、写 LSPosed 配置、写设置 |
| `scripts/restore.sh` | 恢复脚本 | 恢复安装前的凭据设置并重新启用小米组件 |

### KernelSU 模块做的事（`module/service.sh`）

开机完成（`sys.boot_completed=1`）后：

```sh
settings put secure credential_service        com.google.android.gms/.auth.api.credentials.credman.service.PasswordAndPasskeyService
settings put secure credential_service_primary com.google.android.gms/.auth.api.credentials.credman.service.PasswordAndPasskeyService
settings put secure autofill_service          com.google.android.gms/com.google.android.gms.autofill.service.AutofillService
pm disable --user 0 com.miui.passwords/.newautofill.MiuiAutofillService
pm disable --user 0 com.miui.passwords/.credential.provider.XiaomiCredentialProviderService
```

日志写到 `/data/adb/modules/google_passkey_redirect/service.log`。安装后首次重启会从 `modules_update` 生效。

## 两个模块的源码

- **LSPosed 模块 HyperNative v1.6（上游）**：源码已解压到 [hypernative/source/hypernative-1.6](hypernative/source/hypernative-1.6)，与压缩归档 `hypernative/upstream-source-v1.6.zip` 内容一致、未做任何修改。
  - Hook 与 UI 源码：`src/pro/dotslash/hypernative/Hook.java`、`MainActivity.java`、`PasswordsActivity.java`、`Prefs.java`
  - 清单/资源/构建：`AndroidManifest.xml`、`res/`、`build.sh`、`mkxml.py`、`tools/make_icons.py`（原始构建依赖 JDK + Android SDK + Xposed API，本机未重新构建，直接使用上游 v1.6 APK）
  - 上游 README 也在该目录内：`README.md`
- **KernelSU 模块 GooglePasskeyRedirect v1.0（本项目）**：源码在 [module/](module)
  - `module.prop`、`service.sh`（开机固定 Google 提供器 + 禁用小米两个组件）、`action.sh`（KernelSU 动作按钮）
  - 重新打包：`sh scripts/build-module.sh` → 生成 `dist/GooglePasskeyRedirect-v1.0.zip`
- **安装/恢复辅助源码**：`scripts/install.sh`、`scripts/restore.sh`、`scripts/enable_hypernative.py`

## 本机当前状态（重启生效前）

- HyperNative v1.6 已安装（包名 `pro.dotslash.hypernative`）；LSPosed 数据库已写入：
  - `modules_state`: `enabled=1, scope_request_blocked=0`
  - `scope`: `system`、`com.android.settings`、`com.miui.securitycenter`、`com.xiaomi.scanner`、`com.android.providers.settings`
  - `PRAGMA integrity_check` = `ok`
- KernelSU 模块 `google_passkey_redirect` 已安装：`ksud module list` 显示 `enabled=true, update=true`（完整文件在 `/data/adb/modules_update/google_passkey_redirect`，重启后生效）。
- `lspctl stop` 已执行（修改 LSPosed 数据库时避免并发写入）；重启后守护进程会自动恢复。
- **需要重启手机一次**，HyperNative 与 KernelSU 模块才会加载。

## 重启后验证（待做）

1. `su -c 'settings get secure credential_service; settings get secure credential_service_primary; settings get secure autofill_service'` 仍为 Google 的值。
2. `su -c 'dumpsys package com.miui.passwords' | grep -E 'lastDisabledCaller'` 仍显示两个组件为 disabled。
3. `su -c 'lspctl status'` 守护进程恢复；`su -c 'cat /data/adb/modules/google_passkey_redirect/service.log'` 有 `boot applied:` 记录。
4. （可选）`su -c 'logcat -d -s HyperNative'` 或 `/data/adb/lspd/log/` 确认 HyperNative 已加载到 system_server / 手机管家。
5. Outlook 再次用通行密钥/密码金钥登录，能弹出 Google 验证并完成登录。

## 目录结构

```
GooglePasskeyRedirect/
├── README.md
├── module/                         # KernelSU 模块源码
│   ├── module.prop
│   ├── service.sh                  # 开机应用（等待 boot_completed）
│   └── action.sh                   # KernelSU 动作按钮
├── scripts/
│   ├── install.sh                  # 一键安装（在 Termux/DSH bash 中以普通用户运行）
│   ├── restore.sh                  # 恢复安装前设置
│   ├── build-module.sh             # 从 module/ 重新打包 dist zip
│   └── enable_hypernative.py       # 写入 LSPosed modules_config.db
├── hypernative/
│   ├── hypernative-v1.6.apk        # 上游 v1.6 APK（原样）
│   ├── upstream-source-v1.6.zip    # 上游 v1.6 源码归档（原样）
│   ├── source/hypernative-1.6/     # 上游 v1.6 源码（已解压，原样）
│   └── UPSTREAM.md                 # 上游信息、SHA-256、使用的 Hook
├── backups/
│   ├── credential-settings-backup-20261219.txt
│   └── lspd_db/                    # 修改前的 LSPosed modules_config.db（含 WAL/SHM）
└── dist/
    └── GooglePasskeyRedirect-v1.0.zip   # 可直接装进 KernelSU 的模块包
```

## 重装 / 迁移（同型号、已 root + LSPosed）

在 Termux / DSH 的 bash 里（不要整段用 `su`，脚本内部会按需调用 `su`）：

```sh
cd /storage/emulated/0/GooglePasskeyRedirect
sh scripts/install.sh
# 重启手机
```

手工安装等价步骤：

```sh
su -c "cp /storage/emulated/0/GooglePasskeyRedirect/hypernative/hypernative-v1.6.apk /data/local/tmp/h.apk && pm install -r /data/local/tmp/h.apk"
su -c "ksud module install /storage/emulated/0/GooglePasskeyRedirect/dist/GooglePasskeyRedirect-v1.0.zip"
# 在 LSPosed 中启用 HyperNative 并勾选 5 个作用域（系统框架、设置、手机管家、扫一扫、设置存储），或运行：
sh /storage/emulated/0/GooglePasskeyRedirect/scripts/install.sh
```

> 说明：`pm install` 必须先把 APK 放到 `/data/local/tmp`，因为 system_server 不能读取 `/storage/emulated/0`（fuse）下的文件。

## 恢复 / 卸载

```sh
# 恢复安装前的凭据设置并重新启用小米组件
cd /storage/emulated/0/GooglePasskeyRedirect && sh scripts/restore.sh
# 让改动不被开机模块覆盖：
su -c "ksud module uninstall google_passkey_redirect"
su -c "pm uninstall pro.dotslash.hypernative"
# 重启
```

恢复后的原始值：

- `credential_service` = `com.miui.contentcatcher/com.miui.credential.provider.XiaomiCredentialProviderService:com.miui.passwords/com.miui.passwords.credential.provider.XiaomiCredentialProviderService`
- `credential_service_primary` = 同上
- `autofill_service` = `com.google.android.gms/com.google.android.gms.autofill.service.AutofillService`

LSPosed 数据库备份在 `backups/lspd_db/`；如需完全回滚可停掉 lspd 后把 `modules_config.db*` 拷回 `/data/adb/lspd/config/`。

## 注意与副作用

- **HyperNative 的所有开关默认开启**，因此除了通行密钥/凭据相关修复，还会把「打开文件」从小米文件管理改回 Android 原生 DocumentsUI，并让扫一扫不拦截 FIDO 二维码。若不需要原生文件选择器，可打开 **HyperNative** App 关闭「使用原生文件选择器」（其他开关保持开启即可）。
- HyperNative 是第三方开源 LSPosed 模块（freefrank/hypernative），本目录的 APK 与源码归档为上游 v1.6 原样文件；上游仓库未见 LICENSE 文件，版权归作者所有。只应在本机使用；若不想使用第三方模块，可卸掉它并保留本项目 KernelSU 模块——但这样缺少「阻止手机管家回写 / 使用 GMS 选择界面 / 跨设备 passkey 走 GMS」的保护，手机管家可能会在以后把设置改回小米。
- 本模块只禁用小米密码箱的**自动填充服务**与**凭据提供器服务**两个组件，不卸载 App、不清数据；密码箱内已有数据仍保留在 App 里。
- 若以后通过系统更新或恢复出厂导致模块丢失，重新安装 `dist/GooglePasskeyRedirect-v1.0.zip` 并重新启用 HyperNative 即可；开机脚本会自动重写设置。
- 若小米在未来的 ROM 中把行为改回 AOSP（不再写死 provider），本模块仍然安全：只是把凭据提供器显式固定为 Google。
