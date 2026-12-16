#!/bin/bash
set -eu
cd "$(dirname "$0")"
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
font=/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc
view(){
 convert "checks/$1.png" -crop 1006x774+0+65 +repage -resize 790x -background '#13212b' -gravity north -splice 0x65 -font "$font" -pointsize 26 -fill '#f1f5f6' -annotate +0+12 "$2" "$d/$1.png"
}
view Left '平原   /   左弯 · R 320 m'
view mountain '山景   /   右弯 · R 320 m'
view Tangent '平原   /   两段缓和曲线之间的直线'
view Studio '摄影棚   /   隐藏车身 · R 180 m'
montage "$d"/{Left,mountain,Tangent,Studio}.png -tile 2x2 -geometry +4+4 -background '#13212b' -quality 93 RailwayViewer_v0.8.1b_Preview.jpg
