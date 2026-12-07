import type {
  ComponentDef,
  FieldKind,
  TypedComponentDef,
  TypedComponentValue,
} from "./component.js";

export type NumericArray = Float32Array | Int32Array | Uint8Array;

export interface DataColumn<T = unknown> {
  readonly component: ComponentDef;
  readonly length: number;
  push(value: T | undefined): void;
  swapRemove(row: number): void;
  get(row: number): T;
  getSnapshot(row: number): T;
  set(row: number, value: T): void;
}

function createNumericArray(kind: FieldKind, capacity: number): NumericArray {
  switch (kind) {
    case "f32":
      return new Float32Array(capacity);
    case "i32":
      return new Int32Array(capacity);
    case "u8":
      return new Uint8Array(capacity);
  }
}

function growNumericArray(kind: FieldKind, current: NumericArray): NumericArray {
  const next = createNumericArray(kind, Math.max(8, current.length * 2));
  next.set(current);
  return next;
}

export class TypedComponentColumn<
  TFields extends Record<string, FieldKind> = Record<string, FieldKind>,
> implements DataColumn<TypedComponentValue<TFields>>
{
  readonly component: TypedComponentDef<TFields>;
  private arrays: Map<keyof TFields & string, NumericArray> = new Map();
  private fieldNames: (keyof TFields & string)[];
  private fieldKinds: TFields;
  private rowCount = 0;

  constructor(component: TypedComponentDef<TFields>, initialCapacity = 8) {
    this.component = component;
    this.fieldKinds = component.fields;
    this.fieldNames = Object.keys(component.fields) as (keyof TFields & string)[];
    for (const field of this.fieldNames) {
      this.arrays.set(field, createNumericArray(component.fields[field]!, initialCapacity));
    }
  }

  get length(): number {
    return this.rowCount;
  }

  push(value: Partial<TypedComponentValue<TFields>> | undefined): void {
    this.ensureCapacity(this.rowCount + 1);
    for (const field of this.fieldNames) {
      this.arrays.get(field)![this.rowCount] = Number(value?.[field] ?? 0);
    }
    this.rowCount++;
  }

  swapRemove(row: number): void {
    const last = this.rowCount - 1;
    if (row < 0 || row > last) return;
    if (row !== last) {
      for (const field of this.fieldNames) {
        const array = this.arrays.get(field)!;
        array[row] = array[last]!;
      }
    }
    this.rowCount--;
  }

  get(row: number): TypedComponentValue<TFields> {
    this.assertRow(row);
    const view: Record<string, number> = {};
    for (const field of this.fieldNames) {
      Object.defineProperty(view, field, {
        enumerable: true,
        configurable: false,
        get: () => this.arrays.get(field)![row]!,
        set: (value: number) => {
          this.arrays.get(field)![row] = value;
        },
      });
    }
    return view as TypedComponentValue<TFields>;
  }

  getSnapshot(row: number): TypedComponentValue<TFields> {
    this.assertRow(row);
    const value: Record<string, number> = {};
    for (const field of this.fieldNames) {
      value[field] = this.arrays.get(field)![row]!;
    }
    return value as TypedComponentValue<TFields>;
  }

  set(row: number, value: Partial<TypedComponentValue<TFields>>): void {
    this.assertRow(row);
    for (const field of this.fieldNames) {
      if (value[field] !== undefined) {
        this.arrays.get(field)![row] = Number(value[field]);
      }
    }
  }

  getFieldArray(field: keyof TFields & string): NumericArray {
    const array = this.arrays.get(field);
    if (!array) {
      throw new Error(`Field "${field}" not found on component "${this.component.name}"`);
    }
    return array;
  }

  private ensureCapacity(size: number): void {
    for (const field of this.fieldNames) {
      const array = this.arrays.get(field)!;
      if (size <= array.length) continue;
      this.arrays.set(field, growNumericArray(this.fieldKinds[field]!, array));
    }
  }

  private assertRow(row: number): void {
    if (row < 0 || row >= this.rowCount) {
      throw new Error(`Row ${row} is out of bounds for component "${this.component.name}"`);
    }
  }
}

export class ObjectComponentColumn<T = unknown> implements DataColumn<T> {
  readonly component: ComponentDef<T>;
  private values: T[] = [];

  constructor(component: ComponentDef<T>) {
    this.component = component;
  }

  get length(): number {
    return this.values.length;
  }

  push(value: T | undefined): void {
    this.values.push(value as T);
  }

  swapRemove(row: number): void {
    const last = this.values.length - 1;
    if (row < 0 || row > last) return;
    if (row !== last) {
      this.values[row] = this.values[last]!;
    }
    this.values.pop();
  }

  get(row: number): T {
    return this.values[row] as T;
  }

  getSnapshot(row: number): T {
    return this.get(row);
  }

  set(row: number, value: T): void {
    this.values[row] = value;
  }
}

export function createColumn(component: ComponentDef): DataColumn | undefined {
  switch (component.kind) {
    case "typed":
      return new TypedComponentColumn(component);
    case "object":
      return new ObjectComponentColumn(component);
    case "tag":
      return undefined;
  }
}
