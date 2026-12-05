#!/usr/bin/env bash
# 由 design/icons/*.svg 生成工程要用的位图与预览图。依赖 rsvg-convert 与 ImageMagick(magick)。
# 用法: bash design/icons/build.sh
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p out

rsvg-convert -w 1024 -h 1024 background.svg -o out/background.png
rsvg-convert -w 1024 -h 1024 foreground.svg -o out/foreground.png
# 启动页图标 = 背景 + 前景 的合成图(不透明)
magick out/background.png out/foreground.png -composite PNG24:out/startIcon.png
# 分享图标单色位图预览(工程里直接用 SVG 源文件)
rsvg-convert -w 192 -h 192 share_icon.svg -o out/share_icon_preview.png

# 商店/桌面图标(黑底黄子 文A气泡+闪电):1024 满幅 + 裁角预览
rsvg-convert -w 1024 -h 1024 app_icon.svg -o out/app_icon.png
approunded() {  # $1 = 输出尺寸
  magick out/app_icon.png -resize "$1x$1" -alpha set \
    \( -size "$1x$1" xc:none -alpha set \
       -draw "fill white roundrectangle 0,0,$(($1 - 1)),$(($1 - 1)),$(($1 * 45 / 200)),$(($1 * 45 / 200))" \) \
    -compose DstIn -composite "out/_a$1.png"
}
approunded 360; approunded 96; approunded 64; approunded 48
magick -size 640x470 'xc:#F1F3F5' \
  out/_a360.png -geometry +36+30 -compose Over -composite \
  out/_a96.png  -geometry +440+40  -compose Over -composite \
  out/_a64.png  -geometry +440+168 -compose Over -composite \
  out/_a48.png  -geometry +440+256 -compose Over -composite \
  PNG24:out/app_preview-sheet.png
cp out/_a360.png out/app_preview-rounded.png
rm -f out/_a*.png

# 同步进工程(AppScope 与 entry 两处 layered_image 同名,打包时 AppScope 覆盖 entry,保持同内容)
MEDIA_APP=../../LiteDict/AppScope/resources/base/media
MEDIA_ENTRY=../../LiteDict/entry/src/main/resources/base/media
cp out/background.png out/foreground.png "$MEDIA_APP"/
cp out/background.png out/foreground.png out/startIcon.png "$MEDIA_ENTRY"/
echo "已同步: AppScope/entry 两处 media 的 background.png foreground.png (+entry startIcon.png)"

# 预览:模拟系统统一裁切(圆角约 22.5%),并排看大图与桌面小尺寸
rounded() {  # $1 = 输出尺寸
  magick out/startIcon.png -resize "$1x$1" -alpha set \
    \( -size "$1x$1" xc:none -alpha set \
       -draw "fill white roundrectangle 0,0,$(($1 - 1)),$(($1 - 1)),$(($1 * 45 / 200)),$(($1 * 45 / 200))" \) \
    -compose DstIn -composite "out/_r$1.png"
}
rounded 360; rounded 96; rounded 64; rounded 48
magick out/share_icon_preview.png -resize 96x96 out/_share96.png
magick -size 640x470 'xc:#F1F3F5' \
  out/_r360.png -geometry +36+30 -compose Over -composite \
  out/_r96.png  -geometry +440+40  -compose Over -composite \
  out/_r64.png  -geometry +440+168 -compose Over -composite \
  out/_r48.png  -geometry +440+256 -compose Over -composite \
  out/_share96.png -geometry +440+334 -compose Over -composite \
  PNG24:out/preview-sheet.png
cp out/_r360.png out/preview-rounded.png
rm -f out/_r*.png out/_share96.png

echo "完成: out/ 下 background.png foreground.png startIcon.png share_icon_preview.png preview-rounded.png preview-sheet.png app_icon.png app_preview-rounded.png app_preview-sheet.png"
