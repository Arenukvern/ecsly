/**
 * Slice revision counter for flush-boundary publication (mechanism only).
 * Slice names are game-owned.
 */
export class PublicationHost {
  readonly sliceRevision: Record<string, number> = {};

  bump(slice: string): void {
    this.sliceRevision[slice] = (this.sliceRevision[slice] ?? 0) + 1;
  }
}