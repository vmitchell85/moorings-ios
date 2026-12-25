#!/usr/bin/env python3
"""Generates Tree Toppers levels that have exactly one solution.

Rules (the app's Puzzle.swift implements the same rules), from the GiiKER board:
- 6x6 board with fixed trees. The player places star pieces on empty cells.
- A single star covers one cell. A double star covers two orthogonally
  adjacent cells, horizontal or vertical.
- Pieces pair one-to-one with trees: each piece has at least one cell
  orthogonally adjacent to its own tree, so pieces placed == trees.
- No two pieces touch, diagonals included (a double's own cells are fine).
- The player's inventory is 7 singles and 2 doubles; each level says which
  pieces its solution uses.
- Optional row/column counts tally covered cells, so a double counts once per cell.

Uniqueness is checked with the row/column counts as clues, as on the physical
board: with 2-cell doubles, almost no board is unique without them. Prints Swift level strings to stdout. In a level string, "T" is a tree,
"1" a single star, and a pair of matching letters ("A", "B") a double star.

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


def counts(pieces):
    rows, cols = [0] * N, [0] * N
    for piece in pieces:
        for r, c in piece:
            rows[r] += 1
            cols[c] += 1
    return rows, cols


def solve(trees, singles, doubles, row_counts, col_counts, limit=2):
    """Returns (distinct piece sets found, up to limit; search nodes).

    Placements must match the row and column counts of covered cells."""
    trees = sorted(trees)
    tree_set = set(trees)
    found = set()
    nodes = 0
    pieces = []  # tuples of sorted cells
    covered = set()
    claimed = [False] * len(trees)
    rows, cols = [0] * N, [0] * N

    def free(cell):
        return cell not in tree_set and rows[cell[0]] < row_counts[cell[0]] and \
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
                found.add(frozenset(pieces))
            return
        claimed[i] = True
        options = set()
        for cell in neighbors4(trees[i]):
            if not free(cell):
                continue
            if s_left:
                options.add((cell,))
            if d_left:
                for other in neighbors4(cell):
                    if free(other):
                        options.add(tuple(sorted((cell, other))))
        for piece in sorted(options):
            for r, c in piece:
                rows[r] += 1
                cols[c] += 1
            if all(rows[r] <= row_counts[r] and cols[c] <= col_counts[c] for r, c in piece):
                pieces.append(piece)
                covered.update(piece)
                if len(piece) == 1:
                    rec(s_left - 1, d_left)
                else:
                    rec(s_left, d_left - 1)
                covered.difference_update(piece)
                pieces.pop()
            for r, c in piece:
                rows[r] -= 1
                cols[c] -= 1
        claimed[i] = False

    rec(singles, doubles)
    return found, nodes


def random_puzzle(singles, doubles, rng):
    """Places pieces that do not touch, then one tree beside each piece."""
    covered = set()
    pieces = []
    for size in [2] * doubles + [1] * singles:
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
        piece = rng.choice(options)
        pieces.append(piece)
        covered.update(piece)
    trees = set()
    for piece in pieces:
        spots = {n for cell in piece for n in neighbors4(cell)} - covered - trees
        if not spots:
            return None
        trees.add(rng.choice(sorted(spots)))
    return trees, pieces


def render(trees, pieces):
    grid = [["."] * N for _ in range(N)]
    for r, c in trees:
        grid[r][c] = "T"
    letters = iter("AB")
    for piece in pieces:
        mark = "1" if len(piece) == 1 else next(letters)
        for r, c in piece:
            grid[r][c] = mark
    return ["".join(row) for row in grid]


# (singles, doubles) per level: singles only first, then doubles. Trees = pieces <= 7.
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
            trees, pieces = p
            clues = counts(pieces)
            found, _ = solve(trees, *kit, *clues)
            if len(found) != 1:
                continue
            # Difficulty: how many placements the trees alone allow, which is how
            # much the player must narrow down with the counts.
            _, nodes = solve(trees, *kit, [2 * N] * N, [2 * N] * N, limit=10**9)
            pool.append((nodes, render(trees, pieces)))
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
