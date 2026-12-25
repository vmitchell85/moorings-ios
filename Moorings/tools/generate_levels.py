#!/usr/bin/env python3
"""Generates Moorings levels that have exactly one solution.

Rules (the app's Puzzle.swift implements the same rules), from the GiiKER board:
- 6x6 board with fixed buoys. The player places boats on empty cells.
- A dinghy covers one cell. A longboat covers two orthogonally adjacent
  cells, horizontal or vertical.
- Boats pair one-to-one with buoys: each boat has at least one cell
  orthogonally adjacent to its own buoy, so boats placed == buoys.
- No two boats touch, diagonals included (a longboat's own cells are fine).
- The player's inventory is 7 dinghies and 2 longboats; each level says which
  boats its solution uses.
- Row/column counts tally covered cells, so a longboat counts once per cell.

Uniqueness is checked with the row/column counts as clues, as on the physical
board: with 2-cell longboats, almost no board is unique without them. Prints Swift level strings to stdout. In a level string, "O" is a buoy,
"1" a dinghy, and a pair of matching letters ("A", "B") a longboat.

Usage: generate_levels.py [seed]
"""
import random
import sys

N = 6
ORTHO = [(-1, 0), (1, 0), (0, -1), (0, 1)]


def neighbors4(cell):
    r, c = cell
    for dr, dc in ORTHO:
        rr, cc = r + dr, c + dc
        if 0 <= rr < N and 0 <= cc < N:
            yield rr, cc


def touches(a, b):
    return max(abs(a[0] - b[0]), abs(a[1] - b[1])) <= 1


def counts(boats):
    rows, cols = [0] * N, [0] * N
    for boat in boats:
        for r, c in boat:
            rows[r] += 1
            cols[c] += 1
    return rows, cols


def solve(buoys, dinghies, longboats, row_counts, col_counts, limit=2):
    """Returns (distinct boat sets found, up to limit; search nodes).

    Placements must match the row and column counts of covered cells."""
    buoys = sorted(buoys)
    buoy_set = set(buoys)
    found = set()
    nodes = 0
    boats = []  # tuples of sorted cells
    covered = set()
    claimed = [False] * len(buoys)
    rows, cols = [0] * N, [0] * N

    def free(cell):
        return cell not in buoy_set and rows[cell[0]] < row_counts[cell[0]] and \
            cols[cell[1]] < col_counts[cell[1]] and all(not touches(cell, s) for s in covered)

    def rec(s_left, d_left):
        nonlocal nodes
        nodes += 1
        if len(found) >= limit:
            return
        try:
            i = claimed.index(False)
        except ValueError:
            if rows == row_counts and cols == col_counts:
                found.add(frozenset(boats))
            return
        claimed[i] = True
        options = set()
        for cell in neighbors4(buoys[i]):
            if not free(cell):
                continue
            if s_left:
                options.add((cell,))
            if d_left:
                for other in neighbors4(cell):
                    if free(other):
                        options.add(tuple(sorted((cell, other))))
        for boat in sorted(options):
            for r, c in boat:
                rows[r] += 1
                cols[c] += 1
            if all(rows[r] <= row_counts[r] and cols[c] <= col_counts[c] for r, c in boat):
                boats.append(boat)
                covered.update(boat)
                if len(boat) == 1:
                    rec(s_left - 1, d_left)
                else:
                    rec(s_left, d_left - 1)
                covered.difference_update(boat)
                boats.pop()
            for r, c in boat:
                rows[r] -= 1
                cols[c] -= 1
        claimed[i] = False

    rec(dinghies, longboats)
    return found, nodes


def random_puzzle(dinghies, longboats, rng):
    """Places boats that do not touch, then one buoy beside each boat."""
    covered = set()
    boats = []
    for size in [2] * longboats + [1] * dinghies:
        options = []
        for r in range(N):
            for c in range(N):
                shapes = [((r, c),)] if size == 1 else [((r, c), (r, c + 1)), ((r, c), (r + 1, c))]
                for shape in shapes:
                    if all(0 <= x < N and 0 <= y < N for x, y in shape) and \
                            all(not touches(a, b) for a in shape for b in covered):
                        options.append(shape)
        if not options:
            return None
        boat = rng.choice(options)
        boats.append(boat)
        covered.update(boat)
    buoys = set()
    for boat in boats:
        spots = {n for cell in boat for n in neighbors4(cell)} - covered - buoys
        if not spots:
            return None
        buoys.add(rng.choice(sorted(spots)))
    return buoys, boats


def render(buoys, boats):
    grid = [["."] * N for _ in range(N)]
    for r, c in buoys:
        grid[r][c] = "O"
    letters = iter("AB")
    for boat in boats:
        mark = "1" if len(boat) == 1 else next(letters)
        for r, c in boat:
            grid[r][c] = mark
    return ["".join(row) for row in grid]


# (dinghies, longboats) per level: dinghies only first, then longboats. Buoys = boats <= 7.
PLAN = [(3, 0), (4, 0), (5, 0), (6, 0), (3, 1), (4, 1), (5, 1), (6, 1), (4, 2), (5, 2)]


def main():
    rng = random.Random(int(sys.argv[1]) if len(sys.argv) > 1 else 2026)
    candidates = {}
    for kit in sorted(set(PLAN)):
        pool = []
        tries = 0
        while len(pool) < 80 and tries < 300000:
            tries += 1
            p = random_puzzle(*kit, rng)
            if not p:
                continue
            buoys, boats = p
            clues = counts(boats)
            found, _ = solve(buoys, *kit, *clues)
            if len(found) != 1:
                continue
            # Difficulty: how many placements the buoys alone allow, which is how
            # much the player must narrow down with the counts.
            _, nodes = solve(buoys, *kit, [2 * N] * N, [2 * N] * N, limit=10**9)
            pool.append((nodes, render(buoys, boats)))
        pool.sort()
        candidates[kit] = pool
        print(f"// kit {kit}: {len(pool)} unique puzzles in {tries} tries", file=sys.stderr)

    # Rising difficulty: early levels take easy picks, later ones hard picks.
    for n, kit in enumerate(PLAN):
        pool = candidates[kit]
        frac = 0.2 + 0.75 * n / (len(PLAN) - 1)
        nodes, rows = pool[min(len(pool) - 1, int(frac * len(pool)))]
        joined = ", ".join(f'"{r}"' for r in rows)
        print(f"        Level(number: {n + 1}, solution: [{joined}]),  // search nodes {nodes}")


if __name__ == "__main__":
    main()
