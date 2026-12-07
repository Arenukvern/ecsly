export interface EventChannel<T> {
  readonly name: string;
  readonly _event?: T;
}

export function defineEventChannel<T>(name: string): EventChannel<T> {
  return { name };
}

export class EventBus {
  private channels: Map<string, unknown[]> = new Map();

  emit<T>(channel: string | EventChannel<T>, event: T): void {
    const name = channelName(channel);
    if (!this.channels.has(name)) {
      this.channels.set(name, []);
    }
    this.channels.get(name)!.push(event);
  }

  read<T>(channel: string | EventChannel<T>): readonly T[] {
    return (this.channels.get(channelName(channel)) as T[] | undefined) ?? [];
  }

  clear<T>(channel: string | EventChannel<T>): void {
    const events = this.channels.get(channelName(channel));
    if (events) events.length = 0;
  }

  clearAll(): void {
    for (const events of this.channels.values()) {
      events.length = 0;
    }
  }
}

function channelName<T>(channel: string | EventChannel<T>): string {
  return typeof channel === "string" ? channel : channel.name;
}
