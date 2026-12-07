import { beforeEach, describe, expect, it } from "vitest";
import {
  World,
  _resetComponentIds,
  defineComponent,
  defineTagComponent,
  queryForEach,
  queryIter,
  typedColumn,
} from "../src/index.js";

beforeEach(() => {
  _resetComponentIds();
});

const Position = defineComponent("Position", { x: "f32", y: "f32" });
const Velocity = defineComponent("Velocity", { dx: "f32", dy: "f32" });
const Hot = defineTagComponent("Hot");

describe("queryForEach", () => {
  it("visits every row exactly once, matching queryIter", () => {
    const world = new World();
    for (let i = 0; i < 32; i++) {
      world.spawnWith([Position, { x: i, y: -i }], [Velocity, { dx: 1, dy: 2 }]);
    }
    world.flush();

    const seen: number[] = [];
    queryForEach(world.query(Position, Velocity), (entity, row, archetype) => {
      seen.push(entity);
      const pos = typedColumn(archetype, Position)!;
      const xs = pos.getFieldArray("x");
      xs[row] = xs[row]! * 2;
    });

    const viaIter = [...queryIter(world.query(Position, Velocity))];
    expect(seen).toHaveLength(32);
    expect(new Set(seen).size).toBe(32);
    expect(viaIter.map(([, p]) => (p as { x: number }).x)).toEqual(
      seen.map((_, i) => i * 2),
    );
  });

  it("writes through getFieldArray are visible to later queries", () => {
    const world = new World();
    world.spawnWith([Position, { x: 3, y: 4 }], [Hot]);
    world.flush();

    queryForEach(world.query(Position), (_entity, row, archetype) => {
      typedColumn(archetype, Position)!.getFieldArray("y")[row] = 99;
    });

    const [, pos] = [...queryIter(world.query(Position))][0]!;
    expect((pos as { y: number }).y).toBe(99);
  });

  it("typedColumn returns undefined for tag components", () => {
    const world = new World();
    world.spawnWith([Position, { x: 0, y: 0 }], [Hot]);
    world.flush();
    queryForEach(world.query(Position, Hot), (_e, _r, archetype) => {
      expect(
        typedColumn(archetype, Hot as unknown as typeof Position),
      ).toBeUndefined();
    });
  });
});
