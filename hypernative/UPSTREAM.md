# HyperNative (upstream, unmodified)

- Author / repository: freefrank — https://github.com/freefrank/hypernative
- Release: v1.6 — https://github.com/freefrank/hypernative/releases/tag/v1.6
- APK asset: https://github.com/freefrank/hypernative/releases/download/v1.6/hypernative-v1.6.apk
- APK SHA-256: `ee440f1434a9e3339fcf3e6488e7f3040585f34964e6ee94e9059e796bc73867` (46075 bytes)
- Source archive: `upstream-source-v1.6.zip` (tags/v1.6 archive, unchanged)
- Source archive SHA-256: `54559e24d12d658e20ebc39815f1b72d24638324783ea59bddd07780c49968b0`
- Extracted source: `source/hypernative-1.6/` (33 files, unchanged; hooks/UI in `src/pro/dotslash/hypernative/`, build with `build.sh` + `mkxml.py`)
- Downloaded: 2026-12-19
- License: no LICENSE file is present in the v1.6 source archive / repository; all rights remain with the author. Included here only as the exact binary/source used on this phone.

## What this project relies on

Hooks used (all default-enabled in HyperNative):

| Process | Hook | Purpose |
| --- | --- | --- |
| system_server | `android.credentials.selection.IntentFactory.getOemOverrideComponentName` | Use GMS `CredentialChooserActivity` as the credential chooser UI |
| system_server | `com.android.server.credentials.RequestSession` constructor (`mHybridService`) | Cross-device passkey via GMS `RemoteService` |
| com.miui.securitycenter | `Settings.Secure.putString` / `putStringForUser` | Drop writes that reset `autofill_service`, `credential_service`, `credential_service_primary` to Xiaomi |
| com.android.settings | `DefaultCombinedPreferenceController`, `DefaultCombinedPicker`, `onLeftSideClicked` | Show all credential providers and allow choosing them |

HyperNative also restores the native DocumentsUI file picker (toggle "使用原生文件选择器" in its app UI if unwanted) and stops Xiaomi Scanner from swallowing FIDO QR codes.
