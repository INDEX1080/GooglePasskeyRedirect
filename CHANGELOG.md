## v1.0

- 将 `credential_service`、`credential_service_primary` 与 `autofill_service` 开机固定为 Google 密码管理器（GMS）
- 仅禁用小米密码箱的自动填充与凭据提供器两个组件（保留密码箱本体与已有数据）
- 支持 KernelSU Action 按钮即时重新应用与 `scripts/install.sh` / `scripts/restore.sh` 一键安装与回滚
- 支持 KernelSU `updateJson` 在线更新检查
