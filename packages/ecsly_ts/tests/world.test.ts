import { beforeEach, describe, expect, it, vi } from "vitest";
import {
  World,
  _resetComponentIds,
  defineComponent,
  defineEventChannel,
  defineObjectComponent,
  defineResource,
  defineTagComponent,
  queryIter,
  TypedComponentColumn,
} from "../src/index.js";

beforeEach(() => {
  _resetComponentIds();
});

const Position = defineComponent("Position", { x: "f32", y: "f32" });
const Velocity = defineComponent("Velocity", { dx: "i32", hot: "u8" });
const Name = defineObjectComponent<string>("Name");
const Visible = defineTagComponent("Visible");

describe("World", () => {
  it("defers spawn visibility until flush", () => {
    const world = new World();
    world.spawnWith([Position, { x: 10, y: 20 }], [Name, "Alice"]);

    expect([...queryIter(world.query(Position, Name))]).toHaveLength(0);

    world.flush();
    const entries = [...queryIter(world.query(Position, Name))];
    expect(entries).toHaveLength(1);
    expect(entries[0]![2]).toBe("Alice");
  });

  it("despawns entities on flush and keeps swap-remove locations valid", () => {
    const world = new World();
    const e1 = world.spawnWith([Position, { x: 1, y: 1 }]);
    const e2 = world.spawnWith([Position, { x: 2, y: 2 }]);
    world.flush();

    world.despawn(e1);
    world.flush();

    const entries = [...queryIter(world.query(Position))];
    expect(entries).toHaveLength(1);
    expect(entries[0]![0]).toBe(e2);
    expect((entries[0]![1] as { x: number }).x).toBe(2);
  });

  it("recycles entity IDs with generation changes", () => {
    const world = new World();
    const e1 = world.spawnWith([Position, { x: 1, y: 1 }]);
    world.flush();
    world.despawn(e1);
    world.flush();

    const e2 = world.spawnWith([Position, { x: 2, y: 2 }]);
    world.flush();

    expect(world.entities.isAlive(e1)).toBe(false);
    expect(world.entities.isAlive(e2)).toBe(true);
    expect(e2).not.toBe(e1);
  });

  it("supports tag component queries without allocating tag columns", () => {
    const world = new World();
    world.spawnWith([Position, { x: 1, y: 1 }], [Visible]);
    world.spawnWith([Position, { x: 2, y: 2 }]);
    world.flush();

    const result = world.query(Position, Visible);
    const entries = [...queryIter(result, [Position.id, Visible.id])];
    expect(entries).toHaveLength(1);
    expect(entries[0]![2]).toBe(true);
    expect(result.archetypes[0]!.hasColumn(Visible.id)).toBe(false);
  });

  it("uses true typed arrays for typed component fields", () => {
    const world = new World();
    world.spawnWith([Position, { x: 1.5, y: 2.5 }], [Velocity, { dx: 3, hot: 1 }]);
    world.flush();

    const archetype = world.query(Position, Velocity).archetypes[0]!;
    const positionColumn = archetype.getColumn(Position.id);
    const velocityColumn = archetype.getColumn(Velocity.id);

    expect(positionColumn).toBeInstanceOf(TypedComponentColumn);
    expect((positionColumn as TypedComponentColumn).getFieldArray("x")).toBeInstanceOf(Float32Array);
    expect((velocityColumn as TypedComponentColumn).getFieldArray("dx")).toBeInstanceOf(Int32Array);
    expect((velocityColumn as TypedComponentColumn).getFieldArray("hot")).toBeInstanceOf(Uint8Array);
  });

  it("typed query views mutate backing arrays", () => {
    const world = new World();
    world.spawnWith([Position, { x: 1, y: 2 }]);
    world.flush();

    const [[, position]] = [...queryIter(world.query(Position))] as [[number, { x: number; y: number }]];
    position.x = 42;

    const [[, reread]] = [...queryIter(world.query(Position))] as [[number, { x: number; y: number }]];
    expect(reread.x).toBe(42);
  });

  it("queues insert and remove component migrations", () => {
    const world = new World();
    const entity = world.spawnWith([Position, { x: 1, y: 2 }]);
    world.flush();

    world.insert(entity, [Name, "plate"], [Visible]);
    expect([...queryIter(world.query(Position, Name, Visible))]).toHaveLength(0);
    world.flush();
    expect([...queryIter(world.query(Position, Name, Visible))]).toHaveLength(1);

    world.remove(entity, Visible);
    world.flush();
    expect([...queryIter(world.query(Position, Name, Visible))]).toHaveLength(0);
    expect([...queryIter(world.query(Position, Name))]).toHaveLength(1);
  });
});

describe("Resources and events", () => {
  it("stores resources by string or typed key", () => {
    const world = new World();
    const Delta = defineResource<number>("delta");

    world.resources.insert("name", "ecs");
    world.resources.insert(Delta, 0.016);

    expect(world.resources.get<string>("name")).toBe("ecs");
    expect(world.resources.get(Delta)).toBe(0.016);
  });

  it("reads typed event channels and clears events after schedule run", () => {
    const world = new World();
    const Click = defineEventChannel<{ x: number }>("click");
    world.events.emit(Click, { x: 10 });
    expect(world.events.read(Click)[0]!.x).toBe(10);

    world.createSchedule("update").add(() => {}, "noop");
    world.runSchedule("update");
    expect(world.events.read(Click)).toHaveLength(0);
  });
});

describe("Schedule", () => {
  it("runs systems in deterministic order", () => {
    const world = new World();
    const log: string[] = [];
    world.createSchedule("update").add(() => log.push("a"), "a").then(() => log.push("b"), "b");
    world.runSchedule("update");
    expect(log).toEqual(["a", "b"]);
  });

  it("skips keyed systems when keys are unchanged and supports invalidation", () => {
    const world = new World();
    let runs = 0;
    const schedule = world.createSchedule("update");
    schedule.add(() => runs++, "keyed", { key: () => [1] });

    schedule.run();
    schedule.run();
    expect(runs).toBe(1);

    world.invalidate("keyed");
    schedule.run();
    expect(runs).toBe(2);
  });

  it("uses Object.is tuple semantics", () => {
    const world = new World();
    let runs = 0;
    let value = 0;
    const schedule = world.createSchedule("update");
    schedule.add(() => runs++, "keyed", { key: () => [value] });
    schedule.run();
    value = -0;
    schedule.run();
    expect(runs).toBe(2);
  });

  it("does not clobber last key when key function throws", () => {
    const world = new World();
    let runs = 0;
    let mode: "ok" | "throw" = "ok";
    const schedule = world.createSchedule("update");
    schedule.add(() => runs++, "keyed", {
      key: () => {
        if (mode === "throw") throw new Error("boom");
        return [1];
      },
    });

    schedule.run();
    const errorSpy = vi.spyOn(console, "error").mockImplementation(() => {});
    mode = "throw";
    schedule.run();
    mode = "ok";
    schedule.run();
    errorSpy.mockRestore();

    expect(runs).toBe(1);
  });

  it("records profiling entries", () => {
    const world = new World();
    world.resources.insert("debugProfiling", true);
    const schedule = world.createSchedule("update");
    schedule.add(() => {}, "keyed", { key: () => [1] });
    schedule.run();
    schedule.run();

    const profile = world.resources.get<{ name: string; skipped: boolean }[]>("scheduleProfile:update");
    expect(profile[0]!.name).toBe("keyed");
    expect(profile[0]!.skipped).toBe(true);
  });
});

describe("Plugins", () => {
  it("installs plugins by name only once", () => {
    const world = new World();
    let builds = 0;
    const plugin = {
      name: "counter",
      build(target: World) {
        builds++;
        target.resources.insert("pluginInstalled", true);
      },
    };

    world.addPlugin(plugin);
    world.addPlugin(plugin);

    expect(builds).toBe(1);
    expect(world.resources.get<boolean>("pluginInstalled")).toBe(true);
  });
});
