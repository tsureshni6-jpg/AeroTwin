import numpy as np


def grid_to_vertices(points, grid, row_coords, col_coords,
                     row_axis=2, col_axis=0):

    points = np.asarray(points, dtype=float)
    grid = np.asarray(grid, dtype=float)
    rows = np.asarray(row_coords, dtype=float)
    cols = np.asarray(col_coords, dtype=float)

    if points.ndim != 2 or points.shape[1] != 3:
        raise ValueError("Expected N x 3 coordinates")

    if rows.ndim != 1 or cols.ndim != 1:
        raise ValueError("Expected one-dimensional grid axes")

    if grid.shape != (len(rows), len(cols)):
        raise ValueError("Grid dimensions do not match axes")

    if row_axis not in (0, 1, 2) or col_axis not in (0, 1, 2):
        raise ValueError("Invalid coordinate axis")

    if row_axis == col_axis:
        raise ValueError("Grid axes must be different")

    if not all(np.isfinite(a).all()
               for a in (points, grid, rows, cols)):
        raise ValueError("Invalid numeric values")

    if len(rows) < 2 or len(cols) < 2:
        raise ValueError("Grid requires at least two points per axis")

    if np.any(np.diff(rows) <= 0) or np.any(np.diff(cols) <= 0):
        raise ValueError("Grid axes must be strictly increasing")

    r = points[:, row_axis]
    c = points[:, col_axis]

    if (np.any(r < rows[0]) or np.any(r > rows[-1])
            or np.any(c < cols[0]) or np.any(c > cols[-1])):
        raise ValueError("Blade coordinates outside grid bounds")

    i = np.clip(np.searchsorted(rows, r) - 1, 0, len(rows)-2)
    j = np.clip(np.searchsorted(cols, c) - 1, 0, len(cols)-2)

    a = (r - rows[i]) / (rows[i+1] - rows[i])
    b = (c - cols[j]) / (cols[j+1] - cols[j])

    values = (
        (1-a)*(1-b)*grid[i, j]
        + a*(1-b)*grid[i+1, j]
        + (1-a)*b*grid[i, j+1]
        + a*b*grid[i+1, j+1]
    )

    return values


if __name__ == "__main__":
    grid = np.array([[300, 400], [700, 800]])

    points = np.array([
        [0, 0, 0],
        [0.5, 0, 0.5],
        [1, 0, 1]
    ])

    values = grid_to_vertices(points, grid, [0, 1], [0, 1])

    np.testing.assert_allclose(values, [300, 550, 800])

    print("2D to 3D grid mapping test passed")
    print("Mapped temperatures:", values)
