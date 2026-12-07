import type { World } from "./world.js";

export type System = (world: World) => void;
export type SystemKey = (world: World) => readonly unknown[];

export interface SystemOpts {
  readonly key?: SystemKey;
}

export interface ScheduleProfileEntry {
  readonly name: string;
  readonly durationMs: number;
  readonly skipped: boolean;
  readonly invalidated: boolean;
}

interface SystemEntry {
  readonly fn: System;
  readonly name: string;
  readonly key?: SystemKey;
  lastKey?: readonly unknown[];
}

export function tupleEqual(a: readonly unknown[], b: readonly unknown[]): boolean {
  if (a.length !== b.length) return false;
  for (let i = 0; i < a.length; i++) {
    if (!Object.is(a[i], b[i])) return false;
  }
  return true;
}

export class Schedule {
  private systems: SystemEntry[] = [];

  constructor(
    readonly name: string,
    private readonly world: World,
  ) {}

  add(system: System, name = `system_${this.systems.length}`, opts?: SystemOpts): this {
    this.systems.push({ fn: system, name, key: opts?.key });
    return this;
  }

  then(system: System, name = `system_${this.systems.length}`, opts?: SystemOpts): this {
    return this.add(system, name, opts);
  }

  insertBefore(refName: string, system: System, name = `system_${this.systems.length}`, opts?: SystemOpts): this {
    const entry: SystemEntry = { fn: system, name, key: opts?.key };
    const index = this.systems.findIndex((candidate) => candidate.name === refName);
    if (index >= 0) {
      this.systems.splice(index, 0, entry);
    } else {
      this.systems.push(entry);
    }
    return this;
  }

  run(): void {
    const profilingEnabled = this.world.resources.tryGet<boolean>("debugProfiling") ?? false;
    const timings: ScheduleProfileEntry[] = [];

    for (const system of this.systems) {
      const invalidated = this.world.consumeInvalidation(system.name);
      let skipped = false;

      if (system.key) {
        try {
          const nextKey = system.key(this.world);
          if (!invalidated && system.lastKey !== undefined && tupleEqual(system.lastKey, nextKey)) {
            skipped = true;
          } else {
            system.lastKey = nextKey;
          }
        } catch (error) {
          console.error(`[schedule:${this.name}] key fn for "${system.name}" threw:`, error);
          skipped = true;
        }
      }

      if (skipped) {
        if (profilingEnabled) {
          timings.push({ name: system.name, durationMs: 0, skipped: true, invalidated: false });
        }
        continue;
      }

      const start = profilingEnabled ? performance.now() : 0;
      system.fn(this.world);
      if (profilingEnabled) {
        timings.push({
          name: system.name,
          durationMs: performance.now() - start,
          skipped: false,
          invalidated,
        });
      }
    }

    if (profilingEnabled) {
      this.world.resources.insert(`scheduleProfile:${this.name}`, timings);
    }

    this.world.events.clearAll();
  }
}
