export type Entity = number;

const INDEX_MASK = 0xfffff;
const GENERATION_SHIFT = 20;
const GENERATION_MASK = 0xfff;

export interface EntityLocation {
  archetypeId: number;
  row: number;
}

export function entityIndex(entity: Entity): number {
  return entity & INDEX_MASK;
}

export function entityGeneration(entity: Entity): number {
  return (entity >>> GENERATION_SHIFT) & GENERATION_MASK;
}

export function makeEntity(index: number, generation: number): Entity {
  return (generation << GENERATION_SHIFT) | (index & INDEX_MASK);
}

export class EntityManager {
  private generations: Uint16Array;
  private alive: Uint8Array;
  private locations: Map<number, EntityLocation> = new Map();
  private freeList: number[] = [];
  private nextIndex = 0;
  private count = 0;

  constructor(capacity = 4096) {
    this.generations = new Uint16Array(capacity);
    this.alive = new Uint8Array(capacity);
  }

  create(): Entity {
    let index: number;
    if (this.freeList.length > 0) {
      index = this.freeList.pop()!;
    } else {
      index = this.nextIndex++;
      if (index >= this.generations.length) {
        this.grow();
      }
    }

    this.alive[index] = 1;
    this.count++;
    return makeEntity(index, this.generations[index]!);
  }

  destroy(entity: Entity): void {
    const index = entityIndex(entity);
    if (!this.isAlive(entity)) return;
    this.alive[index] = 0;
    this.generations[index] = (this.generations[index]! + 1) & GENERATION_MASK;
    this.locations.delete(index);
    this.freeList.push(index);
    this.count--;
  }

  isAlive(entity: Entity): boolean {
    const index = entityIndex(entity);
    return (
      index < this.nextIndex &&
      this.alive[index] === 1 &&
      entityGeneration(entity) === this.generations[index]
    );
  }

  getLocation(entity: Entity): EntityLocation | undefined {
    return this.locations.get(entityIndex(entity));
  }

  setLocation(entity: Entity, location: EntityLocation): void {
    this.locations.set(entityIndex(entity), location);
  }

  clearLocation(entity: Entity): void {
    this.locations.delete(entityIndex(entity));
  }

  get size(): number {
    return this.count;
  }

  private grow(): void {
    const nextCapacity = this.generations.length * 2;
    const generations = new Uint16Array(nextCapacity);
    generations.set(this.generations);
    this.generations = generations;

    const alive = new Uint8Array(nextCapacity);
    alive.set(this.alive);
    this.alive = alive;
  }
}
