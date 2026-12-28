# MECHREVO GM5PGEE — TUXEDO 驱动社区适配

面向 **MECHREVO 旷世 / KUANGSHI Series，主板 GM5PGEE** 的 Linux 硬件控制驱动包。

本项目基于 TUXEDO Computers 开源的 `tuxedo-drivers 4.26.1`，只增加了一个用于让驱动在 `MECHREVO / GM5PGEE` 上通过兼容性检查的 DMI 白名单条件，并附带可直接安装的 DKMS 包、完整源码和安装说明。

GitHub 仓库：<https://github.com/clpsys/mechrevo-gm5pgee-tuxedo-drivers>

> **非官方项目**：本项目与 TUXEDO Computers、MECHREVO 均无隶属或背书关系。`MECHREVO`、`TUXEDO` 等名称仅用于说明硬件兼容范围。内核驱动会直接访问 EC（嵌入式控制器），请仅在明确支持的机型上安装。

---

## 1. 支持范围

| 项目 | 说明 |
|---|---|
| 品牌 / 系列 | MECHREVO KUANGSHI Series（旷世系列） |
| 主板 DMI 名称 | `GM5PGEE` |
| 匹配条件 | `DMI_SYS_VENDOR = MECHREVO` 且 `DMI_BOARD_NAME = GM5PGEE` |
| 测试 BIOS | `N.1.20MRO13` |
| 测试系统 | Ubuntu 26.04.1 LTS，内核 `7.0.0-56-generic` |
| 测试驱动 | `tuxedo-drivers 4.26.1+gm5pgee1` |
| 测试配套 | `tuxedo-control-center 3.2.0`、`lact 0.10.1`、NVIDIA 595.112.07 |
| 其他机型 | 未验证。补丁不会改变其他 DMI 的匹配结果，但其他机型的 EC 能力仍取决于上游驱动 |

**只安装了驱动并不会自动让任意机械革命笔记本变成受支持机型。** 如果你的主板不是 `GM5PGEE`，请先核对上游 TUXEDO 驱动或机械革命 Linux 驱动项目的支持列表。

---

## 2. 为什么需要这个补丁

TUXEDO 的 Linux 驱动通过 `tuxedo_compatibility_check` 模块判断设备是否允许加载。上游 4.26.1 主要接受 `TUXEDO`、`Schenker`、`XMG`、`PCSpecialist` 等 DMI，MECHREVO 的 `GM5PGEE` 会被判定为不兼容，导致：

```text
tuxedo_keyboard: module init
modprobe: ERROR: could not insert 'tuxedo_keyboard': No such device
```

从而无法创建设备节点 `/dev/tuxedo_io`，风扇控制、键盘背光等也随之不可用。

本项目只修改 `tuxedo_compatibility_check/tuxedo_compatibility_check.c`：

```diff
 bool tuxedo_is_compatible(void) {
+    if (dmi_match(DMI_SYS_VENDOR, "MECHREVO") &&
+        dmi_match(DMI_BOARD_NAME, "GM5PGEE"))
+        return true;
+
     if (dmi_check_system(tuxedo_dmi_string_match)
         || (x86_match_cpu(skip_tuxedo_dmi_string_check_match)
         && !x86_match_cpu(force_tuxedo_dmi_string_check_match))) {
```

除这一处放行判断、版本号调整、开机模块加载配置和打包说明外，没有修改上游驱动行为或 EC 参数表。

---

## 3. 本机可用能力

| 功能 | 状态 | 说明 |
|---|---|---|
| 双风扇曲线 / 手动控制 | 可用 | TUXEDO Control Center 识别到 2 个风扇；最低约 25%，支持 0% 停转 |
| 键盘背光 | 可用 | 单区 RGB；亮度 0–4 档，RGB 各 0–255 |
| 独显 cTGP 偏移 | 可用 | TUXEDO 接口报告可用，默认 60 W、最大 95 W；具体稳定性未做长时间烤机验证 |
| 充电模式 | 可用 | 可选 `high_capacity`、`balanced`、`stationary` |
| Fn Lock | 可用 | TCC 检测到支持 |
| NVIDIA 独显 | 可用 | 由 NVIDIA 驱动 + LACT/TCC 管理 |
| TDP / PL1 / PL2 / ODM 性能档 | 不可用 | `GM5PGEE` 不在上游 TDP 表中，TUXEDO IOCTL 返回 `-19 (ENODEV)` |
| 风扇 RPM 回读 | 不可用 | 上游 TUXEDO 接口未向 TCC 暴露该机型的 RPM 读取 |
| 充电起止百分比阈值 | 不可用 | 该机型只暴露充电模式，未暴露百分比阈值 |
| 摄像头开关、显示模式 | 未提供 | 上游接口返回不可用/空列表 |

> 说明：Intel `intel_pstate` 下 `governor=powersave` 是正常的动态调频模式，不等于锁低频；是否偏性能主要由 EPP（例如 `balance_performance` / `performance`）决定。TUXEDO Control Center 与 `power-profiles-daemon` 同时管理 CPU 时可能反复重设 EPP，建议只保留一套 CPU 管理方式。

---

## 4. 发布文件与命名

发布文件统一使用机型前缀 `mechrevo-gm5pgee-tuxedo-drivers`：

| 文件 | 说明 |
|---|---|
| `dist/mechrevo-gm5pgee-tuxedo-drivers_4.26.1+gm5pgee1_all.deb` | Ubuntu/Debian 可直接安装的 DKMS 包 |
| `dist/mechrevo-gm5pgee-tuxedo-drivers-4.26.1+gm5pgee1.tar.gz` | 完整源码、补丁、许可证、文档和通用 DKMS 安装脚本 |
| `dist/SHA256SUMS` | 发布文件 SHA256 校验和 |
| `patches/mechrevo-gm5pgee-compat.patch` | 相对上游 4.26.1 的唯一代码补丁 |
| `src/tuxedo-drivers-4.26.1+gm5pgee1/` | 已应用补丁的 DKMS 源码 |
| `scripts/install-dkms.sh` | 非 Debian 系/源码方式安装脚本 |

> **Debian 包内部名称说明**：`.deb` 的 `Package` 字段仍保留为上游包名 `tuxedo-drivers`，这样它可以作为官方包的直接升级替换，并满足 TUXEDO Control Center 对 `tuxedo-drivers (>= 4.0.0)` 的依赖。机型区分放在发布文件名、仓库名和版本号 `4.26.1+gm5pgee1` 中。

---

## 5. 安装

详细步骤、TUXEDO Control Center 安装、Secure Boot 和卸载见 [INSTALL.md](INSTALL.md)。

最短 Ubuntu 流程：

```bash
sudo apt update
sudo apt install dkms build-essential "linux-headers-$(uname -r)"
sudo apt install ./dist/mechrevo-gm5pgee-tuxedo-drivers_4.26.1+gm5pgee1_all.deb
sudo apt-mark hold tuxedo-drivers
sudo reboot
```

重启后确认：

```bash
uname -r
lsmod | grep -E 'tuxedo_io|uniwill_wmi|tuxedo_keyboard'
ls -l /dev/tuxedo_io
```

安装包会额外写入：

```text
/etc/modules-load.d/tuxedo-gm5pgee.conf
```

内容为 `uniwill_wmi`、`tuxedo_nb02_nvidia_power_ctrl`、`tuxedo_io`，用于开机自动加载 TUXEDO Uniwill 平台模块。

### 从源码安装（其他发行版）

```bash
tar xf dist/mechrevo-gm5pgee-tuxedo-drivers-4.26.1+gm5pgee1.tar.gz
cd mechrevo-gm5pgee-tuxedo-drivers-4.26.1+gm5pgee1
sudo ./scripts/install-dkms.sh
```

需要目标内核的头文件、`dkms`、`make` 和 C 编译器。

---

## 6. 校验与测试

```bash
cd dist
sha256sum -c SHA256SUMS
```

本机验证过：

- 补丁能干净应用到上游 `v4.26.1` 原始源码
- 打补丁后的源码在当前内核 headers 下编译通过
- `.deb` 的 `md5sums` 与包内实际文件一致
- 本机驱动模块加载、`/dev/tuxedo_io` 创建、TCC 识别 2 个风扇和键盘背光
- 键盘背光亮度与 RGB 写入、关闭后恢复默认配置

未验证范围：其他 BIOS/内核/发行版、不同显卡配置、长时间满载散热与 TDP 行为。

---

## 7. 升级、卸载与恢复上游

### 升级本发布包

TUXEDO 官方仓库中的同名包更新后会覆盖本机补丁。安装本包后执行：

```bash
sudo apt-mark hold tuxedo-drivers
```

需要升级上游版本时，建议按以下流程重新生成发布包：

1. 获取新的上游源码（例如 git tag）；
2. 检查 `tuxedo_compatibility_check.c` 的匹配逻辑是否变化；
3. 重新应用 `patches/mechrevo-gm5pgee-compat.patch`；
4. 更新 `dkms.conf` 中的 `PACKAGE_VERSION` 以及 Debian 包的 `DKMS_VERSION`；
5. 重新编译，并在 `GM5PGEE` 实机上验证。

### 卸载并恢复官方包

```bash
sudo apt-mark unhold tuxedo-drivers
sudo apt purge tuxedo-drivers
sudo apt update
sudo apt install tuxedo-drivers
```

如果系统没有添加 TUXEDO 软件源，需要先按 TUXEDO 官方文档配置源，或从源码包重新构建。

---

## 8. 故障排查

| 现象 | 检查 |
|---|---|
| `modprobe: No such device` | 确认主板 DMI 为 `MECHREVO / GM5PGEE`，并用 `modinfo tuxedo_compatibility_check` 检查加载的是不是新编译模块 |
| 模块已编译但加载失败 | Secure Boot 开启时确认 MOK 签名密钥已登记，且模块使用对应密钥签名 |
| 没有 `/dev/tuxedo_io` | `lsmod | grep tuxedo_io`，再检查 `dkms status` 和 `journalctl -k | grep -i tuxedo` |
| TCC 没有风扇/键盘选项 | 确认 `tccd` 运行、模块已加载；TCC 日志：`journalctl -u tccd -b` |
| CPU 显示 `powersave` | 在 Intel HWP 上这是正常动态调频模式，查看 `energy_performance_preference` 确认性能倾向 |
| 更新后功能消失 | 官方包覆盖了补丁；取消 hold 后按上文重新打补丁/打包 |

---

## 9. 上游来源、修改声明与许可证

- 上游仓库：<https://gitlab.com/tuxedocomputers/development/packages/tuxedo-drivers>
- 上游版本：`v4.26.1`，提交 `be20bb8a180ce265f0bf189e9f6e1046bdf908fb`（2026-12-17）
- 本项目修改：
  1. `tuxedo_compatibility_check.c` 增加 `MECHREVO / GM5PGEE` DMI 放行；
  2. 包版本/DKMS 版本改为 `4.26.1+gm5pgee1`；
  3. 增加开机模块加载配置、说明文档和打包脚本。
- 修改日期：2026-12-28
- 上游版权：`Copyright (c) TUXEDO Computers GmbH <tux@tuxedocomputers.com>`
- 许可：**GPL-2.0-or-later**，完整文本见 [LICENSE](LICENSE)，上游版权信息见 [COPYRIGHT](COPYRIGHT)，修改声明见 [NOTICE](NOTICE)。

源代码已随发布物提供，符合 GPL 对衍生作品提供对应源码的要求。仓库中不包含任何原作者的私有密钥、MOK 私钥、EFI 变量、用户配置或设备序列号。

---

## 10. GitHub 发布

- 仓库地址：<https://github.com/clpsys/mechrevo-gm5pgee-tuxedo-drivers>
- Release 页面：<https://github.com/clpsys/mechrevo-gm5pgee-tuxedo-drivers/releases>
- Release 文件位于 `dist/`：`.deb`、源码压缩包和 `SHA256SUMS`
- 安装前请先核对主板 DMI 和发布文件校验和
- 本项目是社区适配版本，不是 TUXEDO 或 MECHREVO 官方发布
