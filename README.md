[定制教程](https://xiabee.eu.org/customize.html) | [刷写教程](https://xiabee.eu.org/install.html)

<div align=center>
<img src="tr3000.png" height=200px align="center">
</div>

---

## 上游与来源

- 固件源码来自 [padavanonly/immortalwrt-mt798x-6.6](https://github.com/padavanonly/immortalwrt-mt798x-6.6)，每次构建时克隆 `openwrt-24.10-6.6` 分支。该源码仓库也兼容 Cudy TR3000 的 128M 新闪存版本。
- 本仓库的直接上游是 [weekdaycare/immortalwrt-mt7981-cudy-tr3000](https://github.com/weekdaycare/immortalwrt-mt7981-cudy-tr3000)。本仓库是**独立仓库（非 GitHub fork）**，手动跟随其同步。
- DHCP uboot 源码来自 [weekdaycare/bl-mt798x-dhcpd](https://github.com/weekdaycare/bl-mt798x-dhcpd)，基于 [hanwckf/bl-mt798x](https://github.com/hanwckf/bl-mt798x)。
- 流水线沿用 [P3TERX/Actions-OpenWrt](https://github.com/P3TERX/Actions-OpenWrt) 模板及其 MIT 许可证。

**本仓库只构建 256M 版本固件**（128M 配置已移除）。

---

## DHCP uboot

![](/uboot.png)

本仓库编译的 256M uboot 为单分区版。

若设备装的是多布局 uboot，通过其 Web 界面刷写 256M 固件时，MTD 布局必须选 **`maximum-240m`**。选择 `default` 会刷写成功，但系统无法启动（2026-12-31 实测）。

---

## USB 供电控制

上游的最新源码已经打开了默认供电，具体可以见这条 [commit](https://github.com/padavanonly/immortalwrt-mt798x-6.6/commit/86356f8a2f796e5808fda25ce3e3bf6b3cc3278e)

若你想关闭 USB 供电执行命令

```bash
echo 0 > /sys/class/gpio/modem_power/value
```

恢复供电执行命令

```bash
echo 1 > /sys/class/gpio/modem_power/value
```

---

## 第三方软件包

- [Bandix](https://github.com/timsaya/luci-app-bandix)
- [luci-theme-aurora](https://github.com/eamonxg/luci-theme-aurora)
- [luci-app-aurora-config](https://github.com/eamonxg/luci-app-aurora-config)
- luci-app-ttyd
- luci-app-upnp
- kmod-usb-net-cdc-ether
- kmod-usb-net-rndis
- kmod-mtd-rw

---

## 代理方案

**256M 固件（唯一构建目标）已内置 [ShellCrash](https://github.com/juewuy/ShellCrash)（锁 commit）+ mihomo v1.19.36 核心**。为减少 Ruby 依赖带来的内存开销和 OOM 风险，固件已移除 OpenClash。

「256M」指 256 MB NAND 闪存；设备实际配有 512 MB RAM（2026-12-31 实机 `free` 实测总内存约 485 MiB）。

- **刷机后唯一要做的**：SSH 敲 `crash` → 第 1 项填订阅链接（hy2 / vless / anytls 等全支持，Clash 订阅与其它设备的 OpenClash 通用）。订阅是私人凭据，不会也不应预置进公开发布的固件。
- 首次开机由 `files/etc/uci-defaults/99-shellcrash` 自动完成安装（官方 init.sh，非交互；失败下次开机自动重试）。mihomo 核心以 `CrashCore.raw` 裸存闪存、符号链接方式运行，不占整块 RAM。
- LuCI 的 ShellCrashUI 面板提供启停和 Zashboard 入口；核心与 ShellCrash 升级均在 `crash` 菜单第 9 项完成。

> 注意：启用透明代理前先关闭 TurboACC 硬件加速 / 软件流量卸载（`kmod-mediatek_hnat` 会把已建立连接抢走，LAN 流量不进 TPROXY，表现为"装了但部分设备不走代理"）。

---

## SSH 连接 Action

可以通过 ssh 连接到 Action 工作流来配置 `menuconfig` 。

手动运行 `ImmortalWrt Builder`，选择单个设备（不能选 `all`），并勾选 SSH 选项。
工作流使用 Upterm 公共中继提供 SSH 会话，仅允许使用触发者 GitHub 账号上的 SSH 公钥连接。
在 `SSH connection to Menuconfig` 步骤的日志中找到 SSH 连接命令；连接后执行：

```sh
cd /workdir/openwrt
make menuconfig
# 保存并退出 menuconfig 后，通知工作流继续推送配置和编译：
touch "$GITHUB_WORKSPACE/continue"
```

SSH 步骤最多运行 15 分钟，请在超时前保存配置并创建 `continue` 文件；直接取消运行或超时会跳过配置推送。
如果不显示连接命令，可在 GitHub 的 Re-run jobs 中勾选 Enable debug logging，
检查 Upterm 启动日志及到 `uptermd.upterm.dev` 的连接情况。

---

## 编译注意事项

仓库根目录的 `files/`（ShellCrash 首启脚本）由 `diy-part1.sh` 在构建时拷入克隆的源码树、随固件打包；工作流本身不做目录叠加。GitHub Actions 存储有限，大型二进制（代理核心等）应走这种预置方式而非源码编译。

---

## Credits

感谢 [OpenWrt](https://github.com/openwrt/openwrt) 和 [coolsnowwolf/lede](https://github.com/coolsnowwolf/lede)。固件、uboot 和流水线模板的来源见「上游与来源」。

本仓库使用的 GitHub Actions 平台及工具致谢

- [GitHub Actions](https://github.com/features/actions)
- [softprops/action-gh-release](https://github.com/softprops/action-gh-release)
- [Mattraks/delete-workflow-runs](https://github.com/Mattraks/delete-workflow-runs)
- [peter-evans/repository-dispatch](https://github.com/peter-evans/repository-dispatch)

---

## License

[MIT](LICENSE) © [**P3TERX**](https://p3terx.com)
