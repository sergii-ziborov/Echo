"""Select readable routes and real above-water crossings for a miniature board."""
from collections import defaultdict
from itertools import chain, combinations, groupby
from math import hypot

import numpy as np
import shapely as sh
from shapely.geometry import LineString, box

_BOARD = box(-280, -480, 1280, 1980)
_VIEW = box(0, 0, 1000, 1500)
_WIDTH = dict(motorway=27, trunk=26, primary=25, secondary=23, tertiary=20,
              minor=17, pedestrian=16, path=16)
_DECK = dict(_WIDTH, service=16, busway=18, rail=19, transit=18)


def _lines(geometry):
    for line in sh.get_parts(geometry):
        if isinstance(line, LineString) and line.length > 0:
            yield line


def _vector(start, end):
    x, y = end[0] - start[0], end[1] - start[1]
    length = hypot(x, y) or 1
    return x / length, y / length


def _routes(features, widths):
    """Deduplicate tile edges, then follow the straightest branch at junctions."""
    by_kind = defaultdict(list)
    for line, kind in features:
        if kind in widths and _BOARD.intersects(line):
            by_kind[kind].append(line)
    for kind, pieces in by_kind.items():
        lines = list(_lines(sh.line_merge(sh.union_all(pieces).intersection(_BOARD))))
        junctions = defaultdict(list)
        for i, line in enumerate(lines):
            if line.is_ring:
                continue
            for end in (0, -1):
                anchor = line.coords[end]
                near = line.interpolate(min(12, line.length) * (1 if end == 0 else -1))
                junctions[anchor].append(((i, end), _vector(anchor, near.coords[0])))
        # GEOS line_merge stops even at straight four-way intersections.
        pairs = {}
        for exits in junctions.values():
            turns = [(a[0]*b[0] + a[1]*b[1], i, j)
                     for (i, a), (j, b) in combinations(exits, 2)]
            for dot, i, j in sorted(turns):
                if dot < -0.87 and i not in pairs and j not in pairs:
                    pairs[i], pairs[j] = j, i
        used = set()
        for i in range(len(lines)):
            for end in (0, -1):
                if i in used or (i, end) in pairs:
                    continue
                coords = []
                position = i, end
                while position and position[0] not in used:
                    j, start = position
                    used.add(j)
                    next_coords = lines[j].coords[::1 if start == 0 else -1]
                    coords.extend(next_coords[1:] if coords else next_coords)
                    position = pairs.get((j, -1 - start))
                yield LineString(coords), kind


def _decks(water, spans, hero):
    if water.is_empty:
        return []
    # The source deck may stop almost exactly on the shoreline. Allow only
    # short abutments, never a new span invented between two nearby roads.
    banks = water.buffer(22)
    options = []
    for line, kind in _routes(spans, _DECK):
        if line.length < 6 or not line.intersects(water) or line.is_ring:
            continue
        coords = list(line.simplify(1.4).coords)
        for end in (0, -1):
            x, y = coords[end]
            dx, dy = _vector(coords[1 if end == 0 else -2], (x, y))
            coords.insert(0 if end == 0 else len(coords), (x + 48*dx, y + 48*dy))
        for deck in _lines(LineString(coords).intersection(banks)):
            if not _BOARD.covers(deck) or not deck.is_simple:
                continue
            if water.distance(deck.boundary) < 18:
                continue
            wet = deck.intersection(water)
            if wet.length < 9 or wet.length < 0.13 * deck.length:
                continue
            if wet.difference(line.buffer(3)).length > min(17, wet.length * .36):
                continue
            if hero is not None and hero.distance(deck) < 75:
                continue
            width = _DECK[kind] + 4
            score = width + min(8, wet.length / 28) + (10 if wet.intersects(_VIEW) else 0)
            options.append((score, width, deck))
    picked = []
    for _, width, deck in sorted(options, key=lambda item: -item[0]):
        if all(deck.distance(other) > 140 for _, other in picked):
            picked.append((width, deck))
    return picked


def _encode(items):
    # Tiny clipped edges can collapse into the same vertex after rounding.
    return [[width, [p for p, _ in groupby(sh.get_coordinates(line).round(1).tolist())]]
            for width, line in items]


def select(key, water, roads, spans, hero):
    """Return street and bridge polylines in board coordinates, with stroke widths."""
    decks = _decks(water, spans, hero)
    landings = [deck.boundary for _, deck in decks]
    if hero is not None:
        landings.append(hero.boundary)
    landings = sh.union_all(landings)
    dry = _BOARD.difference(water.buffer(17))
    candidates = []
    # Include dry parts of ramps and overpasses. No part of a normal street
    # may cross the water, even when the original map uses a different bank.
    for route, kind in _routes(chain(roads, spans), _WIDTH):
        if route.length < 67:
            continue
        for line in _lines(route.simplify(3.0).intersection(dry)):
            if line.length < 67 or not line.is_simple:
                continue
            width = _WIDTH[kind]
            approach = not landings.is_empty and line.distance(landings) < 15
            if approach or line.length > 100:
                candidates.append((width, line, approach))
    picked = _choose(candidates, dry) if candidates else []
    return _encode(picked), _encode(decks)


def _choose(candidates, dry):
    # Sample against already chosen streets to reject parallel carriageways
    # without deleting real intersections. Prefer coverage of empty districts
    # and cross streets over a run of main roads in exactly the same direction.
    widths, lines, approaches = map(np.asarray, zip(*candidates))
    lengths = sh.length(lines)
    visible = sh.length(sh.intersection(lines, _VIEW))
    counts = np.ceil(lengths / 24).astype(int)
    offsets = np.cumsum(counts) - counts
    t = (np.arange(counts.sum()) - np.repeat(offsets, counts) + .5) / np.repeat(counts, counts)
    samples = sh.line_interpolate_point(np.repeat(lines, counts), t, normalized=True)
    direction = sh.get_coordinates(sh.get_point(lines, -1)) - sh.get_coordinates(sh.get_point(lines, 0))
    # Double-angle representation makes opposite directions equivalent.
    angle = 2 * np.arctan2(direction[:, 1], direction[:, 0])
    axes = np.stack([np.cos(angle), np.sin(angle)], axis=1)
    density = np.zeros(2)
    used_length = 0
    priority = np.minimum(lengths, 900) ** .48 * widths * np.where(approaches, 2.55, 1)
    separation = np.full(len(samples), 160.)
    # Distinct budgets for the playable area and the camera overscan.
    view_budget = 12300 * dry.intersection(_VIEW).area / _VIEW.area
    outer_budget = 18000 * dry.difference(_VIEW).area / (_BOARD.area - _VIEW.area)
    picked = []
    def mean_by_road(values):
        return np.add.reduceat(values, offsets) / counts

    while view_budget > 0 or outer_budget > 0:
        priority[mean_by_road(separation < 28) > .36] = 0
        priority[mean_by_road(separation < 66) > np.where(approaches, .86, .72)] = 0
        if view_budget <= 0:
            priority[visible > 45] = 0
        if outer_budget <= 0:
            priority[visible < lengths * .5] = 0
        if not priority.any():
            break
        alignment = axes @ density / (1 + used_length)
        score = priority * (60 + mean_by_road(separation)) * (1 - .85 * alignment)
        i = score.argmax()
        picked.append((int(widths[i]), lines[i]))
        priority[i] = 0
        density += axes[i] * lengths[i]
        used_length += lengths[i]
        separation = np.minimum(separation, sh.distance(samples, lines[i]))
        view_budget -= visible[i]
        outer_budget -= lengths[i] - visible[i]
    return picked
