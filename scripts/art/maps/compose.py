"""Compose the offline Christmas atlas. All layers share the same local projection."""
import concurrent.futures
import json
import math
import pickle
import sys

import mercantile
import numpy as np
import shapely as sh
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import nearest_points

import boats
import streets
from extract import root, source, cache, parts

board = box(-306, -506, 1306, 2006)
catalog = {r[0]: r for r in json.loads((source.parent / 'catalog-v3.json').read_text())}
atlas = root / 'Echo/Christmas/Flight/TownGeography.json'


def channels(key, w, courses, unit):
    if key in ('tll', 'edi', 'jer', 'bcn'):
        return Polygon()
    w = sh.union_all([p for p in parts(w, Polygon)
                      if p.area > (32 * unit)**2 or p.length > 380 * unit])
    # Smaller mapped rivers are lines at the chosen tile zoom.
    names = {'saf': 'Santa Fe River', 'tyo': '古川', 'kyo': '鴨川'}
    if key in names:
        w = sh.union_all([w] + [g.buffer(11 * unit) for g, n, _ in courses if n == names[key]])
    if key in ('ven', 'ams'):
        w = w.buffer(-5).buffer(5)  # omit alleys of water too small to read
    return w.simplify(unit * 1.2)


def footprints(key):
    row = catalog[key]
    # Preserve all original challenge coordinates and recorded solutions.
    for x, y in row[4]:
        yield Point(10*x, 10*y-15), 99
    if key not in ('rov', 'lon', 'ams', 'sxb', 'prg', 'luz', 'ven'):
        for x, y, _ in row[5]:
            yield Point(10*x, 10*y-81), 110
        if not row[5]:
            centers = dict(sto=(492, 663), cph=(499, 827), bgo=(476, 764), inn=(439, 682), rom=(470, 777))
            yield Point(centers.get(key, (475, 602))), 115


def displacement(origin, delta, spread):
    # Cartographic generalisation: move both banks, adjacent streets and
    # crossings together, without punching circular holes in the river.
    def deform(xy):
        d2 = np.sum((xy - origin)**2, axis=1, keepdims=True)
        return xy + delta * np.exp(-d2 / (2 * spread**2))
    return deform


def separate(water, key):
    targets = list(footprints(key))
    warps = []
    if water.is_empty:
        return water, warps
    water = sh.segmentize(water, 11)
    for _ in range(60):
        failures = []
        for p, r in targets:
            d = water.distance(p)
            if d >= r: continue
            q = nearest_points(water.boundary, p)[0]
            outside = not water.contains(p)
            v = np.array(q.coords[0]) - p.coords[0]
            d = np.linalg.norm(v) * (1 if outside else -1)
            failures.append((r-d, v/d, np.array(q.coords[0])))
        if not failures: break
        deficit, normal, origin = max(failures, key=lambda f: f[0])
        warp = displacement(origin, normal * min(deficit+1.5, 50), min(145, max(65, deficit*1.9)))
        water = sh.transform(water, warp)
        warps.append(warp)
    if key == 'sxb':
        # Line up the navigable inner channel with the opening in the
        # orthographic three-tower miniature, keeping all four branches.
        align = displacement((520, 839), np.array([-18.0, 0]), 58)
        water = sh.transform(water, align)
        warps.append(align)
    water = sh.set_precision(water.simplify(1.35), .1)
    for p, r in targets:
        if water.distance(p) < r-2:
            raise ValueError((key, p, r, water.distance(p)))
    return water, warps


def compose(row):
    key = row['id']
    w, roads, spans, courses = pickle.loads((cache / (key+'.pickle')).read_bytes())
    x, y, m, angle = row['frame']
    c, s = math.cos(math.radians(angle))/m, math.sin(math.radians(angle))/m
    def project(xy):
        return xy @ np.array([[c, s], [-s, c]]) + (x, y)

    w = sh.transform(channels(key, w, courses, row['unit']), project)
    w, warps = separate(w.intersection(board), key)
    w = sh.orient_polygons(w.intersection(board))
    def adjust(geometry):
        for warp in warps:
            geometry = sh.transform(geometry, warp)
        return geometry

    def lines(features):
        if not features: return []
        shapes = sh.transform([f[0] for f in features], project)
        indices = np.flatnonzero(sh.intersects(shapes, board))
        selection = sh.intersection(shapes[indices], board)
        if warps: selection = adjust(sh.segmentize(selection, 23))
        return [(line, *features[i][1:]) for g, i in zip(selection, indices)
                for line in parts(g, LineString)]

    def crossing():
        if 'crossing' not in row: return None
        anchor = np.array(mercantile.xy(row['lon'], row['lat']))
        def point(end):
            lat, lon = row['crossing'][end]
            return (mercantile.xy(lon, lat) - anchor) * math.cos(math.radians(row['lat']))
        axis = adjust(sh.segmentize(sh.transform(LineString([point('west'), point('east')]), project), 10))
        a, b = sh.get_coordinates(axis)[[0,-1]]
        unit = (b-a) / np.linalg.norm(b-a)
        for tip, sign in [(a,-1), (b,1)]:
            for _ in range(56):
                if w.distance(Point(tip)) >= 15: break
                tip += unit * sign * 3
        deck = LineString([a,b])
        if not board.covers(deck) or not deck.intersects(w) or w.distance(deck.boundary) < 14:
            print('Check deck', key, deck, w.distance(deck.boundary), flush=True)
            return None
        return deck

    hero = crossing()
    ways, bridges = streets.select(key, w, lines(roads), lines(spans), hero)
    trips = boats.select(key, w, lines(courses))
    def lane(pair):
        return dict(width=pair[0], points=pair[1])
    rings = [sh.get_coordinates(ring)[:-1].round(1).tolist()
             for polygon in parts(w, Polygon) for ring in (polygon.exterior, *polygon.interiors)]
    print(key, len(warps), len(ways), len(bridges), len(trips),
          sh.get_coordinates(hero).round().tolist() if hero else '', flush=True)
    return key, dict(rings=rings, streets=list(map(lane, ways)), bridges=list(map(lane, bridges)),
                     boats=trips, crossing=sh.get_coordinates(hero).round(1).tolist() if hero else [])


if __name__ == '__main__':
    rows = json.loads((source/'districts.json').read_text())
    if len(sys.argv) > 1:
        rows = [r for r in rows if r['id'] in sys.argv[1:]]
    with concurrent.futures.ProcessPoolExecutor(3) as pool:
        data = dict(pool.map(compose, rows))
    if len(data) == len(catalog):
        atlas.write_text('{\n' + ',\n'.join(json.dumps(k)+':'+json.dumps(v, separators=(',', ':'))
                                            for k, v in data.items()) + '\n}\n')
    else:
        (cache/'subset.json').write_text(json.dumps(data))
