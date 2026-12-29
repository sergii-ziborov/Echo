"""Choose small-craft tracks inside the final (simplified) game shorelines."""
from collections import defaultdict

import numpy as np
from scipy.ndimage import distance_transform_edt
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import connected_components, dijkstra
from scipy.spatial import cKDTree
import shapely as sh
from shapely.geometry import LineString, box


def _mapped(courses, channel):
    # Rejoin waterway pieces split across adjacent vector tiles.
    rivers = defaultdict(list)
    for line, name, kind in courses:
        if kind in ("river", "canal") and channel.intersects(line):
            rivers[kind, name].append(line.intersection(channel))
    for pieces in rivers.values():
        yield from sh.get_parts(sh.line_merge(sh.union_all(pieces)))


def _open_water(channel):
    """Find long passages in bays and waterways without a mapped centreline."""
    # The coarse grid only proposes routes. Audit the final segments against
    # the vector shoreline, including islands and narrow bends, in select().
    grid = 8
    x, y = np.arange(0, 1000, grid), np.arange(0, 1500, grid)
    inside = sh.contains_xy(channel, x[None, :], y[:, None])
    points = np.argwhere(inside)[:, ::-1] * grid
    if len(points) < 2:
        return
    depth = distance_transform_edt(inside)[inside] * grid
    a, b = cKDTree(points).query_pairs(grid * 1.42, output_type="ndarray").T
    lengths = np.linalg.norm(points[a] - points[b], axis=1)
    size = len(points)
    graph = csr_matrix((lengths, (a, b)), shape=(size, size))
    count, labels = connected_components(graph, directed=False)
    # Pick far-apart endpoints by distance along the water, then sail between
    # them with a preference for open water over hugging either bank.
    penalty = 1 + 36 / (depth[a] + depth[b])
    navigation = csr_matrix((lengths * penalty, (a, b)), shape=graph.shape)
    for component in range(count):
        nodes = np.flatnonzero(labels == component)
        if len(nodes) < 22:
            continue
        end = nodes[depth[nodes].argmax()]
        for _ in range(2):
            start = end
            distance = dijkstra(graph, directed=False, indices=start)
            end = nodes[distance[nodes].argmax()]
        if distance[end] < 260:
            continue
        _, previous = dijkstra(navigation, directed=False, indices=start, return_predecessors=True)
        path = [end]
        while path[-1] != start:
            path.append(previous[path[-1]])
        yield LineString(points[path])


def _sample(line):
    intervals = round(line.length / 18)
    samples = sh.line_interpolate_point(line, np.linspace(0, line.length, intervals + 1))
    return sh.get_coordinates(samples)


def select(key, water, courses):
    """Return up to three independent, evenly sampled tracks in world units."""
    if water.is_empty:
        return []
    channel = water.buffer(-26).intersection(box(26, 26, 974, 1474))
    if channel.is_empty:
        return []
    shore = water.boundary
    candidates = []
    for source, preference in ((_mapped(courses, channel), 1.15), (_open_water(channel), 1)):
        for line in source:
            if line.length < 260:
                continue
            points = _sample(line)
            # Ease tile seams and grid steps so the bow doesn't snap sideways.
            for _ in range(3):
                points[1:-1] = (points[:-2] + 2 * points[1:-1] + points[2:]) / 4
            smooth = LineString(points)
            if smooth.length < 250:
                continue
            track = LineString(_sample(smooth).round(1))
            if not track.is_simple or sh.minimum_clearance(track) < 16:
                continue
            if water.covers(track) and shore.distance(track) >= 23:
                candidates.append((track.length * preference, track))
    chosen = []
    for _, track in sorted(candidates, key=lambda item: item[0], reverse=True):
        if all(track.distance(other) > 60 for other in chosen):
            chosen.append(track)
            if len(chosen) == 3:
                break
    return [sh.get_coordinates(line).tolist() for line in chosen]
