import { Audio } from "@remotion/media";
import { createContext, useContext } from "react";
import { interpolate, staticFile, useCurrentFrame, useVideoConfig } from "remotion";

/** Ganancia extra de los efectos. Los reels con voz en off la bajan para que la voz quede adelante y no sature. */
export const SfxGain = createContext(1);

// Efectos de sonido. Los de interfaz son de Kenney (CC0, ver public/sfx/LICENSE);
// whooshes, golpes, notificación y caja se sintetizan en scripts/audio.mjs.
export const SFX = {
  tap: "sfx/tap.wav",
  tap2: "sfx/tap2.wav",
  pop: "sfx/pop.wav",
  pop2: "sfx/pop2.wav",
  switch: "sfx/switch.wav",
  success: "sfx/success.wav",
  success2: "sfx/success2.wav",
  drop: "sfx/drop.wav",
  ding: "sfx/ding.wav",
  open: "sfx/open.wav",
  close: "sfx/close.wav",
  scroll: "sfx/scroll.wav",
  tick: "sfx/tick.wav",
  pluck: "sfx/pluck.wav",
  glitch: "sfx/glitch.wav",
  error: "sfx/error.wav",
  toggle: "sfx/toggle.wav",
  blip: "sfx/blip.wav",
  powerup: "sfx/powerup.wav",
  zapup: "sfx/zapup.wav",
  whoosh: "sfx/whoosh.wav",
  whooshLong: "sfx/whoosh-long.wav",
  swooshDown: "sfx/swoosh-down.wav",
  swipe: "sfx/swipe.wav",
  riser: "sfx/riser.wav",
  impact: "sfx/impact.wav",
  notify: "sfx/notify.wav",
  keyboard: "sfx/keyboard.wav",
  cash: "sfx/cash.wav",
  click: "sfx/click.wav",
  thud: "sfx/thud.wav",
  boing: "sfx/boing.wav",
  whip: "sfx/whip.wav",
} as const;

export type SfxName = keyof typeof SFX;

/** Un efecto que suena en el fotograma `at` (relativo a la escena). */
export const Sfx: React.FC<{ name: SfxName; at: number; volume?: number; rate?: number }> = ({
  name,
  at,
  volume = 0.7,
  rate = 1,
}) => {
  const { fps } = useVideoConfig();
  const gain = useContext(SfxGain);
  return (
    <Audio
      name={`SFX ${name}`}
      from={Math.round(at)}
      src={staticFile(SFX[name])}
      // Los efectos van por encima de la música: se escalan acá para que cada
      // escena pueda pensar en volúmenes "relativos" (0..1).
      volume={Math.min(1, volume * 1.35) * gain}
      playbackRate={rate}
      premountFor={fps}
    />
  );
};

/**
 * Música de fondo: entra con fundido, baja bajo la voz de los efectos y sale
 * con fundido. Los efectos tienen que sentirse por encima: la música va baja.
 */
export const Music: React.FC<{ track: string; volume?: number; fadeOutFrames?: number }> = ({
  track,
  volume = 0.26,
  fadeOutFrames = 24,
}) => {
  const frame = useCurrentFrame();
  const { fps, durationInFrames } = useVideoConfig();
  return (
    <Audio
      name={`Música ${track}`}
      src={staticFile(`music/${track}.mp3`)}
      premountFor={fps}
      volume={
        interpolate(frame, [0, 6], [0, volume], { extrapolateLeft: "clamp", extrapolateRight: "clamp" }) *
        interpolate(frame, [durationInFrames - fadeOutFrames, durationInFrames - 1], [1, 0], {
          extrapolateLeft: "clamp",
          extrapolateRight: "clamp",
        })
      }
    />
  );
};
