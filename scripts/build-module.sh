#!/system/bin/sh
# Rebuild the KernelSU module zip from module/ (source of truth).
set -eu
BASE="$(cd "$(dirname "$0")/.." && pwd)"
cd "$BASE/module"
rm -f ../dist/GooglePasskeyRedirect-v1.0.zip
zip -q -r ../dist/GooglePasskeyRedirect-v1.0.zip module.prop service.sh action.sh
unzip -l ../dist/GooglePasskeyRedirect-v1.0.zip
