export {
  _resetComponentIds,
  defineComponent,
  defineObjectComponent,
  defineTagComponent,
  type BaseComponentDef,
  type ComponentDef,
  type ComponentFields,
  type ComponentKind,
  type FieldKind,
  type ObjectComponentDef,
  type TagComponentDef,
  type TypedComponentDef,
  type TypedComponentValue,
} from "./component.js";
export {
  ObjectComponentColumn,
  TypedComponentColumn,
  type DataColumn,
  type NumericArray,
} from "./columns.js";
export { Archetype, ArchetypeStorage, ComponentMask } from "./archetype.js";
export {
  EntityManager,
  entityGeneration,
  entityIndex,
  makeEntity,
  type Entity,
  type EntityLocation,
} from "./entity.js";
export {
  QueryCache,
  queryForEach,
  queryIter,
  typedColumn,
  type QueryResult,
} from "./query.js";
export {
  defineResource,
  ResourceMap,
  type ResourceKey,
} from "./resource.js";
export {
  defineEventChannel,
  EventBus,
  type EventChannel,
} from "./event.js";
export { CommandQueue, type Command } from "./command.js";
export {
  Schedule,
  tupleEqual,
  type ScheduleProfileEntry,
  type System,
  type SystemKey,
  type SystemOpts,
} from "./system.js";
export {
  World,
  WorldCommands,
  type ComponentInput,
  type Plugin,
} from "./world.js";
export * as sim from "./sim/index.js";
