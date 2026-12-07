import { type Archetype, type ArchetypeStorage, ComponentMask } from "./archetype.js";
import type { ComponentDef } from "./component.js";
import type { Entity } from "./entity.js";

export interface QueryResult {
  readonly archetypes: readonly Archetype[];
  readonly componentIds: readonly number[];
}

export class QueryCache {
  private cache: Map<string, Archetype[]> = new Map();
  private storageVersion = -1;

  query(storage: ArchetypeStorage, components: readonly ComponentDef[]): QueryResult {
    const componentIds = components.map((component) => component.id);
    const mask = ComponentMask.from(componentIds);
    const key = mask.hash();

    if (storage.version !== this.storageVersion) {
      this.cache.clear();
      this.storageVersion = storage.version;
    }

    let archetypes = this.cache.get(key);
    if (!archetypes) {
      archetypes = storage.findMatching(mask);
      this.cache.set(key, archetypes);
    }

    return { archetypes, componentIds };
  }
}

export function* queryIter(
  result: QueryResult,
  componentIds = result.componentIds,
): Generator<[Entity, ...unknown[]]> {
  for (const archetype of result.archetypes) {
    const entities = archetype.getEntities();
    for (let row = 0; row < archetype.length; row++) {
      const entry: [Entity, ...unknown[]] = [entities[row]!];
      for (const componentId of componentIds) {
        entry.push(archetype.getValue(componentId, row));
      }
      yield entry;
    }
  }
}
