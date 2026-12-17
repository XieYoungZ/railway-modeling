#!/usr/bin/env python3
"""Package unaltered Godot PNG captures into a self-contained offline photo viewer."""
from pathlib import Path
import argparse
import base64
import json
import struct

# Each tuple declares the required captures for one camera in display order.
SLOTS = (
    ("curve", "弯道", "abcd"),
    ("low", "贴轨低机位", "abcd"),
    ("detail", "驾驶室", "abcd"),
    ("yard", "桌面全景", "abc"),
    ("ride", "跟车", "abc"),
    ("joint", "轨件接缝", "abc"),
)


def read_studies(root):
    """When capture reports are included, require a complete, aligned set."""
    paths = {letter: root / f"study_{letter}.json" for letter in "abcd"}
    if not any(path.exists() for path in paths.values()):
        return {}
    baseline = {}
    for letter, path in paths.items():
        if not path.is_file():
            raise ValueError(f"缺少截图报告 {path}")
        try:
            report = json.loads(path.read_text(encoding="utf-8"))
        except ValueError as exc:
            raise ValueError(f"截图报告解析失败 {path} · {exc}") from exc
        if not isinstance(report, dict) or not isinstance(report.get("frames"), dict):
            raise ValueError(f"截图报告缺少 frames 对象 {path}")
        if report.get("look", letter) != letter:
            raise ValueError(f"{path.name} 版本标识 look 与文件名不一致")
        method = "gl_compatibility" if letter == "a" else "forward_plus"
        if report.get("method") != method:
            raise ValueError(f"{path.name} 的渲染方式 method 应为 {method}")
        for key, _, letters in SLOTS:
            if letter not in letters:
                continue
            frame = report["frames"].get(key)
            if not isinstance(frame, dict) or not frame:
                raise ValueError(f"{path.name} 缺少机位 frames[{key}]")
            expected = baseline.setdefault(key, frame)
            if frame != expected:
                fields = sorted(k for k in frame.keys() | expected.keys()
                                if k not in frame or k not in expected or frame[k] != expected[k])
                raise ValueError(f"{path.name} 的 frames[{key}] 与 A 版不一致 · {', '.join(fields)}")
    return baseline


def read_sets(root):
    studies = read_studies(root)
    groups = []
    for key, title, letters in SLOTS:
        data, size = {}, None
        for letter in letters:
            path = root / f"{key}_{letter}.png"
            if not path.is_file():
                raise ValueError(f"缺少相片 {path}")
            raw = path.read_bytes()
            if (len(raw) < 45 or raw[:8] != b"\x89PNG\r\n\x1a\n" or
                    raw[12:16] != b"IHDR" or raw[-8:-4] != b"IEND"):
                raise ValueError(f"PNG 不完整或无效 {path}")
            dims = struct.unpack(">II", raw[16:24])
            if min(dims) == 0 or (size and size != dims):
                raise ValueError(f"同机位图片尺寸不一致 {path} {dims} / {size}")
            if studies and studies[key].get("size") != str(dims):
                raise ValueError(f"{path.name} 尺寸 {dims} 与 frames[{key}].size 不一致")
            size = dims
            data[letter] = "data:image/png;base64," + base64.b64encode(raw).decode("ascii")
        groups.append(dict(id=key, title=title, w=size[0], h=size[1], png=data))
    return groups


HTML = r'''<!doctype html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<meta name="theme-color" content="#f4f3ed">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; img-src data:; script-src 'unsafe-inline'; style-src 'unsafe-inline'; base-uri 'none'; form-action 'none'">
<title>Railway Simulator · 机位对照</title>
<link rel="icon" href="data:,">
<style>
:root{--paper:#f4f3ed;--text:#173b34;--muted:#5c706b;--line:#d6ddd5;--honey:#f0af56;--num:'SFMono-Regular',Consolas,'Liberation Mono',monospace;--font:'Segoe UI','PingFang SC','Microsoft YaHei','Noto Sans CJK SC',system-ui,sans-serif;--ratio:1.77777778;--vh:100vh;--mx:min(96%,1670px)}
@supports(height:100svh){:root{--vh:100svh}}
*{box-sizing:border-box}
[hidden]{display:none!important}
body{margin:0;background:var(--paper);color:var(--text);font:14px/1.5 var(--font);-webkit-font-smoothing:antialiased}
button,a{font:inherit;color:inherit;border:0;background:none;display:inline-flex;align-items:center;justify-content:center;flex:none;gap:7px;cursor:pointer;padding:0;text-decoration:none;white-space:nowrap;touch-action:manipulation;-webkit-tap-highlight-color:transparent;transition:background-color .16s,color .16s}
button:focus-visible,a:focus-visible,[tabindex]:focus-visible{outline:3px solid #d77c1a;outline-offset:3px}
img,svg{display:block;max-width:100%;user-select:none;-webkit-user-drag:none}
svg.i{width:18px;height:18px;stroke:currentColor;stroke-width:1.75;stroke-linejoin:round;stroke-linecap:round;fill:none;flex-shrink:0}
.top{background:#153830;color:#fffaf0}
body.inSheet .top{position:sticky;top:0;z-index:4}
.nav{display:flex;align-items:center;gap:16px;max-width:1670px;width:calc(100% - 64px);margin:auto;height:59px}
.brand{display:flex;align-items:center;gap:10px;line-height:1.1}
.brand svg{width:30px;height:32px}
.brand b{display:block;font:800 15px/1.05 Arial,sans-serif;letter-spacing:.105em}
.brand small{display:block;font:10px/1.2 Arial,sans-serif;letter-spacing:.22em;color:#d3e2da;margin-top:3px}
.project{border-left:1px solid #ffffff42;padding-left:16px;display:flex;align-items:baseline;gap:11px;font-size:14px;letter-spacing:.05em}
.project small{color:var(--honey);font:11px var(--num);letter-spacing:.09em}
.actions{display:flex;align-items:center;gap:7px;margin-left:auto}
.action{font-size:13px;border-radius:6px;min-height:37px;padding:0 11px;color:#f2f6ee}
.action:hover,.action.current{background:#ffffff1c}
.actions .action:last-child{border:1px solid #ffffff42}
main{width:var(--mx);margin:0 auto}
.stage{width:min(100%,max(min(780px,100%),calc((var(--vh) - 271px)*var(--ratio))));margin:auto}
.modebar,.info,.roll,.modes,.seg,.take,.caption,.rowhead,.zoomtools{display:flex;align-items:center}
.modebar{height:64px;justify-content:space-between;gap:12px}
.take{gap:12px;align-items:baseline}
.idx{color:#906024;font:600 13px var(--num);letter-spacing:.06em}
h1,h2,p{margin:0}
h1{font:650 21px/1.3 var(--font);letter-spacing:.04em}
.meta{font:12px var(--num);color:var(--muted);white-space:nowrap}
.modes{gap:9px}
.seg{gap:2px;background:#e3e8e1;padding:3px;border-radius:8px}
.seg button{min-height:32px;line-height:1;font:bold 13px var(--num);letter-spacing:.025em;min-width:38px;padding:0 12px;border-radius:6px}
.seg button:hover{background:#fff9}
.seg button[aria-pressed=true]{background:#1e4d42;color:#fffaf0;box-shadow:0 1px 3px #173b3426}
.seg i{font:11px var(--font);color:#798e85}
.seg button[aria-pressed=true] i{color:var(--honey)}
.groupname{font-size:12px;color:var(--muted);margin-left:9px}
.frame{--split:50%;position:relative;isolation:isolate;background:#16342f;overflow:hidden;aspect-ratio:var(--ratio);width:100%;border-radius:10px;box-shadow:0 1px 2px #0c2e2418,0 9px 22px #163c3412;user-select:none;-webkit-user-select:none}
.layer{position:absolute;inset:0;width:100%;height:100%;pointer-events:none}
#before{clip-path:inset(0 calc(100% - var(--split)) 0 0)}
.frame.split{cursor:ew-resize;touch-action:pan-y pinch-zoom}
.frame.one{cursor:zoom-in;touch-action:manipulation}
.caption{position:absolute;top:16px;left:16px;gap:9px;padding:5px 10px 5px 5px;background:#0b221fdc;color:white;border-radius:5px;box-shadow:0 2px 6px #051d1b20;pointer-events:none;font-size:12px;letter-spacing:.01em;font-weight:500}
.caption.b{left:auto;right:16px}
.letter{display:inline-grid;place-items:center;font:bold 13px var(--num);width:22px;height:22px;color:#1a3731;background:#f7f2e7;border-radius:3px;flex-shrink:0}
.letter.b{background:#b7d7ca}.letter.c{background:#ffbe65}.letter.d{background:#c6d9f9}
.frame .caption.narrow{padding:4px;gap:0}
.frame .caption.narrow .desc{display:none}
.frame .caption.edge{opacity:0}
#divider{position:absolute;left:var(--split);top:0;bottom:0;width:2px;transform:translateX(-50%);background:#fffdf2;box-shadow:0 0 3px #05171499;display:grid;align-items:center;outline:none}
.handle{position:absolute;left:50%;top:50%;transform:translate(-50%,-50%);width:42px;height:42px;border:2px solid #fffdf2;border-radius:50%;background:#173b34;color:white;display:grid;place-items:center;box-shadow:0 2px 8px #081f1a55;transition:background-color .15s}
#divider:focus-visible .handle,.drag .handle,.handle:hover{background:#0d2723;box-shadow:0 0 0 4px #efab4dba}
.handle svg.i{width:24px;height:24px}
.info{justify-content:space-between;min-height:38px;font-size:12px;gap:16px;color:var(--muted)}
.info b{font-weight:500;color:#2d534a}
.hint{margin-left:auto;text-align:right}
.mobileLabels{display:none}
.roll{justify-content:center;gap:12px;margin:2px auto 11px;width:100%}
.roll button{position:relative;gap:9px;border-radius:7px;padding:5px 11px 5px 5px;text-align:left;line-height:1.3;font-size:13px;font-weight:550;border:1px solid transparent}
.roll img{width:75px;height:43px;object-fit:cover;border-radius:4px}
.roll small{display:block;font:11px var(--num);color:var(--muted);margin-bottom:3px;letter-spacing:.08em}
.roll button:hover{background:#dde4db}
.roll button[aria-pressed=true]{background:#1c443a;color:#fffaf0}
.roll button[aria-pressed=true] small{color:#ffc878}
footer{display:flex;justify-content:center;align-items:center;color:var(--muted);font:12px/1.6 var(--font);text-align:center;margin:0 auto;padding:10px 0 11px;border-top:1px solid var(--line);width:min(100%,1150px)}
footer span{display:inline-block}
footer b{font-weight:600;color:#35584f}
#sheet{width:min(1430px,100%);margin:0 auto 36px}
.sheetTitle{display:flex;justify-content:space-between;align-items:center;padding:24px 0 0}
.sheetTitle small{color:var(--muted)}
.rowhead{justify-content:space-between;margin:22px 0 10px}
h2{font-size:17px;display:flex;align-items:baseline;gap:10px}
.rowhead button{padding:7px 12px;border-radius:5px;font-size:13px;background:#e1e7dd}
.rowhead button:hover{background:#cddacf}
.tiles{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:14px}
.tile{position:relative;display:block;border-radius:7px}
.tile img{width:100%;border-radius:7px}
.tile:hover img{box-shadow:0 0 0 3px #e4a64b}
.tile .caption{top:8px;left:8px}
.tiles.quad{grid-template-columns:repeat(4,minmax(0,1fr))}
body.focus{overflow:hidden;background:#0d1e1b}
.focus .frame{position:fixed;inset:0;margin:auto;z-index:10;border-radius:0;width:min(100vw,calc(100dvh * var(--ratio)));max-height:100dvh;box-shadow:none}
.focus .top,.focus .modebar,.focus .info,.focus .roll,.focus footer,.focus .mobileLabels{display:none}
#focusTools{display:none;position:fixed;z-index:11;bottom:max(12px,env(safe-area-inset-bottom));right:12px;border-radius:7px;padding:2px;background:#0a211ee0;color:white}
.focus #focusTools{display:flex}
#zoom{position:fixed;inset:0;margin:0;border:0;padding:0;width:100vw;max-width:none;height:100vh;height:100dvh;max-height:none;color:#f6f5ec;background:#102521}
#zoom[open]{display:grid;grid-template-rows:auto minmax(0,1fr)}
body:has(#zoom[open]){overflow:hidden}
.zoomtools{padding:10px 16px;gap:10px;border-bottom:1px solid #ffffff24;justify-content:space-between;flex-wrap:wrap}
.zoomtools .meta{color:#c6d6d1}
.zoomtools .seg{background:#ffffff12}
.zoomtools .seg button[aria-pressed=true]{color:var(--text);background:#f7f2e7}
.zoomtools .seg button:hover{color:var(--text)}
#zlabel{display:flex;align-items:center;gap:12px;font-size:13px}
#viewport{overflow:auto;overscroll-behavior:contain;background:#0d1918;display:flex;touch-action:pan-x pan-y pinch-zoom}
#original{margin:auto;max-width:none;flex:none;cursor:grab}
#viewport.drag #original{cursor:grabbing}
#viewport.fit #original{max-width:100%;max-height:100%;object-fit:contain;cursor:zoom-in}
@media(max-height:800px) and (min-width:821px){
.nav{height:49px}.modebar{height:55px}.stage{width:min(100%,max(min(705px,100%),calc((var(--vh) - 241px)*var(--ratio))))}
.info{min-height:35px}.roll{margin:2px auto 11px}.roll img{height:38px;width:67px}footer{padding:8px 0}
}
@media(min-width:701px) and (max-width:1100px){
.tiles.quad{grid-template-columns:repeat(2,minmax(0,1fr))}
}
@media(max-width:950px){
.nav{width:94%;gap:12px}.project{padding-left:12px}.project small{display:none}
.roll{gap:4px}.roll button{gap:6px;padding-right:7px}.roll img{width:62px;height:40px}
.tiles{gap:8px}.tile .caption{font-size:11px;gap:5px}
}
@media(max-width:820px){
:root{--mx:94%}
.groupname{display:none}.meta{font-size:11px}.take{gap:8px}.modes{gap:7px}
.roll{gap:3px}.roll button{padding:5px;gap:5px}.roll img{width:53px;height:38px}
.nav{height:54px}.actions{gap:4px}.action{padding:0 8px}.hint{display:none}
.tile .caption{padding:4px;background:#112e28e3}.tile .caption .letter{width:19px;height:19px}
.info{justify-content:center}.seg button{padding:0 10px}
}
@media(max-width:700px){
:root{--mx:100%}.nav{width:94%;height:57px}.project{display:none}.brand{gap:6px}.brand b{font-size:13px}.brand small{font-size:9px}.brand svg{width:26px}
.action{font-size:12px;padding:0 8px;min-width:38px;min-height:40px;gap:4px}
.top .action .lbl{display:none}.actions .action:last-child{border-color:#ffffff19}
.modebar{display:flex;flex-wrap:wrap;height:auto;gap:11px;padding:15px 4% 13px}
.take{width:100%}.take .meta{margin-left:auto}.take h1{font-size:19px}.idx{font-size:12px}
.modes{justify-content:space-between;width:100%;gap:8px}.seg{padding:3px}.seg button{min-width:35px;min-height:36px;font-size:13px;padding:0 11px}
.frame{border-radius:0;box-shadow:none}.caption{left:8px;top:8px;padding:3px;gap:0}.caption.b{right:8px}
.frame .caption .desc{display:none}.handle{width:36px;height:36px}
.mobileLabels{display:flex;padding:13px 4% 0;justify-content:space-between;gap:8px;color:var(--text);font-size:12px}
.mobileLabels div{display:flex;align-items:center;gap:5px;white-space:nowrap}
.mobileLabels .letter.a{background:#dee4dd}.mobileLabels .letter{width:19px;height:19px;font-size:12px}
.info{justify-content:flex-start;padding:6px 4% 12px;min-height:0}
.roll{width:94%;gap:5px;justify-content:flex-start;overflow-x:auto;padding:7px 0 12px;border-top:1px solid #d7ded6}
.roll button{flex:1;flex-direction:column;min-width:48px;padding:4px;font-size:12px;gap:6px}.roll small{display:none}
.roll img{width:100%;height:clamp(39px,11vw,67px)}.roll button:focus-visible{outline-offset:-2px}
footer{display:block;padding:12px 12px 20px;width:94%;font-size:11px}
footer span{display:block}
#sheet{width:92%}.sheetTitle{padding-top:16px}.sheetTitle small{font-size:12px}.tiles,.tiles.quad{grid-template-columns:minmax(0,1fr);gap:13px}
.tile .caption{left:10px;top:10px;font-size:12px;gap:7px;padding-right:10px}
.zoomtools{padding:8px 10px;gap:6px}.zoomtools .actions{gap:2px}
.zoomtools #zlabel{width:100%;justify-content:space-between;font-size:12px}
.zoomtools .seg button{padding:0 8px;min-width:30px}.zoomtools .action{padding:0 5px;min-width:32px}
}
@media(max-width:485px){
.roll{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:6px}
.roll button{flex-direction:row;gap:5px;justify-content:flex-start;padding:5px;font-size:12px}
.roll img{width:37%;height:37px}
}
@media(max-width:385px){.seg button{padding:0 8px;min-width:29px;gap:4px}.mobileLabels{font-size:11px}.roll{gap:2px}.roll button{font-size:11px}.zoomtools .lbl{display:none}.actions .action{padding:0 6px}}
@media(max-width:820px) and (min-width:701px){
.modes.hasD .seg button{padding:0 9px;min-width:32px}
}
@media(max-width:485px){
.modes.hasD .seg button{gap:4px;padding:0 8px;min-width:30px}
}
@media(max-width:395px){
.modes.hasD .seg button{gap:3px;padding:0 6px;min-width:26px}
}
@media(max-width:355px){
.roll button{flex-direction:column}.roll img{width:100%;height:41px}

.modes.hasD .seg button{gap:3px;padding:0 5px;min-width:24px}
}
@media(prefers-reduced-motion:reduce){*{transition:none!important}}
</style>
</head>
<body>
<svg style="position:absolute;width:0;height:0" aria-hidden="true" xmlns="http://www.w3.org/2000/svg">
<symbol id="grid" viewBox="0 0 24 24"><rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/><rect x="14" y="14" width="7" height="7" rx="1"/></symbol>
<symbol id="zoomicon" viewBox="0 0 24 24"><circle cx="10" cy="10" r="7"/><path d="m15 15 6 6M7 10h6M10 7v6"/></symbol>
<symbol id="expand" viewBox="0 0 24 24"><path d="M3 9V3h6m6 0h6v6m0 6v6h-6M9 21H3v-6"/></symbol>
<symbol id="close" viewBox="0 0 24 24"><path d="M5 5l14 14M5 19 19 5"/></symbol>
<symbol id="save" viewBox="0 0 24 24"><path d="M12 3v12m-5-5 5 5 5-5M4 16v5h16v-5"/></symbol>
<symbol id="chev" viewBox="0 0 24 24"><path d="m17 7 5 5-5 5M7 7l-5 5 5 5"/></symbol>
</svg>
<header class="top">
<div class="nav">
<div class="brand" lang="en">
<svg viewBox="0 0 36 36" aria-hidden="true"><path fill="#faf3e4" d="M2 31 14 5h3L9 31zm32 0L22 5h-3l8 26z"/><path stroke="#efad56" stroke-width="2.5" d="M11 11h14M7 18h22M2 27h32"/></svg>
<div><b>RAILWAY</b><small>SIMULATOR</small></div>
</div>
<div class="project">机位对照 <small>PP02 / PP04</small></div>
<nav class="actions" aria-label="查看方式">
<button class="action" id="all" title="全部机位" aria-pressed="false"><svg class="i"><use href="#grid"/></svg><span id="alltxt">全部机位</span></button>
<button class="action" id="open" aria-label="查看原图" title="查看原图 (O)"><svg class="i"><use href="#zoomicon"/></svg><span class="lbl">查看原图</span></button>
<button class="action" id="expandView" aria-label="全屏" title="全屏 (F)"><svg class="i"><use href="#expand"/></svg><span class="lbl">全屏</span></button>
</nav>
</div>
</header>
<main>
<section id="viewer">
<div class="stage">
<div class="modebar">
<div class="take" aria-live="polite"><span class="idx" id="idx"></span><h1 id="title"></h1><span class="meta" id="meta"></span></div>
<div class="modes" id="modes"><span class="groupname">对照</span>
<div class="seg" role="group" aria-label="左右对照">
<button data-mode="ac" title="A 与 C">A<i>/</i>C</button><button data-mode="ab" title="A 与 B">A<i>/</i>B</button><button data-mode="bc" title="B 与 C">B<i>/</i>C</button><button data-mode="cd" title="C 与 D · 仅切换景深" aria-label="C 与 D，仅切换景深" hidden>C<i>/</i>D</button></div>
<span class="groupname">单图</span>
<div class="seg" role="group" aria-label="单图">
<button data-mode="a" title="A · 现行 Compatibility">A</button><button data-mode="b" title="B · 原场景 Forward+">B</button><button data-mode="c" title="C · Forward+ 灯光材质版">C</button><button data-mode="d" title="D · C 版关闭景深" hidden>D</button></div>
</div>
</div>
<div id="frame" class="frame">
<img id="after" class="layer" alt="" draggable="false"><img id="before" class="layer" alt="" draggable="false">
<div id="left" class="caption"></div><div id="right" class="caption b"></div>
<div id="divider" tabindex="0" role="slider" aria-label="左侧图片显示比例" aria-valuemin="0" aria-valuemax="100" aria-valuenow="50"><div class="handle"><svg class="i"><use href="#chev"/></svg></div></div>
</div>
<div class="mobileLabels" id="mobileLabels"></div>
<div class="info"><b id="instruction"></b><span class="hint" id="keys"></span></div>
</div>
<nav class="roll" id="roll" aria-label="选择机位"></nav>
<div id="focusTools"><button class="action" id="previous" aria-label="上一机位">‹ 上一张</button><button class="action" id="next" aria-label="下一机位">下一张 ›</button><button class="action" id="exitFocus"><svg class="i"><use href="#close"/></svg>退出全屏</button></div>
</section>
<section id="sheet" hidden>
<div class="sheetTitle"><h1>全部机位</h1><small>点选照片查看单图</small></div>
</section>
<footer><span><b>Godot 4.7.2</b> 软件渲染实拍　</span><span>仅供画面对照，无法据此判断 GPU 运行速度。</span></footer>
</main>
<dialog id="zoom" aria-label="原图查看">
<div class="zoomtools">
<div id="zlabel"></div>
<div id="zseg" class="seg" role="group" aria-label="切换原图"></div>
<div class="actions">
<button class="action" id="fit">适应窗口</button>
<a class="action" id="save" download aria-label="保存原图" title="保存原图"><svg class="i"><use href="#save"/></svg><span class="lbl">保存 PNG</span></a>
<button class="action" id="dismiss" aria-label="关闭原图" title="关闭 (Esc)"><svg class="i"><use href="#close"/></svg></button>
</div>
</div>
<div id="viewport"><img id="original" draggable="false" alt=""></div>
</dialog>
<script>
'use strict';
const sets=__DATA__;
const $=id=>document.getElementById(id), caption={a:'现行 Compatibility',b:'原场景 Forward+',c:'Forward+ 灯光材质版',d:'Forward+ 灯光材质 · 景深关'};
const f=$('frame'), range=$('divider'), dlg=$('zoom'), viewport=$('viewport');
const modes=Array.from(document.querySelectorAll('[data-mode]'));
let pos=0, mode='ac', lastPair='ac', split=50, sheet=false, focus=false, zkey='c', fitted=false;
const current=()=>sets[pos];
const applicable=m=>m.includes('d')&&!current().png.d?'ac':m;
const active=()=>applicable(mode);
const pairs=()=>active().length===2;
function label(s,k,short=false){
  if(!s.png.d||!['c','d'].includes(k))return caption[k];
  return (short?'':'Forward+ ')+'灯光材质 · 景深'+(k==='c'?'开':'关');
}
const mark=(s,k,short=false)=>'<span class="letter '+k+'">'+k.toUpperCase()+'</span><span class="desc">'+label(s,k,short)+'</span>';
const seq=i=>String(i+1).padStart(2,'0');
const pixels=s=>s.w+' × '+s.h;
const btn=(text,fn,cls='')=>{const b=document.createElement('button');b.className=cls;b.innerHTML=text;b.onclick=fn;return b};
function setImage(el,s,key){
  const src=s.id+'_'+key;
  if(el.dataset.key!==src){el.src=s.png[key];el.dataset.key=src;el.alt=s.title+' · '+label(s,key)}
}
function setSplit(p){
  split=Math.max(0,Math.min(100,p));
  f.style.setProperty('--split',split+'%');
  const edge=(id,width)=>{
    $(id).classList.toggle('narrow',pairs()&&width<24);
    $(id).classList.toggle('edge',pairs()&&width<6);
  };
  edge('left',split);edge('right',100-split);
  range.setAttribute('aria-valuenow',Math.round(split));
  range.setAttribute('aria-valuetext','左侧 '+Math.round(split)+'%，右侧 '+Math.round(100-split)+'%');
}
function select(m){
  m=applicable(m);
  if(m.length===2){lastPair=m;if(split<=0||split>=100)setSplit(50)}
  mode=m;paint();
}
function visit(i){
  pos=(i+sets.length)%sets.length;paint();
}
function paint(){
  const s=current(), m=active(), both=pairs();
  document.documentElement.style.setProperty('--ratio',s.w/s.h);
  $('idx').textContent=seq(pos);$('title').textContent=s.title;$('meta').textContent=pixels(s)+' px';
  const hasD=!!s.png.d;
  $('modes').classList.toggle('hasD',hasD);
  $('keys').textContent='↑ ↓ 换机位　 A B C'+(hasD?' D':'')+' 单图　 空格 对照　 F 全屏';
  modes.forEach(b=>{
    b.hidden=!hasD&&b.dataset.mode.includes('d');
    b.setAttribute('aria-pressed',b.dataset.mode===m);
  });
  f.className='frame '+(both?'split':'one');
  $('before').hidden=range.hidden=$('right').hidden=!both;
  setImage($('after'),s,m[m.length-1]);
  if(both)setImage($('before'),s,m[0]);
  $('left').innerHTML=mark(s,m[0]);
  if(both)$('right').innerHTML=mark(s,m[1]);
  $('mobileLabels').innerHTML=Array.from(m,k=>'<div>'+mark(s,k,true)+'</div>').join('');
  $('instruction').textContent=both?
    (m==='cd'?'C / D 仅切换景深 · 左右拖动查看':hasD?'左右拖动分界线 · C / D 单独对照景深':'左右拖动分界线，双击回到中间'):
    (hasD?'点按查看原图 · C / D 单独对照景深':'点按照片查看原图，切换 A / B / C 比较同一机位');
  Array.from($('roll').children).forEach((b,i)=>b.setAttribute('aria-pressed',i===pos));
  setSplit(split);
}
function showSheet(on){
  if(on&&!$('sheet').dataset.ready)buildSheet();
  sheet=on;document.body.classList.toggle('inSheet',on);$('sheet').hidden=!on;$('viewer').hidden=on;
  $('all').setAttribute('aria-pressed',on);$('all').classList.toggle('current',on);
  $('alltxt').textContent=on?'返回查看':'全部机位';$('all').title=$('alltxt').textContent;
  $('open').hidden=$('expandView').hidden=on;
  window.scrollTo(0,0);
}
function fromSheet(i,m){
  pos=i;select(m);showSheet(false);
}
function buildSheet(){
  sets.forEach((s,i)=>{
    const head=document.createElement('div');head.className='rowhead';
    head.innerHTML='<h2><span class="idx">'+seq(i)+'</span>'+s.title+'</h2>';
    head.append(btn('滑动对照  ↗',()=>fromSheet(i,lastPair)));
    const tiles=document.createElement('div');tiles.className='tiles'+(s.png.d?' quad':'');
    for(const k in s.png){
      const button=btn('<img loading="lazy"><span class="caption">'+mark(s,k)+'</span>',()=>fromSheet(i,k),'tile');
      setImage(button.firstElementChild,s,k);
      tiles.append(button);
    }
    $('sheet').append(head,tiles);
  });
  $('sheet').dataset.ready=1;
}
sets.forEach((s,i)=>{
  const b=btn('<img alt=""><span><small>'+seq(i)+'</small>'+s.title+'</span>',()=>visit(i));
  b.firstElementChild.src=s.png.c;b.title=s.title;$('roll').append(b);
});
modes.forEach(b=>b.onclick=()=>select(b.dataset.mode));
$('all').onclick=()=>showSheet(!sheet);
let dragId=null;
function onPointer(e){
  const r=f.getBoundingClientRect();
  setSplit((e.clientX-r.left)/r.width*100);
}
f.onpointerdown=e=>{
  if(!pairs()||!e.isPrimary||e.button!==0)return;
  dragId=e.pointerId;
  f.setPointerCapture(e.pointerId);f.classList.add('drag');
  onPointer(e);
};
f.onpointermove=e=>{if(dragId===e.pointerId)onPointer(e)};
f.onlostpointercapture=()=>{dragId=null;f.classList.remove('drag')};
f.ondblclick=()=>{if(pairs())setSplit(50)};
f.onclick=()=>{if(!pairs())openZoom()};
function applyFocus(on){
  focus=on;document.body.classList.toggle('focus',on);
  if(on)$('exitFocus').focus({preventScroll:true});
}
function toggleFocus(){
  if(focus){
    applyFocus(false);
    if(document.fullscreenElement)document.exitFullscreen().catch(()=>{});
  }else{
    applyFocus(true);
    try{document.documentElement.requestFullscreen?.().catch(()=>{})}catch{}
  }
}
document.addEventListener('fullscreenchange',()=>{if(!document.fullscreenElement)applyFocus(false)});
$('expandView').onclick=$('exitFocus').onclick=toggleFocus;
$('previous').onclick=()=>visit(pos-1);$('next').onclick=()=>visit(pos+1);
function zoomLetter(k){
  const s=current();
  if(!s.png[k])return;
  zkey=k;
  setImage($('original'),s,k);
  $('original').width=s.w;$('original').height=s.h;
  $('zlabel').innerHTML='<b>'+s.title+' · '+label(s,k,true)+'</b><span class="meta">'+pixels(s)+' px</span>';
  $('save').href=s.png[k];$('save').download=s.id+'_'+k+'.png';
  for(const b of $('zseg').children)b.setAttribute('aria-pressed',b.dataset.key===k);
}
function fitZoom(on){
  fitted=on;viewport.classList.toggle('fit',on);$('fit').textContent=on?'查看 100%':'适应窗口';
  if(!on)requestAnimationFrame(()=>{
    viewport.scrollLeft=(viewport.scrollWidth-viewport.clientWidth)/2;
    viewport.scrollTop=(viewport.scrollHeight-viewport.clientHeight)/2;
  });
}
function openZoom(){
  const s=current(), m=active();
  $('zseg').replaceChildren();
  for(const k in s.png){
    const b=btn(k.toUpperCase(),()=>zoomLetter(k));b.dataset.key=k;b.title=label(s,k);$('zseg').append(b);
  }
  zoomLetter(m[m.length-1]);dlg.showModal();fitZoom(false);
}
let grab=null;
viewport.onpointerdown=e=>{
  if(fitted||e.pointerType==='touch'||e.button!==0)return;
  grab={x:e.clientX,y:e.clientY,l:viewport.scrollLeft,t:viewport.scrollTop};
  viewport.classList.add('drag');viewport.setPointerCapture(e.pointerId);
};
viewport.onpointermove=e=>{if(grab){viewport.scrollLeft=grab.l+grab.x-e.clientX;viewport.scrollTop=grab.t+grab.y-e.clientY}};
viewport.onlostpointercapture=()=>{grab=null;viewport.classList.remove('drag')};
$('original').onclick=()=>{if(fitted)fitZoom(false)};
$('open').onclick=openZoom;$('fit').onclick=()=>fitZoom(!fitted);$('dismiss').onclick=()=>dlg.close();
document.addEventListener('keydown',e=>{
  if(e.ctrlKey||e.metaKey||e.altKey)return;
  const k=e.key.toLowerCase(), letters=Object.keys(current().png);
  if(dlg.open){
    if(letters.includes(k))zoomLetter(k);
    return;
  }
  if(sheet){if(k==='escape')showSheet(false);return}
  if(k==='escape'&&focus){toggleFocus();return}
  if(k==='f'){toggleFocus();return}
  if(k==='o'){openZoom();return}
  if(k==='arrowdown'||k==='arrowup'){e.preventDefault();visit(pos+(k==='arrowdown'?1:-1));return}
  if(letters.includes(k)){select(k);return}
  if(k===' '&&!e.repeat){e.preventDefault();select(pairs()?active()[1]:lastPair);return}
  if(!pairs())return;
  if(k==='arrowleft'||k==='arrowright'){e.preventDefault();setSplit(split+(k==='arrowright'?1:-1)*(e.shiftKey?10:2))}
  if(document.activeElement===range&&(k==='home'||k==='end')){e.preventDefault();setSplit(k==='home'?0:100)}
});
paint();
</script>
</body>
</html>
'''


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('source', type=Path, help='Directory containing the 21 PNG files and optional study reports')
    p.add_argument('output', type=Path, help='Standalone HTML output path')
    args = p.parse_args()
    try:
        sets = read_sets(args.source)
    except (OSError, ValueError) as err:
        p.error(str(err))
    for s in sets:
        print(s['id'], s['w'], s['h'], list(s['png']))
    data = json.dumps(sets, ensure_ascii=False, separators=(',', ':'))
    try:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(HTML.replace('__DATA__', data), encoding='utf-8')
    except OSError as err:
        p.error(str(err))
    print(f"{args.output}  {args.output.stat().st_size:,} bytes")


if __name__ == '__main__':
    main()
