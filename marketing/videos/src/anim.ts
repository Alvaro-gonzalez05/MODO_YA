import { Easing, interpolate, spring } from "remotion";

// Curvas compartidas. "Expo out" es la que usan casi todos los motion de producto:
// arranca rápido y se asienta suave, se siente caro.
export const EXPO = Easing.bezier(0.16, 1, 0.3, 1);
export const SNAP = Easing.bezier(0.7, 0, 0.2, 1);

const clamp = { extrapolateLeft: "clamp", extrapolateRight: "clamp" } as const;

/** 0→1 con easing, empezando en `at` y durando `dur` fotogramas. */
export const ease = (frame: number, at: number, dur: number, easing = EXPO) =>
  interpolate(frame, [at, at + dur], [0, 1], { ...clamp, easing });

/** Resorte 0→1 desde `at`. Con poco amortiguamiento rebota apenas. */
export const pop = (frame: number, fps: number, at: number, damping = 14, mass = 0.7) =>
  spring({ frame: frame - at, fps, config: { damping, mass, stiffness: 180 } });

/** Igual que pop pero sin rebote, para movimientos grandes. */
export const glide = (frame: number, fps: number, at: number) =>
  spring({ frame: frame - at, fps, config: { damping: 200 }, durationInFrames: 22 });

export const lerp = (t: number, a: number, b: number) => a + (b - a) * t;

/** 1 mientras dura una escena, con salida rápida al final. */
export const exitOut = (frame: number, end: number, dur = 8) =>
  interpolate(frame, [end - dur, end], [1, 0], { ...clamp, easing: Easing.in(Easing.cubic) });
