/**
 * Pre-allocated 3D uniform spatial hash over an unbounded volume. Mirrors
 * `spatialHash.ts` but adds the y axis: cells are rebuilt every tick and the
 * grid follows a moving centre, so no entity ever falls off a fixed grid.
 *
 * Memory formula (fixed at construction, never grows):
 *   cols = ceil(2 * extent / cellSize) + 2   (at least 3)
 *   head = cols^3 Int32 entries, one linked-list head per bucket
 *   next = capacity Int32 entries, one successor slot per entity
 *   bytes = 4 * (cols^3 + capacity)
 * cols^3 grows cubically, so pick cellSize >= ~extent/32 for reasonable memory.
 * Zero allocation after construction: insert/query/clear only write into the
 * two preallocated typed arrays.
 */

export class SpatialHash3 {
  readonly cellSize: number;
  private readonly cols: number;
  private readonly extent: number;
  private originX: number;
  private originY: number;
  private originZ: number;
  private readonly head: Int32Array;
  private readonly next: Int32Array;
  /** Occupied bucket indices: clear() touches these, not all cols³ cells. */
  private readonly touched: Int32Array;
  private touchedCount = 0;

  constructor(capacity: number, extent: number, cellSize: number) {
    this.cellSize = cellSize > 0 ? cellSize : 1;
    this.extent = extent > 0 ? extent : 0;
    this.cols = Math.max(3, Math.ceil((this.extent * 2) / this.cellSize) + 2);
    this.originX = -this.extent - this.cellSize;
    this.originY = -this.extent - this.cellSize;
    this.originZ = -this.extent - this.cellSize;
    this.head = new Int32Array(this.cols * this.cols * this.cols).fill(-1);
    this.next = new Int32Array(Math.max(0, Math.floor(capacity))).fill(-1);
    this.touched = new Int32Array(this.head.length);
  }

  /** Empty the occupied buckets. Call `recenter` first when the area has moved. */
  clear(): void {
    for (let n = 0; n < this.touchedCount; n++) {
      const c = this.touched[n]!;
      this.head[c] = -1;
    }
    this.touchedCount = 0;
  }

  /**
   * The volume is unbounded, so the window covers
   * [c - extent, c + extent] on each axis. Non-finite centres leave the grid
   * unchanged rather than producing NaN indices.
   */
  recenter(cx: number, cy: number, cz: number): void {
    if (!Number.isFinite(cx) || !Number.isFinite(cy) || !Number.isFinite(cz)) return;
    const pad = this.extent + this.cellSize;
    this.originX = cx - pad;
    this.originY = cy - pad;
    this.originZ = cz - pad;
  }

  private cellCoord(v: number, origin: number): number {
    const c = Math.floor((v - origin) / this.cellSize);
    return Number.isFinite(c) ? c : -1;
  }

  private inside(x: number, y: number, z: number): boolean {
    const cx = this.cellCoord(x, this.originX);
    const cy = this.cellCoord(y, this.originY);
    const cz = this.cellCoord(z, this.originZ);
    const limit = this.cols - 1;
    return cx >= 1 && cy >= 1 && cz >= 1 && cx < limit && cy < limit && cz < limit;
  }

  /** Insert entity `i` at (x, y, z). Entities outside the window are dropped. */
  insert(i: number, x: number, y: number, z: number): void {
    if (i < 0 || i >= this.next.length || !this.inside(x, y, z)) return;
    const cx = this.cellCoord(x, this.originX);
    const cy = this.cellCoord(y, this.originY);
    const cz = this.cellCoord(z, this.originZ);
    const c = (cz * this.cols + cy) * this.cols + cx;
    const head = this.head[c] ?? -1;
    if (head === -1) this.touched[this.touchedCount++] = c;
    this.next[i] = head;
    this.head[c] = i;
  }

  /**
   * Visit every entity in the cell containing (x, y, z) or one of its 26
   * neighbours (27 cells total). Calls `visit(entityIndex)` for each; stops
   * early when it returns false. Returns the number of entities visited.
   */
  query(x: number, y: number, z: number, visit: (i: number) => boolean): number {
    return this.queryRadius(x, y, z, this.cellSize, visit);
  }

  /**
   * Narrower form of `query`: visit only cells that can hold an entity within
   * `radius`, clamped to the same 27-cell window. Cell order and linked-list
   * order are unchanged, so a first-hit search still resolves the same entity.
   */
  queryRadius(x: number, y: number, z: number, radius: number, visit: (i: number) => boolean): number {
    let seen = 0;
    if (!this.inside(x, y, z)) return 0;
    const cx = this.cellCoord(x, this.originX);
    const cy = this.cellCoord(y, this.originY);
    const cz = this.cellCoord(z, this.originZ);
    const cols = this.cols;
    const r = Math.max(0, radius);
    const loX = Math.max(cx - 1, this.cellCoord(x - r, this.originX));
    const hiX = Math.min(cx + 1, this.cellCoord(x + r, this.originX));
    const loY = Math.max(cy - 1, this.cellCoord(y - r, this.originY));
    const hiY = Math.min(cy + 1, this.cellCoord(y + r, this.originY));
    const loZ = Math.max(cz - 1, this.cellCoord(z - r, this.originZ));
    const hiZ = Math.min(cz + 1, this.cellCoord(z + r, this.originZ));
    for (let rz = loZ; rz <= hiZ; rz++) {
      if (rz < 0 || rz >= cols) continue;
      for (let ry = loY; ry <= hiY; ry++) {
        if (ry < 0 || ry >= cols) continue;
        for (let rx = loX; rx <= hiX; rx++) {
          if (rx < 0 || rx >= cols) continue;
          let i = this.head[(rz * cols + ry) * cols + rx] ?? -1;
          while (i !== -1) {
            seen++;
            if (!visit(i)) return seen;
            i = this.next[i] ?? -1;
          }
        }
      }
    }
    return seen;
  }
}
