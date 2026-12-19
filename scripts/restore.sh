#!/system/bin/sh
# Revert to the pre-install provider settings and re-enable Xiaomi components.
# Run in Termux / DSH bash (not as root). After this, uninstall the KernelSU
# module or it will re-apply on the next boot:
#   su -c "ksud module uninstall google_passkey_redirect"
set -eu

ORIG_CRED='com.miui.contentcatcher/com.miui.credential.provider.XiaomiCredentialProviderService:com.miui.passwords/com.miui.passwords.credential.provider.XiaomiCredentialProviderService'
GMS_AUTOFILL='com.google.android.gms/com.google.android.gms.autofill.service.AutofillService'

su -c "settings put secure credential_service '$ORIG_CRED'"
su -c "settings put secure credential_service_primary '$ORIG_CRED'"
su -c "settings put secure autofill_service '$GMS_AUTOFILL'"
su -c 'pm enable --user 0 com.miui.passwords/.newautofill.MiuiAutofillService'
su -c 'pm enable --user 0 com.miui.passwords/.credential.provider.XiaomiCredentialProviderService'

echo "Restored pre-install credential settings and re-enabled Xiaomi components."
echo "To remove the KernelSU module : su -c 'ksud module uninstall google_passkey_redirect'"
echo "To remove HyperNative (LSPosed): su -c 'pm uninstall pro.dotslash.hypernative'"
echo "Then reboot."
