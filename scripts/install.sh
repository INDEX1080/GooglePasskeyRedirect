#!/system/bin/sh
# GooglePasskeyRedirect installer (run in Termux / DSH bash, NOT as root).
# It calls su only for the steps that need root. Reboot is required afterwards.
set -eu

BASE="$(cd "$(dirname "$0")/.." && pwd)"
APK="$BASE/hypernative/hypernative-v1.6.apk"
ZIP="$BASE/dist/GooglePasskeyRedirect-v1.0.zip"
PKG="pro.dotslash.hypernative"
GMS_PASSKEY="com.google.android.gms/.auth.api.credentials.credman.service.PasswordAndPasskeyService"
GMS_AUTOFILL="com.google.android.gms/com.google.android.gms.autofill.service.AutofillService"

[ -f "$APK" ] || { echo "missing $APK"; exit 1; }
[ -f "$ZIP" ] || { echo "missing $ZIP"; exit 1; }

echo "[1/4] Install HyperNative APK (LSPosed module)"
# system_server cannot read /storage/emulated/0 (fuse); stage the APK in /data/local/tmp first.
su -c "cp '$APK' /data/local/tmp/hypernative.apk && pm install -r /data/local/tmp/hypernative.apk && rm -f /data/local/tmp/hypernative.apk"
PKG_PATH="$(su -c "pm path $PKG" | head -n 1 | cut -d: -f2)"
[ -n "$PKG_PATH" ] || { echo "HyperNative install failed"; exit 1; }
echo "      apk: $PKG_PATH"

echo "[2/4] Install KernelSU module (active after reboot)"
su -c "cp '$ZIP' /data/local/tmp/google_passkey_redirect.zip && ksud module install /data/local/tmp/google_passkey_redirect.zip && rm -f /data/local/tmp/google_passkey_redirect.zip"

echo "[3/4] Enable HyperNative in LSPosed (enabled + 5 scopes)"
su -c "lspctl stop" 2>/dev/null || true
TMP="$BASE/.install_tmp"
rm -rf "$TMP"; mkdir -p "$TMP"
su -c "cp /data/adb/lspd/config/modules_config.db '$TMP/' && cp /data/adb/lspd/config/modules_config.db-wal '$TMP/' 2>/dev/null; cp /data/adb/lspd/config/modules_config.db-shm '$TMP/' 2>/dev/null; chmod 666 '$TMP'/*"
python3 "$BASE/scripts/enable_hypernative.py" "$TMP/modules_config.db" "$PKG_PATH"
su -c "cp '$TMP'/modules_config.db* /data/adb/lspd/config/ && chown root:root /data/adb/lspd/config/modules_config.db* && chmod 600 /data/adb/lspd/config/modules_config.db*"
rm -rf "$TMP"

echo "[4/4] Write current settings now (module re-applies them on every boot)"
su -c "settings put secure credential_service '$GMS_PASSKEY'"
su -c "settings put secure credential_service_primary '$GMS_PASSKEY'"
su -c "settings put secure autofill_service '$GMS_AUTOFILL'"
for c in com.miui.passwords/.newautofill.MiuiAutofillService com.miui.passwords/.credential.provider.XiaomiCredentialProviderService; do
    su -c "pm disable --user 0 '$c'" 2>/dev/null || true
done

echo "Done. Reboot the phone to activate HyperNative and the KernelSU module."
