import type { World } from "./world.js";

export type Command = (world: World) => void;

export class CommandQueue {
  private commands: Command[] = [];

  enqueue(command: Command): void {
    this.commands.push(command);
  }

  flush(world: World): void {
    while (this.commands.length > 0) {
      const commands = this.commands;
      this.commands = [];
      for (const command of commands) {
        command(world);
      }
    }
  }

  get size(): number {
    return this.commands.length;
  }
}
