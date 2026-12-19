#!/system/bin/sh
# KernelSU Manager "action" button: re-apply the module settings immediately.
MODDIR=${0%/*}
exec sh "$MODDIR/service.sh"
