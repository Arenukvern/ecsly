export interface ResourceKey<T> {
  readonly name: string;
  readonly _value?: T;
}

export function defineResource<T>(name: string): ResourceKey<T> {
  return { name };
}

export class ResourceMap {
  private resources: Map<string, unknown> = new Map();

  insert<T>(key: string | ResourceKey<T>, value: T): void {
    this.resources.set(resourceName(key), value);
  }

  get<T>(key: string | ResourceKey<T>): T {
    const name = resourceName(key);
    if (!this.resources.has(name)) {
      throw new Error(`Resource "${name}" not found`);
    }
    return this.resources.get(name) as T;
  }

  tryGet<T>(key: string | ResourceKey<T>): T | undefined {
    return this.resources.get(resourceName(key)) as T | undefined;
  }

  has<T>(key: string | ResourceKey<T>): boolean {
    return this.resources.has(resourceName(key));
  }

  delete<T>(key: string | ResourceKey<T>): boolean {
    return this.resources.delete(resourceName(key));
  }
}

function resourceName<T>(key: string | ResourceKey<T>): string {
  return typeof key === "string" ? key : key.name;
}
