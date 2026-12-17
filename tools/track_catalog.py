"""Generate a self-contained, read-only catalogue from the curated CSV."""
import csv
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
TEMPLATE = """<!doctype html>
<html lang="zh-CN">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Railway · KATO N 系列轨件索引</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#f7f5ef;color:#163e36;font:15px/1.6 system-ui,"Microsoft YaHei",sans-serif}
header{background:#143e36;color:#fffaf0;padding:30px 0 25px}
main,.wrap{width:min(1160px,92%);margin:auto}
h1{font-size:clamp(24px,4vw,34px);font-weight:650;margin:6px 0 12px}
p{margin:5px 0}header p{color:#c4dad1}small{color:#f4c980;letter-spacing:2px}
strong{color:#ffd184}button,input,select{font:inherit;border-radius:8px;border:1px solid #bfccc5;background:white;color:inherit;padding:8px 13px}
button,select{cursor:pointer}button.active{background:#174939;color:white;border-color:#174939}
button:hover,select:hover,input:hover{border-color:#147455}
nav,form,.info{display:flex;gap:8px;align-items:center;flex-wrap:wrap}nav{margin:20px 0 12px}
input{flex:1;min-width:180px}.info{justify-content:space-between;margin:14px 0;color:#506e64}
.list{max-height:63vh;overflow:auto;border:1px solid #dce1dc;border-radius:12px;background:white}
table{width:100%;border-collapse:collapse;font-variant-numeric:tabular-nums;text-align:left;font-size:14px}
thead{position:sticky;top:0;background:#e7eee8}td,th{padding:13px 14px;border-bottom:1px solid #e1e7e3;vertical-align:top}
td:first-child,th,td:nth-child(3),td:nth-child(4){white-space:nowrap}
td:nth-child(2){min-width:190px}td:last-child{min-width:116px}tr:hover td{background:#f7f9ed}
a{color:#10634f;margin-right:6px;text-underline-offset:3px}em{font-style:normal;display:block;font-size:13px;color:#56756b}
b{display:block;color:#ad461b}footer{color:#597369;margin:16px auto 35px;font-size:13px}#empty{padding:18px}
</style>
<header><div class="wrap">
<small>RAILWAY &nbsp; / &nbsp; REFERENCE &nbsp; 01</small>
<h1>KATO · N 系列轨件与配套目录</h1>
<p>日本官网 <strong>354</strong> 个品番，另补 V5-PC 和 V6-PC。<strong>149</strong> 项已记录尺寸或角度。</p>
<p>首盒 M1-PC &nbsp; · &nbsp; 16 节 &nbsp; · &nbsp; 每侧直道 109.12 m &nbsp; · &nbsp; 弯道 R50.40 m &nbsp; · &nbsp; 全长 534.91 m</p>
</div></header>
<main>
<nav id="modes"></nav>
<form onsubmit="return false">
<input type="search" aria-label="搜索目录" id="search" placeholder="品番、名称或规格，例如 20-854、R315、供电轨、道岔">
<select aria-label="分类" id="category"><option value="">所有分类</option></select>
<button type="button" id="clear">清除筛选</button>
</form>
<div class="info"><span id="total" aria-live="polite"></span><span>尺寸按 1:160 换算　·　点击品番查看官方资料</span></div>
<div class="list"><table>
<thead><tr><th>品番 / 代号</th><th>类别 / 商品名</th><th>铁路等效</th><th>N 规格</th><th>角度</th><th>用途 / 进度</th></tr></thead>
<tbody id="items"></tbody></table><div id="empty" hidden>没有匹配的条目，可试试缩短关键字。</div></div>
<footer>本项目独立整理，覆盖日本 UNITRACK 网站的单品、套装、控制设备、站场、街车和小型铁路栏目。含配件与车辆，未覆盖历年停产品。空白尺寸表示待核实或不适用。弯轨标半径，转盘标出口间隔，伸缩轨标范围。铁路等效为游戏换算值。轨距另按 9 mm 对应 1.435 m 处理。开箱只发放表中标明数量的轨件，RS-1 由游戏另配。<br>
<a href="https://unitrack.katomodels.com/pdf/N_TheUnitrackSystem2024.pdf" target="_blank" rel="noopener">官方系统图</a>
<a href="https://www.katomodels.com/product/n/unitrack_pc_m1" target="_blank" rel="noopener">首盒产品页</a></footer>
</main>
<script>
const data=__ROWS__, get=id=>document.getElementById(id)
const modes={"首盒 6 种":p=>p.m1_qty,"全部品番":()=>true,"有尺寸或角度":p=>p.length_mm||p.radius_mm||p.angle_deg,
"道岔与交叉":p=>/道岔|ポイント|交差/.test(p.categories+p.name_ja),"转盘与机库":p=>/转盘|機関庫/.test(p.categories+p.name_ja)}
let active=Object.keys(modes)[0]
const groups=p=>p.categories.split(' / ')
for(const name of [...new Set(data.flatMap(groups))].sort((a,b)=>a.localeCompare(b,'zh'))){
 get('category').add(new Option(name,name))
}
function selectMode(name){
 active=name
 get('category').value=get('search').value=''
 draw()
}
for(const name of Object.keys(modes)){
 const b=document.createElement('button')
 b.onclick=()=>selectMode(name)
 b.textContent=name
 get('modes').append(b)
}
function dims(p,u){
 const length=p['length_'+u],hi=p['max_length_'+u],r=p['radius_'+u],inner=p['inner_radius_'+u]
 const parts=[]
 if(length)parts.push(length+(hi?'–'+hi:'')+' '+u)
 if(r)parts.push('R'+r+(inner?'/'+inner:'')+' '+u)
 return parts.join(' · ')||'—'
}
function note(p){
 if(p.m1_qty)return '可铺 × '+p.m1_qty
 if(p.item==='20-854')return '首盒套装'
 return p.note||'仅收录'
}
function add(container,tag,txt){
 const node=document.createElement(tag)
 node.textContent=txt
 container.append(node)
 return node
}
function draw(){
 for(const b of get('modes').children){
  const on=b.textContent===active
  b.classList.toggle('active',on)
  b.setAttribute('aria-pressed',on)
 }
 const words=get('search').value.trim().toLowerCase().split(/ +/)
 const selected=get('category').value
 const items=get('items')
 items.replaceChildren()
 for(const p of data){
  if(!modes[active](p)||(selected&&!groups(p).includes(selected)))continue
  const eq=dims(p,'m'),n=dims(p,'mm'),alias=p.name_ja.replace('フィーダー線路','供电轨').replace('リレーラー線路','复轨直轨').replace('ポイント','道岔').replace('機関庫','机库').replace('直線線路','直轨').replace('曲線線路','弯轨')
  const haystack=[p.item,p.code,p.categories,p.name_ja,p.note,eq,n,p.angle_deg+'°',alias,note(p)].join(' ').toLowerCase()
  if(!words.every(w=>haystack.includes(w)))continue
  const tr=items.insertRow(),id=tr.insertCell(),title=tr.insertCell()
  p.sources.split(' ').forEach((src,i)=>{
   const a=add(id,'a',i?'↗':p.item)
   a.target='_blank'
   a.rel='noopener'
   a.href=src
  })
  add(id,'em',p.code)
  add(title,'span',p.categories)
  add(title,'em',p.name_ja)
  for(const val of [eq,n,p.angle_deg?p.angle_deg+'°':'—'])tr.insertCell().textContent=val
  add(tr.insertCell(),p.m1_qty?'b':'span',note(p))
 }
 get('total').textContent='当前显示 '+items.rows.length+' / '+data.length+' 项'
 get('empty').hidden=items.rows.length!==0
 document.querySelector('.list').scrollTop=0
}
function filter(){if(active==='首盒 6 种')active='全部品番';draw()}
get('search').oninput=filter
get('category').onchange=filter
get('clear').onclick=()=>selectMode('全部品番')
draw()
</script></html>
"""


def generate(dst):
    with (ROOT / 'assets/tracks/kato_catalog.csv').open(encoding='utf8', newline='') as f:
        rows = list(csv.DictReader(f))
    data = json.dumps(rows, ensure_ascii=False).replace('<', r'\u003c')
    dst.write_text(TEMPLATE.replace('__ROWS__', data), encoding='utf8')


if __name__ == '__main__':
    generate(Path(sys.argv[1]))
