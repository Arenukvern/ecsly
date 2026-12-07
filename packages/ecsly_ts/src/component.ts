export type FieldKind = "f32" | "i32" | "u8";
export type ComponentKind = "typed" | "object" | "tag";
export type ComponentFields = Record<string, FieldKind>;

let nextComponentId = 0;

export interface BaseComponentDef {
  readonly id: number;
  readonly name: string;
  readonly kind: ComponentKind;
}

export interface TypedComponentDef<T extends ComponentFields = ComponentFields>
  extends BaseComponentDef {
  readonly kind: "typed";
  readonly fields: T;
}

export interface ObjectComponentDef<T = unknown> extends BaseComponentDef {
  readonly kind: "object";
  readonly _value?: T;
}

export interface TagComponentDef extends BaseComponentDef {
  readonly kind: "tag";
}

export type ComponentDef<T = unknown> =
  | TypedComponentDef
  | ObjectComponentDef<T>
  | TagComponentDef;

export type TypedComponentValue<T extends ComponentFields = ComponentFields> = {
  [K in keyof T]: number;
};

export function defineComponent<T extends ComponentFields>(
  name: string,
  fields: T,
): TypedComponentDef<T> {
  return { id: nextComponentId++, name, kind: "typed", fields };
}

export function defineObjectComponent<T>(name: string): ObjectComponentDef<T> {
  return { id: nextComponentId++, name, kind: "object" };
}

export function defineTagComponent(name: string): TagComponentDef {
  return { id: nextComponentId++, name, kind: "tag" };
}

export function _resetComponentIds(): void {
  nextComponentId = 0;
}
