from typing import List, Tuple


def box_in_zone(
    box: Tuple[float, float, float, float],
    polygon: List[List[float]],
    threshold: float = 0.5,
) -> bool:
    """
    Check if a detection bounding box overlaps with a zone polygon.
    Uses normalized coordinates (0.0 to 1.0).

    Args:
        box: (x1, y1, x2, y2) normalized bounding box
        polygon: list of [x, y] points defining the zone
        threshold: overlap fraction required to count as "in zone"

    Returns:
        True if box center is inside the polygon
    """
    if not polygon or len(polygon) < 3:
        return False

    x1, y1, x2, y2 = box
    cx = (x1 + x2) / 2
    cy = (y1 + y2) / 2

    return _point_in_polygon(cx, cy, polygon)


def _point_in_polygon(x: float, y: float, polygon: List[List[float]]) -> bool:
    """Ray-casting algorithm for point-in-polygon test."""
    n = len(polygon)
    inside = False
    j = n - 1
    for i in range(n):
        xi, yi = polygon[i]
        xj, yj = polygon[j]
        if ((yi > y) != (yj > y)) and (x < (xj - xi) * (y - yi) / (yj - yi) + xi):
            inside = not inside
        j = i
    return inside
