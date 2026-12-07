import type { ComponentDef } from "./component.js";
import { createColumn, type DataColumn } from "./columns.js";
import type { Entity } from "./entity.js";

export class ComponentMask {
  private readonly bits: Uint32Array;

  constructor(maxComponents = 256) {
    this.bits = new Uint32Array(Math.ceil(maxComponents / 32));
  }

  set(id: number): void {
    const word = id >>> 5;
    const bit = id & 31;
    this.bits[word]! |= 1 << bit;
  }

  clear(id: number): void {
    const word = id >>> 5;
    const bit = id & 31;
    this.bits[word]! &= ~(1 << bit);
  }

  has(id: number): boolean {
    const word = id >>> 5;
    const bit = id & 31;
    return (this.bits[word]! & (1 << bit)) !== 0;
  }

  containsAll(other: ComponentMask): boolean {
    for (let i = 0; i < this.bits.length; i++) {
      if ((this.bits[i]! & other.bits[i]!) !== other.bits[i]!) return false;
    }
    return true;
  }

  equals(other: ComponentMask): boolean {
    for (let i = 0; i < this.bits.length; i++) {
      if (this.bits[i] !== other.bits[i]) return false;
    }
    return true;
  }

  hash(): string {
    return Array.from(this.bits).join(":");
  }

  ids(): number[] {
    const result: number[] = [];
    for (let id = 0; id < this.bits.length * 32; id++) {
      if (this.has(id)) {
        result.push(id);
      }
    }
    return result;
  }

  clone(): ComponentMask {
    const mask = new ComponentMask(this.bits.length * 32);
    mask.bits.set(this.bits);
    return mask;
  }

  static from(ids: Iterable<number>): ComponentMask {
    const mask = new ComponentMask();
    for (const id of ids) mask.set(id);
    return mask;
  }
}

export class Archetype {
  readonly id: number;
  readonly mask: ComponentMask;
  readonly componentDefs: readonly ComponentDef[];
  private readonly columns: Map<number, DataColumn> = new Map();
  private readonly entities: Entity[] = [];

  constructor(id: number, mask: ComponentMask, defs: readonly ComponentDef[]) {
    this.id = id;
    this.mask = mask.clone();
    this.componentDefs = [...defs].sort((a, b) => a.id - b.id);
    for (const def of this.componentDefs) {
      const column = createColumn(def);
      if (column) {
        this.columns.set(def.id, column);
      }
    }
  }

  get length(): number {
    return this.entities.length;
  }

  addEntity(entity: Entity, components: Map<number, unknown>): number {
    const row = this.entities.length;
    this.entities.push(entity);
    for (const def of this.componentDefs) {
      if (def.kind === "tag") continue;
      this.columns.get(def.id)!.push(components.get(def.id));
    }
    return row;
  }

  removeEntity(row: number): Entity | undefined {
    const last = this.entities.length - 1;
    if (row < 0 || row > last) return undefined;

    if (row !== last) {
      this.entities[row] = this.entities[last]!;
    }

    this.entities.pop();
    for (const column of this.columns.values()) {
      column.swapRemove(row);
    }

    return row !== last ? this.entities[row] : undefined;
  }

  getEntity(row: number): Entity {
    return this.entities[row]!;
  }

  getEntities(): readonly Entity[] {
    return this.entities;
  }

  hasColumn(componentId: number): boolean {
    return this.columns.has(componentId);
  }

  getColumn<T = unknown>(componentId: number): DataColumn<T> | undefined {
    return this.columns.get(componentId) as DataColumn<T> | undefined;
  }

  getValue<T = unknown>(componentId: number, row: number): T {
    const column = this.columns.get(componentId);
    if (!column) {
      return true as T;
    }
    return column.get(row) as T;
  }

  getSnapshot(componentId: number, row: number): unknown {
    const column = this.columns.get(componentId);
    if (!column) return true;
    return column.getSnapshot(row);
  }

  readComponents(row: number): Map<number, unknown> {
    const values = new Map<number, unknown>();
    for (const def of this.componentDefs) {
      values.set(def.id, this.getSnapshot(def.id, row));
    }
    return values;
  }
}

export class ArchetypeStorage {
  private archetypes: Archetype[] = [];
  private byMaskHash: Map<string, Archetype[]> = new Map();
  private componentDefs: Map<number, ComponentDef> = new Map();
  private storageVersion = 0;

  get version(): number {
    return this.storageVersion;
  }

  registerDefs(defs: readonly ComponentDef[]): void {
    for (const def of defs) {
      this.componentDefs.set(def.id, def);
    }
  }

  getDef(componentId: number): ComponentDef | undefined {
    return this.componentDefs.get(componentId);
  }

  getOrCreate(mask: ComponentMask, defs: readonly ComponentDef[]): Archetype {
    this.registerDefs(defs);
    const hash = mask.hash();
    const candidates = this.byMaskHash.get(hash);
    if (candidates) {
      for (const archetype of candidates) {
        if (archetype.mask.equals(mask)) return archetype;
      }
    }

    const archetype = new Archetype(this.archetypes.length, mask, defs);
    this.archetypes.push(archetype);
    if (!this.byMaskHash.has(hash)) {
      this.byMaskHash.set(hash, []);
    }
    this.byMaskHash.get(hash)!.push(archetype);
    this.storageVersion++;
    return archetype;
  }

  findMatching(queryMask: ComponentMask): Archetype[] {
    const result: Archetype[] = [];
    for (const archetype of this.archetypes) {
      if (archetype.mask.containsAll(queryMask)) {
        result.push(archetype);
      }
    }
    return result;
  }

  getById(id: number): Archetype | undefined {
    return this.archetypes[id];
  }

  getAll(): readonly Archetype[] {
    return this.archetypes;
  }
}
