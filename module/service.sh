#!/system/bin/sh
# GooglePasskeyRedirect - KernelSU / Magisk module
# Keeps Android Credential Manager and Autofill on Google and removes the Xiaomi
# Password Vault from the passkey / autofill roles. Runs as root after every boot.

MODDIR=${0%/*}
LOG="$MODDIR/service.log"
GMS_PASSKEY="com.google.android.gms/.auth.api.credentials.credman.service.PasswordAndPasskeyService"
GMS_AUTOFILL="com.google.android.gms/com.google.android.gms.autofill.service.AutofillService"

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> "$LOG"; }

# Wait until Android has finished booting (SettingsProvider / PackageManager ready).
i=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ "$i" -lt 90 ]; do
    sleep 2
    i=$((i + 1))
done
sleep 5

apply() {
    settings put secure credential_service "$GMS_PASSKEY"
    settings put secure credential_service_primary "$GMS_PASSKEY"
    settings put secure autofill_service "$GMS_AUTOFILL"

    # Remove Xiaomi Password Vault from the passkey and autofill roles only.
    # The app itself stays installed; its other features are untouched.
    for c in \
        "com.miui.passwords/.newautofill.MiuiAutofillService" \
        "com.miui.passwords/.credential.provider.XiaomiCredentialProviderService"
    do
        pm disable --user 0 "$c" >/dev/null 2>&1
    done
}

: > "$LOG"
apply
log "boot applied: credential_service=$(settings get secure credential_service)"
log "credential_service_primary=$(settings get secure credential_service_primary)"
log "autofill_service=$(settings get secure autofill_service)"
exit 0
