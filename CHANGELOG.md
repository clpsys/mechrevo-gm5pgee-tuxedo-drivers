# 变更记录

## 4.26.1+gm5pgee1 — 2026-12-28

- 基于上游 `tuxedo-drivers v4.26.1`（提交 `be20bb8a180ce265f0bf189e9f6e1046bdf908fb`）
- 在 `tuxedo_compatibility_check.c` 中为 `MECHREVO / GM5PGEE` 增加 DMI 放行条件
- DKMS 包版本改为 `4.26.1+gm5pgee1`
- 增加 `/etc/modules-load.d/tuxedo-gm5pgee.conf`，开机加载 `uniwill_wmi`、`tuxedo_nb02_nvidia_power_ctrl`、`tuxedo_io`
- 增加 Debian 安装包、完整源码包、补丁、SHA256 校验和与安装文档
- 在 Ubuntu 26.04.1 / 内核 `7.0.0-56-generic` / TCC 3.2.0 上完成本机模块加载、设备节点、键盘背光和风扇识别验证
- 已知限制：`GM5PGEE` 不提供 TDP/ODM 性能档、风扇 RPM 回读和充电百分比阈值
