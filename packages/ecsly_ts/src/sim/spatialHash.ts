/**
 * Fixed-cell spatial hash grid over the orbital plane. Pre-allocated buckets,
 * zero heap allocation after construction. Cells are rebuilt every tick.
 */
export class SpatialHash {
  readonly cellSize: number;
  private readonly cols: number;
  private readonly extent: number;
  private originX: number;
  private originZ: number;
  private readonly head: Int32Array;
  private readonly next: Int32Array;
  /** Occupied bucket indices, so a clear costs the number of used cells, not cols². */
  private readonly touched: Int32Array;
  private touchedCount = 0;

  constructor(capacity: number, extent: number, cellSize: number) {
    this.cellSize = cellSize;
    this.extent = extent;
    this.cols = Math.ceil((extent * 2) / cellSize) + 2;
    this.originX = -extent - cellSize;
    this.originZ = -extent - cellSize;
    this.head = new Int32Array(this.cols * this.cols).fill(-1);
    this.next = new Int32Array(capacity).fill(-1);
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
   * The orbital plane is unbounded, so the grid follows the Ark: the window
   * covers [cx - extent, cx + extent] on both axes.
   */
  recenter(cx: number, cz: number): void {
    this.originX = cx - this.extent - this.cellSize;
    this.originZ = cz - this.extent - this.cellSize;
  }

  private cellIndex(x: number, z: number): number {
    const cx = Math.floor((x - this.originX) / this.cellSize);
    const cz = Math.floor((z - this.originZ) / this.cellSize);
    return cz * this.cols + cx;
  }

  private inside(x: number, z: number): boolean {
    const cx = Math.floor((x - this.originX) / this.cellSize);
    const cz = Math.floor((z - this.originZ) / this.cellSize);
    return cx >= 1 && cz >= 1 && cx < this.cols - 1 && cz < this.cols - 1;
  }

  /** Insert entity `i` at (x, z). Entities outside the window are dropped. */
  insert(i: number, x: number, z: number): void {
    if (!this.inside(x, z)) return;
    const c = this.cellIndex(x, z);
    const head = this.head[c] ?? -1;
    if (head === -1) this.touched[this.touchedCount++] = c;
    this.next[i] = head;
    this.head[c] = i;
  }

  /**
   * Visit every entity whose cell matches the cell containing (x, z) or one of
   * its 8 neighbours. Calls `visit(entityIndex)` for each; stop early when it
   * returns false. Returns the number of entities visited.
   */
  query(x: number, z: number, visit: (i: number) => boolean): number {
    return this.queryRadius(x, z, this.cellSize, visit);
  }

  /**
   * Narrower form of `query`: only visit cells that can hold an entity within
   * `radius` of the point, clamped to the same 9-cell window as `query`. Cell
   * iteration order and linked-list order are unchanged, so dropping cells
   * cannot change which candidate wins a first-hit search.
   */
  queryRadius(x: number, z: number, radius: number, visit: (i: number) => boolean): number {
    const cs = this.cellSize;
    let seen = 0;
    if (!this.inside(x, z)) return 0;
    const cx = Math.floor((x - this.originX) / cs);
    const cz = Math.floor((z - this.originZ) / cs);
    const r = Math.max(0, radius);
    const loX = Math.max(cx - 1, Math.floor((x - r - this.originX) / cs));
    const hiX = Math.min(cx + 1, Math.floor((x + r - this.originX) / cs));
    const loZ = Math.max(cz - 1, Math.floor((z - r - this.originZ) / cs));
    const hiZ = Math.min(cz + 1, Math.floor((z + r - this.originZ) / cs));
    for (let rz = loZ; rz <= hiZ; rz++) {
      if (rz < 0 || rz >= this.cols) continue;
      for (let rx = loX; rx <= hiX; rx++) {
        if (rx < 0 || rx >= this.cols) continue;
        let i = this.head[rz * this.cols + rx] ?? -1;
        while (i !== -1) {
          seen++;
          if (!visit(i)) return seen;
          i = this.next[i] ?? -1;
        }
      }
    }
    return seen;
  }
}
