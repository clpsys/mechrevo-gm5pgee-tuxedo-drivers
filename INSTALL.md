# 安装与维护说明

本文适用于 `mechrevo-gm5pgee-tuxedo-drivers 4.26.1+gm5pgee1`。安装前请先确认主板为 `MECHREVO / GM5PGEE`：

仓库：<https://github.com/clpsys/mechrevo-gm5pgee-tuxedo-drivers>

```bash
for f in sys_vendor product_name board_name bios_version; do
  printf '%s: ' "$f"
  cat "/sys/class/dmi/id/$f" 2>/dev/null
done
```

预期至少包含：

```text
sys_vendor: MECHREVO
board_name: GM5PGEE
```

其他主板不建议直接安装本发布包。

---

## 1. Ubuntu / Debian 安装

### 1.1 安装编译依赖

DKMS 需要目标内核的头文件：

```bash
sudo apt update
sudo apt install dkms build-essential "linux-headers-$(uname -r)"
```

如果系统当前内核没有对应的 `linux-headers-$(uname -r)` 包，请先更新系统或安装可用 headers，再继续。

### 1.2 安装驱动包

```bash
cd dist
sha256sum -c SHA256SUMS
sudo apt install ./mechrevo-gm5pgee-tuxedo-drivers_4.26.1+gm5pgee1_all.deb
```

检查 DKMS：

```bash
dkms status | grep tuxedo-drivers
```

### 1.3 防止官方仓库包覆盖补丁

```bash
sudo apt-mark hold tuxedo-drivers
```

这能防止 `apt upgrade` 自动用 TUXEDO 官方 `tuxedo-drivers` 覆盖 `GM5PGEE` 补丁。要升级到新上游版本时，请按下文“升级与重新打包”重新处理。

### 1.4 重启并验证

```bash
sudo reboot
```

重启后：

```bash
uname -r
lsmod | grep -E 'tuxedo_io|uniwill_wmi|tuxedo_keyboard|tuxedo_nb02'
ls -l /dev/tuxedo_io
```

正常应看到 `tuxedo_keyboard`、`uniwill_wmi`、`tuxedo_io` 等模块，以及字符设备 `/dev/tuxedo_io`。

---

## 2. 安装图形控制界面 TUXEDO Control Center

本发布包只包含内核驱动。Ubuntu 上可以安装 TUXEDO Control Center（TCC）：

```bash
sudo apt install ./tuxedo-archive-keyring_2024.04.01~tux1_all.deb
# 注意：下面的 resolute 对应 Ubuntu 26.04；请按 lsb_release -cs 的结果替换
echo "deb https://deb.tuxedocomputers.com/ubuntu resolute main" | \
  sudo tee /etc/apt/sources.list.d/tuxedo-computers.list
sudo apt update
sudo apt install tuxedo-control-center
sudo systemctl enable --now tccd
```

如果还没有 keyring deb，可按 TUXEDO 官方说明下载：

```bash
curl -fL -o /tmp/tuxedo-archive-keyring.deb \
  "https://deb.tuxedocomputers.com/ubuntu/pool/main/t/tuxedo-archive-keyring/tuxedo-archive-keyring_2024.04.01~tux1_all.deb"
sudo apt install /tmp/tuxedo-archive-keyring.deb
```

启动：

```bash
tuxedo-control-center &
```

查看日志和确认功能：

```bash
systemctl status tccd --no-pager
journalctl -u tccd -b --no-pager | tail -50
```

本机在 TCC 3.2.0 下识别到：

- 2 个风扇，可编辑风扇曲线；
- 键盘背光，亮度 0–4 档，单区 RGB；
- 充电模式；
- 独显 cTGP 控制接口；
- Fn Lock。

已知不可用或未暴露：

- TDP / PL1 / PL2 / ODM 性能模式（`GM5PGEE` 不在上游 TDP 表中）；
- 风扇 RPM 回读；
- 充电百分比阈值；
- 摄像头开关；
- 显示模式列表。

---

## 3. Secure Boot

开启 Secure Boot 时，DKMS 模块必须由系统信任的密钥签名。安装过程会使用发行版配置的 DKMS 密钥（Ubuntu 通常是 `/var/lib/shim-signed/mok/MOK.*`）签名。

如果 `modprobe` 报 `Key was rejected by service` 或模块未加载：

```bash
ls -l /var/lib/shim-signed/mok/
mokutil --test-key /var/lib/shim-signed/mok/MOK.der
```

需要时登记 MOK：

```bash
sudo mokutil --import /var/lib/shim-signed/mok/MOK.der
sudo reboot
```

重启后在蓝色 MOK Manager 界面选择：

1. `Enroll MOK`
2. `Continue`
3. `Yes`
4. 输入设置 MOK 时的临时密码
5. 选择重启

不同发行版的签名和注册流程不同。本发布包**不包含**任何签名私钥，也不修改系统的 Secure Boot 密钥数据库。

---

## 4. 从源码包安装（非 Debian 系）

```bash
tar xf mechrevo-gm5pgee-tuxedo-drivers-4.26.1+gm5pgee1.tar.gz
cd mechrevo-gm5pgee-tuxedo-drivers-4.26.1+gm5pgee1
sudo ./scripts/install-dkms.sh
```

脚本执行的操作：

1. 将源码复制到 `/usr/src/tuxedo-drivers-4.26.1+gm5pgee1/`；
2. 如果已存在相同 DKMS 版本，先执行 `dkms remove`；
3. 执行 `dkms add/build/install -m tuxedo-drivers -v 4.26.1+gm5pgee1`；
4. 安装 `/etc/modules-load.d/tuxedo-gm5pgee.conf`；
5. 尝试加载 `tuxedo_keyboard`、`uniwill_wmi`、`tuxedo_nb02_nvidia_power_ctrl`、`tuxedo_io`。

Arch Linux、Fedora 等发行版需要先准备：

- `dkms`
- 当前内核 headers
- `make`、C 编译器和内核构建工具
- 与发行版匹配的 Secure Boot 签名配置（如果开启了 Secure Boot）

安装完成后重启，并用 `lsmod`、`ls /dev/tuxedo_io` 验证。

---

## 5. 升级与重新打包

安装本包后，TUXEDO 官方仓库的 `tuxedo-drivers` 更新可能覆盖本地补丁。因此默认：

```bash
sudo apt-mark hold tuxedo-drivers
```

需要升级时：

```bash
sudo apt-mark unhold tuxedo-drivers
```

获取新的上游源码后：

```bash
cd /usr/src/tuxedo-drivers-<新版本>
patch -p1 < /path/to/patches/mechrevo-gm5pgee-compat.patch
```

若补丁不能应用，说明上游修改了 `tuxedo_compatibility_check.c`，需要手工重做同样逻辑，然后在 `GM5PGEE` 上重新测试。

重新打包时要同步更新：

- `src/.../dkms.conf` 中的 `PACKAGE_VERSION`
- `.deb` 控制脚本 `postinst`/`prerm` 中的 `DKMS_VERSION`
- 包版本号、发布文件名和 `SHA256SUMS`

---

## 6. 卸载与恢复官方驱动

```bash
sudo apt-mark unhold tuxedo-drivers
sudo apt purge tuxedo-drivers
sudo apt update
sudo apt install tuxedo-drivers
```

如果 TUXEDO 软件源已移除，可在重装官方软件源后再安装官方版本。仅卸载本包时，确保 DKMS 模块和 `/etc/modules-load.d/tuxedo-gm5pgee.conf` 被清理。

---

## 7. 常见问题

### 7.1 `modprobe: No such device`

检查：

```bash
cat /sys/class/dmi/id/sys_vendor
cat /sys/class/dmi/id/board_name
modinfo tuxedo_compatibility_check | head
modinfo -F srcversion tuxedo_compatibility_check
cat /sys/module/tuxedo_compatibility_check/srcversion 2>/dev/null
```

确认主板为 `MECHREVO / GM5PGEE`，并确认加载的是包含补丁的新模块，而不是旧版本。

### 7.2 没有 `/dev/tuxedo_io`

```bash
lsmod | grep -E 'tuxedo|uniwill'
dkms status
journalctl -k -b | grep -iE 'tuxedo|uniwill'
```

### 7.3 TCC 界面不显示风扇或键盘背光

```bash
systemctl status tccd --no-pager
journalctl -u tccd -b --no-pager | tail -80
ls -l /sys/devices/platform/tuxedo_keyboard/leds/
```

本机正常初始化时 TCC 日志应包含 `tccd` 识别 `uniwill` 接口、键盘背光和 2 个风扇的记录。

### 7.4 CPU governor 显示 `powersave`

在 Intel HWP 机型上，`intel_pstate` 的 `powersave` 是动态调频模式，不表示限制了最高频率。可通过以下文件查看实际性能倾斜：

```bash
cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor
cat /sys/devices/system/cpu/cpu0/cpufreq/energy_performance_preference
cat /sys/devices/system/cpu/intel_pstate/no_turbo
```

---

## 8. 许可、来源与安全

- 上游：`tuxedo-drivers v4.26.1`，TUXEDO Computers GmbH，GPL-2.0-or-later；
- 本项目对上游的修改仅限 `GM5PGEE` DMI 放行、版本标记、模块开机加载配置和文档；
- 完整许可证：`LICENSE`；上游版权：`COPYRIGHT`；修改声明：`NOTICE`；
- 本包不包含签名私钥。内核模块会在安装/启动时由本机 DKMS 重新编译和签名。
