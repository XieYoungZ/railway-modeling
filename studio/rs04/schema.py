"""Validation shared by the local Blender workflow and the optional preview server."""
import json
from pathlib import Path
import math

HERE = Path(__file__).resolve().parent
PROFILES = json.loads((HERE/'profiles.json').read_text(encoding='utf-8'))
LIMITS = json.loads((HERE/'limits.json').read_text(encoding='utf-8'))
LIGHTS = ['01 Key','02 Fill','03 Rim','04 Strip','05 Wall wash','06 Nose']


def validate(p):
    def check(ok, key):
        if not ok:
            raise ValueError('Invalid Studio preset field ' + key)

    def num(n, lo, hi):
        return type(n) in (int, float) and lo <= n <= hi

    def vector(v, lo=-1000, hi=1000):
        return type(v) is list and len(v)==3 and all(num(n, lo, hi) for n in v)

    def fields(obj, key):
        for k, (lo, hi) in LIMITS[key].items():
            check(num(obj[k],lo,hi), key+'.'+k)

    check(p['schema']=='railway.studio/1','schema')
    check(p['vehicle'] in PROFILES and p['revision']==PROFILES[p['vehicle']]['version'],'vehicle')
    check(type(p['shot']) is int and 0<=p['shot']<5,'shot')
    for key in ('camera','paint','backdrop','render'):
        fields(p[key], key)
    c, b, r = p['camera'],p['backdrop'],p['render']
    check(c['sensor_mm']==36 and type(c['dof']) is bool,'camera')
    pos, aim = c['position'], c['target']
    check(vector(pos) and vector(aim) and pos[2]>=.05999,'position')
    d=math.dist(pos,aim)
    check(1.19999<=d<=93.00001 and .09999<=math.acos((pos[2]-aim[2])/d)<=math.pi/2+.08001,'angle')
    check(vector(b['color'],0,1) and type(b['track']) is bool and vector(r['world'],0,1),'background')
    check(r['width'] in (1280,1920,2560,3840,7680) and r['height']==r['width']*9//16,'resolution')
    check(r['format'] in ('jpeg','png','pdf') and type(r['quality']) is int and 50<=r['quality']<=100,'format')
    check(len(p['lights'])==6,'lights')
    for name,l in zip(LIGHTS,p['lights']):
        fields(l,'light')
        check(l['name']==name and type(l['on']) is bool and vector(l['color'],0,1),name)
        pos,aim=l['position'],l['target']
        check(vector(pos) and vector(aim) and math.dist(pos,aim)>.00001,name)
        check(-35<=pos[0]<=35 and -30<=pos[1]<=30 and .1<=pos[2]<=30,name)
    return p


def read(path):
    if Path(path).stat().st_size>65536:
        raise ValueError('Preset exceeds 64 KiB')
    return validate(json.loads(Path(path).read_text(encoding='utf-8')))
