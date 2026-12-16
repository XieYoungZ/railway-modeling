from pathlib import Path
from subprocess import run
ink='#0b392d';aqua='#14685f';muted='#476567'
def box(x,y,w,h,c):
 parts.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{c}"/>')
def label(x,y,txt,size=26,c=ink,b=500,align='start'):
 parts.append(f'<text font-family="Noto Sans CJK SC" x="{x}" y="{y}" font-size="{size}" font-weight="{b}" text-anchor="{align}" fill="{c}">{txt.replace("&","&amp;")}</text>')
def img(name,x,y,w,h):
 parts.append(f'<image href="{name}.png" x="{x}" y="{y}" width="{w}" height="{h}" preserveAspectRatio="xMidYMid meet"/>')
def header(H,title,ix):
 parts.clear();parts.append(f'<svg xmlns="http://www.w3.org/2000/svg" width="1920" height="{H}">')
 box(0,0,1920,H,'#eef2f1');box(0,0,1920,120,ink);box(53,33,9,56,'#ffca47')
 label(86,80,'ALCO RS-1   /   C&NW 1066',49,'white',700);label(920,76,title,33,'white',600)
 label(1862,75,'PHASE  1.1      /      R12      •      '+ix,26,'#ffca47',600,'end')
def save(name):
 Path(name+'.svg').write_text(''.join(parts)+'</svg>')
 run(['inkscape',name+'.svg','--export-filename='+name+'.png'],check=True)
parts=[]
header(1670,'芝加哥与西北铁路   /   1953','01')
box(0,120,1920,970,'#dbe3e1')
img('hero',0,120,1920,970)
label(60,1192,'B 端   /   反侧与短罩',34,ink,700)
img('reverse',12,1202,1020,455)
label(1120,1192,'C&NW    •    SYSTEM',37,ink,700)
for x,col,txt in [(1120,'#f4b622','Stagecoach Yellow'),(1500,'#104735','Candy Apple Green')]:
 box(x,1255,320,43,col);label(x,1341,txt,26,ink,600)
label(1120,1438,'48,904  三角面      /      321  节点      /      22  材质',28,ink,600)
label(1120,1513,'车身图集     4096 × 2048    •    sRGB',27,muted)
label(1120,1587,'色值、徽标位置及端纹为年代参考复原。',26,muted)
save('CNW1066_R12')
header(2140,'涂装对照与标识','02')
for i,(k,v) in enumerate([('baseline','R11    /    灰模'),('side','R12    /    黄绿涂装')]):
 y=120+557*i
 box(0,y,1920,557,['#e4e9e8','#d2dddc'][i]);img(k,0,y+27,1920,530);label(50,y+45,v,26,ink,700)
label(48,1303,'驾驶室   /   System 徽标',31,ink,700)
label(1010,1303,'长罩端   /   车号与双 V 纹',31,ink,700)
img('cab',15,1335,962,680);img('nose',975,1326,930,765)
label(48,2080,'两侧独立投影   •   端部号码板与灯镜分离   •   车身标识使用 UV0',25,muted)
save('CNW1066_R12_Detail')
