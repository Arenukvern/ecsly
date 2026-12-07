/** Thrust division at a speed; constants are caller-owned (no game balance table). */
export function taper(speed: number, speedRef: number, speedTaper: number): number {
  const ratio = speed / speedRef;
  return 1 + speedTaper * ratio * ratio;
}

export function applyDv(
  v: { x: number; z: number },
  dvx: number,
  dvz: number,
  fuel: number,
  burnPerDv: number,
): { applied: number; burned: number } {
  const vx0 = v.x;
  const vz0 = v.z;
  v.x += dvx;
  v.z += dvz;
  let landed = Math.hypot(v.x - vx0, v.z - vz0);
  let burned = landed * burnPerDv;
  if (burned > fuel) {
    const k = landed > 0 ? fuel / burned : 0;
    v.x = vx0 + (v.x - vx0) * k;
    v.z = vz0 + (v.z - vz0) * k;
    burned = fuel;
    landed = burned / burnPerDv;
  }
  return { applied: landed, burned };
}

export function applyDv3(
  v: { x: number; y: number; z: number },
  dvx: number,
  dvy: number,
  dvz: number,
  fuel: number,
  burnPerDv: number,
): { applied: number; burned: number } {
  const vx0 = v.x, vy0 = v.y, vz0 = v.z;
  v.x += dvx; v.y += dvy; v.z += dvz;
  let landed = Math.hypot(v.x - vx0, v.y - vy0, v.z - vz0);
  let burned = landed * burnPerDv;
  if (burned > fuel) {
    const k = landed > 0 ? fuel / burned : 0;
    v.x = vx0 + (v.x - vx0) * k;
    v.y = vy0 + (v.y - vy0) * k;
    v.z = vz0 + (v.z - vz0) * k;
    burned = fuel;
    landed = burned / burnPerDv;
  }
  return { applied: landed, burned };
}