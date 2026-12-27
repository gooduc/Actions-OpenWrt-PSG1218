#!/bin/bash
#
# Copyright (c) 2019-2020 P3TERX <https://p3terx.com>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#
# https://github.com/P3TERX/Actions-OpenWrt
# File name: diy-part2.sh
# Description: OpenWrt DIY script part 2 (After Update feeds)
#

# Modify default IP
sed -i 's/192.168.1.1/192.168.7.1/g' package/base-files/files/bin/config_generate


#删除默认密码
sed -i "/CYXluq4wUazHjmCDBCqXF/d" package/lean/default-settings/files/zzz-default-settings


#设置FAT为utf8编码
find target/linux -path "target/linux/*/config-*" | xargs -i sed -i '$a CONFIG_ACPI=y\nCONFIG_X86_ACPI_CPUFREQ=y\n \
CONFIG_NR_CPUS=128\nCONFIG_FAT_DEFAULT_IOCHARSET="utf8"' {}




# 添加额外软件包 add passwall
# add kengzo 源
git clone https://github.com/kenzok8/openwrt-packages package/new/kengzo
git clone https://github.com/kenzok8/small package/new/small

# FIX: ffmpeg 9.0.1 在 OpenWrt 未启用 CONFIG_BUILD_PATENTED 时会
# --disable-decoder="hevc" --disable-parser="hevc"，但 hevcparse 未选中 hevc_sei，
# 默认启用的 dovi_split 滤镜导致链接 libavcodec.so 报：
#   undefined reference to `ff_hevc_decode_nal_sei'
# 同步上游 openwrt/packages 的官方补丁（coolsnowwolf/packages 尚未合入）。
# 本脚本在 feeds install 之后执行，此处补入 patch 即可在 make prepare 阶段生效。
FFMPEG_PATCH_DIR="feeds/packages/multimedia/ffmpeg/patches"
FFMPEG_PATCH_FILE="$FFMPEG_PATCH_DIR/190-configure-hevcparse-select-hevc_sei.patch"
if [ -d "$FFMPEG_PATCH_DIR" ]; then
    cat > "$FFMPEG_PATCH_FILE" <<'EOF'
--- a/configure
+++ b/configure
@@ -3093,7 +3093,7 @@
 h264dsp_select="startcode"
 h264parse_select="golomb"
 h264_sei_select="golomb itut_t35"
-hevcparse_select="golomb"
+hevcparse_select="golomb hevc_sei"
 hevc_sei_select="golomb itut_t35"
 iso_writer_select="golomb"
 frame_thread_encoder_deps="encoders threads"
EOF
fi

# FIX: coolsnowwolf/luci 的 luci-app-airplay2 依赖 +shairport-sync-openssl，
# 却同时打包 etc/config/shairport-sync 与 etc/init.d/shairport-sync，
# 与 feeds/packages/sound/shairport-sync 冲突，apk 安装阶段报：
#   ERROR: luci-app-airplay2: trying to overwrite etc/config/shairport-sync owned by shairport-sync-openssl
# 移除 luci-app-airplay2 中的重复文件，由 shairport-sync-openssl 统一提供后端与配置。
rm -f feeds/luci/applications/luci-app-airplay2/root/etc/config/shairport-sync \
      feeds/luci/applications/luci-app-airplay2/root/etc/init.d/shairport-sync
rm -f build_dir/target-*/luci-app-airplay2/root/etc/config/shairport-sync \
      build_dir/target-*/luci-app-airplay2/root/etc/init.d/shairport-sync

