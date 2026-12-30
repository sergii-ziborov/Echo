import json, sys
from bisect import bisect_left
if not __debug__: raise RuntimeError("Run without -O")
from pathlib import Path
from cmath import exp
from math import tau

# Retain Appendix A unchanged for the historical constant-speed checks.
# Stagger crossings to clear the full team on precise routes, including
# star detours and the alternate New York approach. All offsets are ticks.
DEPARTURE_SHIFT = {('lon', 0): 24, ('ams', 0): 18, ('par', 0): 24, ('cgn', 0): 30,
                   ('nue', 0): 6, ('prg', 0): 24, ('bcn', 1): -24, ('ist', 1): -72,
                   ('jer', 0): 48, ('nyc', 1): 30, ('nyc', 2): 120}
CIRCLING_HELICOPTERS = {'prg', 'luz', 'ist', 'tyo', 'nyc'}

def scheduled_flights(key, flights, *, original=False):
    for i, (kind, t, side, y0, y1) in enumerate(flights):
        delay = 0 if original else DEPARTURE_SHIFT.get((key, i), 0)
        orbit = not original and kind == 'H' and key in CIRCLING_HELICOPTERS
        yield kind, t + delay, side, y0, y1, orbit

def aircraft_position(side, y0, y1, length, age, orbit):
    x0, x1 = (-80, 1080) if side == 'R' else (1080, -80)
    start = complex(x0, 10*y0)
    step = complex(x1-x0, 10*(y1-y0)) / length
    turn = age - length//2
    if orbit and turn > 0:
        if turn >= 192:
            return start + (age-192)*step
        omega = tau/192
        return start + (length//2 + (1-exp(-1j*omega*turn))/(1j*omega))*step
    return start + age*step


def along_track(positions, lengths, distance):
    i = max(1, bisect_left(lengths, distance))
    f = (distance - lengths[i - 1]) / (lengths[i] - lengths[i - 1])
    return positions[i - 1] + f * (positions[i] - positions[i - 1])

def point(v): return complex(*v)*10
def gap(a,b):                         # минимум |a + u (b-a)| на [0,1]
    d = b-a
    u = 0 if not d else max(0,min(1,-(a.conjugate()*d).real/abs(d)**2))
    return abs(a+u*d)
def test(row,watch,via=None,*,gain=0):
    key,cap,D,start,houses,towers,planes,star,finish = row
    if watch:
        houses = houses[:min(7,(len(houses)+1)//2+1)]
        cap,planes,star = min(cap,2),[],None
    goals = list(map(point,houses))
    p = [point(start)]
    assert all(52<=z.real<=948 and 52<=z.imag<=1448 for z in p+goals)
    assert all(abs(a-b)>=160 for i,a in enumerate(p+goals) for b in (p+goals)[:i])
    seen = set()
    boosted = None
    route = list(goals)
    if via is not None:
        route = [point(star[:2]) if k==0 else goals[k-1] for k in via]
    flights = list(scheduled_flights(key, planes, original=not gain))
    # Under rules 5 the lead tows the sleigh along its track. Interpolate
    # travelled distance independently of the game's bounded hitch samples.
    tow = (297 * (1.15 if watch else 1)) if gain else 0
    lengths = [0.0]
    seat = p[0]
    for target in route:
        while len(seen)<len(goals):
            coasting = abs(target-p[-1])<=18
            if coasting and (not tow or target != route[-1]): break
            n = len(p)
            a = p[-1]
            j = n-boosted if boosted else 0
            factor = 1+0.25*min(1,j/15,(181-j)/15) if 1<=j<=180 else 1
            travel = (260/60)*(1+gain*len(seen))*factor
            # The terminal flyby moves the seat over the already-recorded
            # approach. Swift checks the exit heading and traffic directly.
            b = a if coasting else a + (target-a)/abs(target-a)*travel
            lengths.append(lengths[-1] + travel)
            assert n<3600, key
            for x,y,r in ([] if coasting else towers):
                c = point([x,y])
                assert gap(a-c,b-c)>24+10*r, (key,n,"tower")
            for i in range(1,1+min(cap,n//D)) if not coasting else ():
                t = n-i*D
                if t==0: assert abs(b-p[0])>48, (key,n,"spawn")
                else: assert gap(a-p[t-1],b-p[t])>48, (key,n,"echo")
                # Once both sleighs have left their starting berths, compare
                # the two swept seats along the same track at different delays.
                if gain and t > 24 and lengths[t-1] >= tow * 0.72:
                    silver = along_track(p, lengths, lengths[t-1] - tow * 0.72)
                    following = along_track(p, lengths, lengths[t] - tow * 0.72)
                    live = along_track(p, lengths, lengths[-1] - tow)
                    assert gap(seat-silver, live-following)>42, (key,n,"silver sleigh")
            for kind,t,side,y0,y1,orbit in ([] if coasting else flights):
                length = dict(P=300,S=300,H=360,J=180)[kind]
                if t<n<=t+length+192*orbit:
                    prev = aircraft_position(side,y0,y1,length,n-t-1,orbit)
                    now = aircraft_position(side,y0,y1,length,n-t,orbit)
                    rotor = 6 if gain and kind == "H" else 0
                    assert gap(a-prev,b-now)>60+rotor, (key,n,"air")
                    # Each pair and the seat take the curved track in turn.
                    # The production simulation also checks the initial berth.
                    if gain:
                        for offset in (58,110,162,214,297):
                            if lengths[-2] < offset: continue
                            before = along_track(p, lengths, lengths[-2] - offset)
                            after = along_track(p, lengths, lengths[-1] - offset)
                            radius = 62 if offset == 297 else 65
                            assert gap(before-prev, after-now) > radius+rotor, (key,n,"tow",offset)
            if star and star[2]<n<=star[2]+240:
                c = point(star[:2])
                if gap(a-c,b-c)<=54 and boosted is None:
                    assert via is not None, (key,n,"star on route")
                    boosted = n
            p.append(b)
            behind = lengths[-1] - tow
            if behind >= 0:
                new_seat = along_track(p, lengths, behind)
                for j,c in enumerate(goals):
                    if gap(seat-c,new_seat-c)<=64: seen.add(j)
                seat = new_seat
    assert len(seen)==len(goals), (key,len(seen))
    if via is not None:
        assert boosted and len(p)-1>boosted
        return boosted,len(p)-1
    if not watch:
        assert len(p)-1 >= cap*D+60, (key,len(p)-1)
        if not gain: assert len(p)-1 == finish, (key,len(p)-1)
    return len(p)-1

# house index (1-based), pickup tick, finish tick
via_cases = {'bgo': [2, 281, 669],
 'edi': [2, 219, 695],
 'lon': [2, 305, 721],
 'ams': [2, 336, 718],
 'bru': [3, 337, 771],
 'sxb': [1, 195, 779],
 'cgn': [4, 375, 739],
 'nue': [5, 622, 865],
 'prg': [4, 422, 817],
 'szg': [4, 421, 959],
 'inn': [2, 367, 956],
 'luz': [2, 263, 985],
 'ven': [3, 373, 990],
 'bcn': [6, 679, 1305],
 'lis': [2, 271, 1026],
 'ist': [3, 343, 1009],
 'jer': [3, 315, 974],
 'yvr': [7, 729, 1160],
 'yqb': [6, 576, 1161],
 'nyc': [7, 638, 1334]}


def controls(rows, *, gain=0.003):
    """Rules 5 check the towed team against scheduled air traffic. Use zero for the original Appendix B."""
    assert set(via_cases)=={r[0] for r in rows if r[7]}
    for row in rows:
        key=row[0]
        standard=test(row,False,gain=gain)
        wrist=test(row,True,gain=gain)
        via_result=None
        if key in via_cases:
            after,pickup,want=via_cases[key]
            route=list(range(1,len(row[4])+1))
            route.insert(after,0)
            via_result=test(row,False,route,gain=gain)
            assert via_result[1] < standard, (key,via_result)
            if not gain: assert via_result == (pickup,want), (key,via_result)
        yield key, standard, wrist, via_result


if __name__ == '__main__':
    text = Path(sys.argv[1]).read_text(encoding="utf-8")
    rows = json.loads(text.split("<!-- CITY_DATA_V3 -->",1)[1].split(chr(96)*3+"json",1)[1].split(chr(96)*3,1)[0])
    assert len(rows) == len({r[0] for r in rows}) == 30
    ticks=via_count=0
    for key,standard,wrist,via_result in controls(rows, gain=0):
        ticks+=standard
        via_count+=int(via_result is not None)
        print(key,"phone",standard,"watch",wrist,"via",via_result)
    print("OK",len(rows),"phone,",len(rows),"watch,",via_count,"stars,",ticks/60,"seconds")
