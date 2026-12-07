import { ArchetypeStorage, ComponentMask } from "./archetype.js";
import { CommandQueue } from "./command.js";
import type { ComponentDef } from "./component.js";
import { EntityManager, type Entity } from "./entity.js";
import { EventBus } from "./event.js";
import { QueryCache, type QueryResult } from "./query.js";
import { ResourceMap } from "./resource.js";
import { Schedule } from "./system.js";

export type ComponentInput = readonly [ComponentDef, unknown?];

export interface Plugin {
  readonly name: string;
  build(world: World): void;
}

export class WorldCommands {
  constructor(private readonly world: World) {}

  spawn(...pairs: ComponentInput[]): Entity {
    return this.world.spawnWith(...pairs);
  }

  despawn(entity: Entity): void {
    this.world.despawn(entity);
  }

  insert(entity: Entity, ...pairs: ComponentInput[]): void {
    this.world.insert(entity, ...pairs);
  }

  remove(entity: Entity, ...components: ComponentDef[]): void {
    this.world.remove(entity, ...components);
  }
}

export class World {
  readonly entities: EntityManager;
  readonly archetypes: ArchetypeStorage;
  readonly resources: ResourceMap;
  readonly events: EventBus;
  readonly commandQueue: CommandQueue;
  readonly commands: WorldCommands;

  private readonly schedules: Map<string, Schedule> = new Map();
  private readonly plugins: Set<string> = new Set();
  private readonly queryCache = new QueryCache();
  private readonly invalidatedSystems: Set<string> = new Set();

  constructor() {
    this.entities = new EntityManager();
    this.archetypes = new ArchetypeStorage();
    this.resources = new ResourceMap();
    this.events = new EventBus();
    this.commandQueue = new CommandQueue();
    this.commands = new WorldCommands(this);
  }

  addPlugin(plugin: Plugin): void {
    if (this.plugins.has(plugin.name)) return;
    this.plugins.add(plugin.name);
    plugin.build(this);
  }

  createSchedule(name: string): Schedule {
    const schedule = new Schedule(name, this);
    this.schedules.set(name, schedule);
    return schedule;
  }

  getSchedule(name: string): Schedule {
    const schedule = this.schedules.get(name);
    if (!schedule) {
      throw new Error(`Schedule "${name}" not found`);
    }
    return schedule;
  }

  runSchedule(name: string): void {
    this.getSchedule(name).run();
  }

  invalidate(name: string): void {
    this.invalidatedSystems.add(name);
  }

  consumeInvalidation(name: string): boolean {
    return this.invalidatedSystems.delete(name);
  }

  spawn(components: Map<ComponentDef, unknown>): Entity {
    return this.spawnWith(...Array.from(components.entries()));
  }

  spawnWith(...pairs: ComponentInput[]): Entity {
    const entity = this.entities.create();
    this.commandQueue.enqueue((world) => world.materializeSpawn(entity, pairs));
    return entity;
  }

  despawn(entity: Entity): void {
    this.commandQueue.enqueue((world) => world.materializeDespawn(entity));
  }

  insert(entity: Entity, ...pairs: ComponentInput[]): void {
    this.commandQueue.enqueue((world) => world.materializeMigration(entity, pairs, []));
  }

  remove(entity: Entity, ...components: ComponentDef[]): void {
    this.commandQueue.enqueue((world) => world.materializeMigration(entity, [], components));
  }

  flush(): void {
    this.commandQueue.flush(this);
  }

  query(...components: ComponentDef[]): QueryResult {
    this.archetypes.registerDefs(components);
    return this.queryCache.query(this.archetypes, components);
  }

  private materializeSpawn(entity: Entity, pairs: readonly ComponentInput[]): void {
    if (!this.entities.isAlive(entity) || this.entities.getLocation(entity)) return;
    const { defs, values } = normalizePairs(pairs);
    const mask = ComponentMask.from(defs.map((def) => def.id));
    const archetype = this.archetypes.getOrCreate(mask, defs);
    const row = archetype.addEntity(entity, values);
    this.entities.setLocation(entity, { archetypeId: archetype.id, row });
  }

  private materializeDespawn(entity: Entity): void {
    if (!this.entities.isAlive(entity)) return;
    const location = this.entities.getLocation(entity);
    if (!location) {
      this.entities.destroy(entity);
      return;
    }

    const archetype = this.archetypes.getById(location.archetypeId);
    if (!archetype) return;
    const swapped = archetype.removeEntity(location.row);
    if (swapped !== undefined) {
      this.entities.setLocation(swapped, {
        archetypeId: location.archetypeId,
        row: location.row,
      });
    }
    this.entities.destroy(entity);
  }

  private materializeMigration(
    entity: Entity,
    inserts: readonly ComponentInput[],
    removals: readonly ComponentDef[],
  ): void {
    if (!this.entities.isAlive(entity)) return;
    const location = this.entities.getLocation(entity);
    if (!location) return;

    const oldArchetype = this.archetypes.getById(location.archetypeId);
    if (!oldArchetype) return;

    const values = oldArchetype.readComponents(location.row);
    const defs = new Map<number, ComponentDef>();
    for (const def of oldArchetype.componentDefs) {
      defs.set(def.id, def);
    }
    for (const def of removals) {
      values.delete(def.id);
      defs.delete(def.id);
    }
    for (const [def, value] of inserts) {
      defs.set(def.id, def);
      values.set(def.id, def.kind === "tag" ? true : value);
    }

    const swapped = oldArchetype.removeEntity(location.row);
    if (swapped !== undefined) {
      this.entities.setLocation(swapped, {
        archetypeId: location.archetypeId,
        row: location.row,
      });
    }

    const nextDefs = [...defs.values()].sort((a, b) => a.id - b.id);
    const mask = ComponentMask.from(nextDefs.map((def) => def.id));
    const nextArchetype = this.archetypes.getOrCreate(mask, nextDefs);
    const nextRow = nextArchetype.addEntity(entity, values);
    this.entities.setLocation(entity, {
      archetypeId: nextArchetype.id,
      row: nextRow,
    });
  }
}

function normalizePairs(pairs: readonly ComponentInput[]): {
  defs: ComponentDef[];
  values: Map<number, unknown>;
} {
  const defs = new Map<number, ComponentDef>();
  const values = new Map<number, unknown>();
  for (const [def, value] of pairs) {
    defs.set(def.id, def);
    values.set(def.id, def.kind === "tag" ? true : value);
  }
  return {
    defs: [...defs.values()].sort((a, b) => a.id - b.id),
    values,
  };
}
