"""Extract just the offline hydrography and street geometry for the miniature city boards."""
from pathlib import Path
import concurrent.futures
import json, math, os, sys, time
import mercantile, requests
import mapbox_vector_tile.decoder as decoder
import shapely as sh
from shapely.geometry import shape, LineString, Point, Polygon, box
from shapely.affinity import affine_transform
from shapely.ops import unary_union
from collections import Counter

root = Path(__file__).resolve().parents[3]
cache = root / 'build/37'
source = root / 'docs/cities/maps'
snapshot = '20261227_080001_pt'
endpoint = 'https://tiles.openfreemap.org/planet/' + snapshot + '/{}/{}/{}.pbf'
def fetch(t):
    path = cache / 'tiles' / ('%d-%d-%d.pbf' % tuple(t))
    if not path.exists():
        for retry in range(3):
            r = requests.get(endpoint.format(*t), headers={'User-Agent':'SantaTimeLoop/2.0 (+https://github.com/sergii-ziborov/Echo; offline city art)'},timeout=25)
            if r.status_code == 200: break
            time.sleep(3+retry)
        r.raise_for_status()
        path.write_bytes(r.content)
    return path

def parts(g,kind):
    if isinstance(g,kind):
        if not g.is_empty: yield g
    elif hasattr(g, 'geoms'):
        for piece in g.geoms: yield from parts(piece,kind)

def extract(row):
    key = row['id']
    x0,y0 = mercantile.xy(row['lon'],row['lat'])
    scaling = math.cos(math.radians(row['lat']))
    wet, roads, spans, courses=[],[],[],[]
    for t in row['tiles']:
        tile = decoder.TileData(fetch(t).read_bytes())
        for i in reversed(range(len(tile.tile.layers))):
            if tile.tile.layers[i].name not in ('water','waterway','transportation'):
                del tile.tile.layers[i]
        d = tile.get_message()
        z,x,y=t
        x1,y1,x2,y2 = mercantile.xy_bounds(x,y,z)
        for layer,data in d.items():
            step=(x2-x1)/data['extent']*scaling
            for f in data['features']:
                p = f['properties']
                kind = p.get('class','')
                if p.get('brunnel')=='tunnel' or p.get('indoor') or p.get('intermittent')==1 and key!='saf':continue
                bridge = p.get('brunnel')=='bridge'
                if layer=='water' and kind not in ('lake','ocean','river','canal','dock','reservoir'):continue
                if layer=='waterway' and kind not in ('river','canal','stream'):continue
                if layer=='transportation' and not bridge and not (key in ('ven','sto','tll','sxb','jer','edi','ams') and kind == 'path') and kind not in ('trunk','motorway','primary','secondary','tertiary','minor','pedestrian','raceway','transit'):continue
                g=affine_transform(shape(f['geometry']),[step,0,0,step,(x1-x0)*scaling,(y1-y0)*scaling])
                if layer=='water':
                    wet.extend(parts(sh.make_valid(g),Polygon))
                elif layer=='waterway':
                    courses.extend((line,p.get('name',''),kind) for line in parts(g,LineString))
                else:
                    for line in parts(g,LineString):
                        if bridge: spans.append((line,kind))
                        else: roads.append((line,kind))
    water = unary_union(wet).simplify(.55)
    import pickle
    (cache/(key+'.pickle')).write_bytes(pickle.dumps((water,roads,spans,courses)))
    nearby=sorted([(g.distance(Point(0,0)),g,k) for g,k in spans],key=lambda x:x[0])
    result = [key,'wet' if water.contains(Point(0,0)) else 'dry',round(water.boundary.distance(Point(0,0))) if not water.is_empty else '-',len(roads),len(spans)]
    for distance,g,k in nearby[:2]:
        p,q=g.coords[0],g.coords[-1]
        result.append('%s %.0fm (%.0f,%.0f)-(%.0f,%.0f)'%(k,distance,*p,*q))
    return ' '.join(map(str,result))+' '+str(Counter(n for l,n,k in courses if l.distance(Point(0,0))<1200).most_common(5))

if __name__=='__main__':
    (cache/'tiles').mkdir(exist_ok=True,parents=True)
    rows=json.loads((source/'districts.json').read_text())
    if len(sys.argv)>1: rows=[r for r in rows if r['id'] in sys.argv[1:]]
    with concurrent.futures.ProcessPoolExecutor(3) as pool:
        for info in pool.map(extract,rows):print(info,flush=True)
