from pathlib import Path
import base64
P=Path(__file__).resolve().parent
def img(r,k):
 return 'data:image/png;base64,'+base64.b64encode((P/f'QA/R{r}_{k}.png').read_bytes()).decode()
s="""<!doctype html><html lang=zh-CN><meta charset=utf-8><meta name=viewport content="width=device-width, initial-scale=1">
<title>C&amp;NW 1066 · R23 / R24</title><style>
*{box-sizing:border-box}body{margin:auto;background:#101d1c;color:#f4f1e7;font:16px/1.6 system-ui;max-width:1040px;padding:24px}header,footer{color:#adc0b8;font-size:14px;letter-spacing:.08em}h1{font:600 clamp(22px,4vw,34px) system-ui;margin:.3em 0}nav{display:flex;gap:8px;flex-wrap:wrap;margin:16px 0}button{border:1px solid #536961;background:#19312e;color:#eaf1e8;border-radius:6px;font:inherit;padding:6px 14px;cursor:pointer}button[aria-pressed=true]{background:#f6bc40;color:#192820;border-color:#f6bc40}
figure{max-width:min(100%,83vh);margin:0 auto;position:relative;border-radius:8px;overflow:hidden;--cut:50%}img{display:block;width:100%}img+img{position:absolute;inset:0;clip-path:inset(0 0 0 var(--cut))}
input{opacity:0;position:absolute;inset:0;width:100%;height:100%;margin:0;cursor:ew-resize;touch-action:pan-y}figure:focus-within{outline:2px solid #f4b622}i{position:absolute;top:0;bottom:0;left:var(--cut);border-left:2px solid white;pointer-events:none}i:after{content:'↔';background:white;color:#172924;border-radius:50%;padding:4px 10px;position:absolute;top:50%;transform:translate(-50%,-50%)}b{position:absolute;top:12px;left:12px;background:#112421da;padding:4px 10px;border-radius:5px;font-size:13px}b+b{left:auto;right:12px;color:#ffc554}p{margin:12px auto;color:#d8e0d5}footer{border-top:1px solid #435a54;padding-top:12px}
</style><header>RAILWAY MODELING　/　PHASE 2　·　07 · 涂装、标识与材质</header>
<h1>ALCO RS-1　C&amp;NW #1066</h1>
<nav><button>01　驾驶室</button><button>02　长罩端</button><button>03　机罩</button><button>04　短罩端</button><button>05　底架</button></nav>
"""
for k,label in [('cab','深绿驾驶室上的 CNW 与 1066 分两行排列。R23 保留原有的 Ball and Bar 徽标。'),('nose','宽 V 纹、端面号牌、车灯及扶手。长罩端参考 1959 年的 #1081。'),('hood','车号从检修门移至驾驶室。比较黄绿分界、把手与百叶的漆面。'),('back','另一侧的正读车号及短罩端。短罩端纹按长罩端推定。'),('frame','观察前端方向标记 F、边梁、台阶、弹簧和轮箍的反光。')]:
 s+=f'<section hidden><figure><img alt="R23" src="{img(23,k)}"><img alt="R24" src="{img(24,k)}"><b>R23 · 修正前</b><b>R24 · 候选</b><i></i><input aria-label="对照分界" type=range min=0 max=100 value=50></figure><p>{label}</p></section>'
s+="""<footer>拖动分界线或用方向键比较两版。相机、灯光和姿态相同。早期运营涂装推定。参考 C&NW 1081（1959）及 1068（1974），尚无同年代 #1066 实车照片。</footer>
<script>const buttons=[...document.querySelectorAll('button')],sections=[...document.querySelectorAll('section')];
buttons.forEach((b,i)=>{b.onclick=()=>sections.forEach((s,j)=>{s.hidden=i!==j;buttons[j].setAttribute('aria-pressed',String(i===j))})});
document.querySelectorAll('input').forEach(el=>el.oninput=()=>el.parentElement.style.setProperty('--cut',el.value+'%'));buttons[0].click()</script></html>"""
(P/'CNW1066_R23_R24.html').write_text(s)
