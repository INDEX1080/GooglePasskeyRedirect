# GooglePasskeyRedirect

![Version](https://img.shields.io/badge/version-v1.0-blue)
![OS](https://img.shields.io/badge/OS-HyperOS%204%20(Android%2017)-orange)
![Root](https://img.shields.io/badge/root-KernelSU%20%7C%20Magisk%20%2B%20LSPosed-green)

面向国行 **HyperOS 4（Android 17，测试机型 Xiaomi 15 Pro `haotian`）** 的模块化方案：将系统的**通行密钥（Passkey / 密码金钥）与自动填充**从「小米密码箱」切换至 **Google 密码管理器（GMS）**，并防止小米手机管家将配置静默回写。

> [!NOTE]
> 上游 LSPosed 模块 [HyperNative](https://github.com/freefrank/hypernative) 未附带开源协议，本仓库**不包含**其 APK 或源码副本（详情与校验值见 [hypernative/UPSTREAM.md](hypernative/UPSTREAM.md)）。使用前请自行前往 [freefrank/hypernative Releases](https://github.com/freefrank/hypernative/releases/tag/v1.6) 下载 `hypernative-v1.6.apk`。

---

## 问题根因

1. **国行 ROM 将凭据提供器写死为小米组件**：`credential_service` 与 `credential_service_primary` 默认固定为 `com.miui.contentcatcher` 与 `com.miui.passwords`，Google 的 `PasswordAndPasskeyService` 不在白名单内，导致 Outlook 等应用调用通行密钥时卡白屏、无法拉起 Google 验证界面。
2. **手机管家持续回写设置**：`com.miui.securitycenter` 会主动重置 `autofill_service`、`credential_service` 与 `credential_service_primary`，单纯通过 `settings put` 修改无法持久生效。
3. **OEM 凭据选择界面与跨设备 Passkey 指向缺失**：国行 HyperOS 留空了相关 OEM 组件，需要通过 HyperNative 指向 GMS 的 `CredentialChooserActivity` 与 `RemoteService`。

---

## 方案组成

| 组件 | 类型 | 作用 |
| :--- | :--- | :--- |
| **GooglePasskeyRedirect**（本项目） | KernelSU / Magisk 模块 | 开机将 3 项 provider 设置固定为 GMS，仅禁用小米密码箱的自动填充与凭据提供器两个组件；支持 KernelSU Action 按钮即时重应用与 `updateJson` 在线更新 |
| **HyperNative v1.6**（上游第三方） | LSPosed 模块 | 拦截手机管家回写设置；将系统凭据选择器与跨设备 Passkey 指向 GMS；在系统设置中列出全部提供方 |
| [scripts/install.sh](scripts/install.sh) | 安装脚本 | 一键安装 APK、刷入 KSU 模块、写入 LSPosed 作用域并应用设置 |
| [scripts/restore.sh](scripts/restore.sh) | 恢复脚本 | 恢复安装前的原始凭据设置并重新启用小米密码箱组件 |

### 模块开机执行内容（[module/service.sh](module/service.sh)）

待 `sys.boot_completed=1` 后执行（日志写入 `/data/adb/modules/google_passkey_redirect/service.log`）：

```sh
settings put secure credential_service         com.google.android.gms/.auth.api.credentials.credman.service.PasswordAndPasskeyService
settings put secure credential_service_primary com.google.android.gms/.auth.api.credentials.credman.service.PasswordAndPasskeyService
settings put secure autofill_service           com.google.android.gms/com.google.android.gms.autofill.service.AutofillService
pm disable --user 0 com.miui.passwords/.newautofill.MiuiAutofillService
pm disable --user 0 com.miui.passwords/.credential.provider.XiaomiCredentialProviderService
```

---

## 快速安装

### 方式一：管理器手动安装（推荐）

1. 前往 [Releases](https://github.com/INDEX1080/GooglePasskeyRedirect/releases) 下载 `GooglePasskeyRedirect-v1.0.zip`，在 **KernelSU / Magisk** 管理器中刷入。
2. 前往 [freefrank/hypernative Releases](https://github.com/freefrank/hypernative/releases/tag/v1.6) 下载并安装 `hypernative-v1.6.apk`。
3. 在 **LSPosed 管理器** 中启用 **HyperNative**，勾选以下 5 个作用域：
   - `系统框架 (system)`
   - `设置 (com.android.settings)`
   - `手机管家 (com.miui.securitycenter)`
   - `扫一扫 (com.xiaomi.scanner)`
   - `设置存储 (com.android.providers.settings)`
4. 重启手机生效。

### 方式二：脚本一键安装（Termux / Shell）

将上游 `hypernative-v1.6.apk` 放入 `hypernative/` 目录后，在普通用户 Shell 中运行（脚本内部按需调用 `su`）：

```sh
sh scripts/build-module.sh
sh scripts/install.sh
# 重启手机
```

> [!TIP]
> 若使用 `pm install` 手动安装 APK，需先复制到 `/data/local/tmp/` 再安装（`system_server` 无法直接读取 `/storage/emulated/0` FUSE 路径）。

---

## 生效验证

重启后可执行以下命令核对状态：

```sh
# 1. 确认 3 项 provider 均保持为 Google GMS
su -c 'settings get secure credential_service; settings get secure credential_service_primary; settings get secure autofill_service'

# 2. 确认小米密码箱仅上述两个组件处于 disabled 状态
su -c 'dumpsys package com.miui.passwords | grep -E "lastDisabledCaller"'

# 3. 查看开机应用日志
su -c 'cat /data/adb/modules/google_passkey_redirect/service.log'
```

最后在 Outlook 等支持 Passkey 的应用中测试登录，应正常弹出 Google 通行密钥验证界面并完成登录。

---

## 恢复与卸载

```sh
# 恢复原始凭据设置并重新启用小米密码箱组件
sh scripts/restore.sh

# 卸载模块与应用后重启
su -c "ksud module uninstall google_passkey_redirect"
su -c "pm uninstall pro.dotslash.hypernative"
```

---

## 目录结构

```text
GooglePasskeyRedirect/
├── README.md
├── CHANGELOG.md
├── update.json                     # KernelSU 在线更新清单
├── module/                         # KernelSU 模块源码
│   ├── module.prop
│   ├── service.sh                  # 开机应用脚本
│   └── action.sh                   # KernelSU Action 按钮
├── scripts/
│   ├── build-module.sh             # 重新打包 dist/GooglePasskeyRedirect-v1.0.zip
│   ├── install.sh                  # 一键安装脚本
│   ├── restore.sh                  # 恢复脚本
│   └── enable_hypernative.py       # 自动写入 LSPosed modules_config.db 作用域
└── hypernative/
    └── UPSTREAM.md                 # 上游 HyperNative v1.6 信息、SHA-256 与 Hook 清单
```

---

## 注意事项与副作用

- **保留小米密码箱数据**：本模块仅禁用小米密码箱的**自动填充服务**与**凭据提供器服务**两个组件，不卸载 App、不清除已有密码或 Wi-Fi 同步数据。
- **HyperNative 默认开关**：HyperNative 默认还会将文件选择器切回原生 DocumentsUI 并防止扫一扫拦截 FIDO 二维码；如不需要原生文件选择器，可在 HyperNative App 内单独关闭「使用原生文件选择器」。
- **单用 KSU 模块的限制**：若不安装 HyperNative 仅保留本模块，仍可在开机或点击 Action 按钮时切回 Google，但缺少拦截手机管家回写与 GMS 凭据选择界面的保护。
- **ROM 更新兼容**：若后续系统升级恢复了 AOSP 原生行为，本模块依然安全，仅显式将凭据提供器保持为 Google。
