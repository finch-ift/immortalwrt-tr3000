#!/bin/bash
#
# https://github.com/P3TERX/Actions-OpenWrt
# File name: diy-part1.sh
# Description: OpenWrt DIY script part 1 (Before Update feeds)
#
# Copyright (c) 2019-2024 P3TERX <https://p3terx.com>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#

# Uncomment a feed source
#sed -i 's/^#\(.*helloworld\)/\1/' feeds.conf.default

# Add a feed source
#echo 'src-git helloworld https://github.com/fw876/helloworld' >>feeds.conf.default
#echo 'src-git passwall https://github.com/xiaorouji/openwrt-passwall' >>feeds.conf.default

# Copy custom local packages into OpenWrt tree so they are available during build
if [ -d "$GITHUB_WORKSPACE/package/luci-compat-keep" ]; then
  mkdir -p package
  cp -r "$GITHUB_WORKSPACE/package/luci-compat-keep" package/
fi

git clone https://github.com/eamonxg/luci-theme-aurora package/luci-theme-aurora
git clone https://github.com/eamonxg/luci-app-aurora-config package/luci-app-aurora-config
git clone https://github.com/timsaya/luci-app-bandix package/luci-app-bandix
git clone https://github.com/timsaya/openwrt-bandix package/openwrt-bandix

# LuCI thin panel for ShellCrash (start/stop + Zashboard, arch-independent)
git clone https://github.com/ChihayaAnonQWQ/ShellCrashUI package/luci-app-shellcrashui

# Preload ShellCrash + mihomo core into the 256M image via the files/ overlay.
# Installed on first boot by files/etc/uci-defaults/99-shellcrash.
# - ShellCrash is pinned to master commit f37609b (byte-identical tarball via
#   jsDelivr). The 1.9.4 release is NOT used: it extracts the core into tmpfs
#   (RAM) on every start; master runs the raw core from flash via symlink
#   (ShellCrash#1304), which is the point on a 256MB device.
# - mihomo v1.19.36 arm64, kept as the RAW binary at
#   /etc/ShellCrash/CrashCore.raw: master's core_find() only matches
#   CrashCore.{gz,tar.gz,upx,raw} and .raw is the flash-resident variant.
# - 256M only: the ~63MB raw core (≈27MB in squashfs) does not fit the 128M
#   layouts (64MB stock / 112MB ubootmod).
if [ "${DEVICE_INPUT:-}" = "256M" ] && [ -d "$GITHUB_WORKSPACE/files" ]; then
(
  set -euo pipefail
  cp -r "$GITHUB_WORKSPACE/files" .
  mkdir -p files/root files/etc/ShellCrash
  curl -fsSL -o files/root/ShellCrash.tar.gz \
    "https://testingcf.jsdelivr.net/gh/juewuy/ShellCrash@f37609b9fb76b1b4f375445eb71d5e4eed6c0eed/ShellCrash.tar.gz"
  echo "d8bb22b4d03ad5a17122ca9a939cf18c88294b5c252841d2687d8cc24060b6cf  files/root/ShellCrash.tar.gz" | sha256sum -c -
  curl -fsSL -o /tmp/mihomo-arm64.gz \
    "https://github.com/MetaCubeX/mihomo/releases/download/v1.19.36/mihomo-linux-arm64-v1.19.36.gz"
  echo "8ded8c0519e8c10cecdc0e41f1317e798c47947f7337c91a562600ab3ce60925  /tmp/mihomo-arm64.gz" | sha256sum -c -
  gunzip -c /tmp/mihomo-arm64.gz > files/etc/ShellCrash/CrashCore.raw
  rm -f /tmp/mihomo-arm64.gz
  # sanity: uncompressed mihomo is a >50MB binary; catches truncated downloads
  [ "$(stat -c %s files/etc/ShellCrash/CrashCore.raw)" -gt 50000000 ]
  chmod 755 files/etc/ShellCrash/CrashCore.raw
) || exit 1
fi
