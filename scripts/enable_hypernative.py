#!/usr/bin/env python3
"""Register/enable HyperNative in the LSPosed modules_config.db.

Usage: enable_hypernative.py <modules_config.db> <hypernative-apk-path>

Run while lspd is stopped (or before reboot); idempotent. Only touches rows for
pro.dotslash.hypernative.
"""
import sqlite3
import sys

PKG = "pro.dotslash.hypernative"
SCOPES = [
    "system",                       # system_server: chooser UI / hybrid passkey
    "com.android.settings",         # show all credential providers in Settings
    "com.miui.securitycenter",      # block resetting provider settings
    "com.xiaomi.scanner",           # do not swallow FIDO QR codes
    "com.android.providers.settings",  # allow reading hidden credential keys
]


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    db_path, apk_path = sys.argv[1], sys.argv[2]
    con = sqlite3.connect(db_path, timeout=30)
    cur = con.cursor()
    cur.execute("BEGIN IMMEDIATE")
    cur.execute(
        "INSERT INTO modules(module_pkg_name, apk_path) VALUES(?, ?) "
        "ON CONFLICT(module_pkg_name) DO UPDATE SET apk_path=excluded.apk_path",
        (PKG, apk_path),
    )
    cur.execute(
        "INSERT INTO modules_state(module_pkg_name, user_id, enabled, scope_request_blocked) "
        "VALUES(?, 0, 1, 0) "
        "ON CONFLICT(module_pkg_name, user_id) DO UPDATE SET "
        "enabled=excluded.enabled, scope_request_blocked=excluded.scope_request_blocked",
        (PKG,),
    )
    cur.execute("DELETE FROM scope WHERE module_pkg_name = ?", (PKG,))
    cur.executemany(
        "INSERT OR IGNORE INTO scope(module_pkg_name, app_pkg_name, user_id) VALUES(?, ?, 0)",
        [(PKG, s) for s in SCOPES],
    )
    con.commit()
    print("module :", cur.execute("SELECT * FROM modules WHERE module_pkg_name=?", (PKG,)).fetchall())
    print("state  :", cur.execute("SELECT * FROM modules_state WHERE module_pkg_name=?", (PKG,)).fetchall())
    print("scopes :", cur.execute("SELECT app_pkg_name FROM scope WHERE module_pkg_name=? ORDER BY app_pkg_name", (PKG,)).fetchall())
    print("integrity:", cur.execute("PRAGMA integrity_check").fetchone())
    cur.execute("PRAGMA wal_checkpoint(TRUNCATE)")
    con.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
