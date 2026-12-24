// Los giros del camino, para la navegación del rider.
//
// Cada proveedor los nombra a su manera; acá se pasan a los nombres que entiende
// la app (TipoDeGiro, en my_ui). El texto en castellano lo arma la app: el del
// proveedor dice "Gire a la derecha hacia...", y acá se habla de vos.

export type Giro = { indice: number; tipo: string; calle: string | null };

/** "Avenida San Martín (Sur)" -> "Av. San Martín": así la nombra la gente. */
export function calle(nombres: (string | undefined)[]): string | null {
  const conNombre = nombres.filter((n): n is string => !!n);
  // "RN40 / Avenida San Martín": adentro del pueblo nadie le dice ruta 40.
  const n = conNombre.find((x) => !/^R[NP] ?\d+$/i.test(x)) ?? conNombre[0];
  if (!n) return null;
  return n.replace(/ \((este|oeste|norte|sur|e|o|n|s)\)/i, '')
    .replace('Avenida', 'Av.').replace('Comandante', 'Cte.').replace('General ', 'Gral. ');
}

/** `texto` es el tipo del proveedor ("SharpLeft", "turn sharp left"). */
export function tipoDeGiro(texto: string): string | null {
  const t = texto.toLowerCase().replace(/[^a-z]/g, '');
  if (/^(start|depart|begin)/.test(t)) return null;
  if (/^(destination|arrive)/.test(t)) return 'llegada';
  if (/roundabout|rotary/.test(t)) return t.includes('exit') ? null : 'rotonda';
  if (/uturn|turnaround/.test(t)) return 'vuelta';
  const lado = t.includes('left') ? 'izquierda' : t.includes('right') ? 'derecha' : null;
  if (!lado) return null;
  if (t.includes('sharp')) return `cerrada_${lado}`;
  if (/slight|merge|exit|ramp|keep|stay|fork/.test(t)) return `leve_${lado}`;
  return lado;
}

// deno-lint-ignore no-explicit-any
export function girosDeGeoapify(pasos: any[]): Giro[] {
  return pasos.flatMap((p) => {
    const tipo = tipoDeGiro(String(p?.instruction?.type ?? ''));
    return tipo ? [{ indice: Number(p.from_index), tipo, calle: calle(p.instruction.streets ?? []) }] : [];
  });
}

/** OSRM no da el índice: sale de ir contando los puntos de cada paso. */
// deno-lint-ignore no-explicit-any
export function girosDeOsrm(pasos: any[]): { puntos: [number, number][]; giros: Giro[] } {
  const puntos: [number, number][] = [];
  const giros: Giro[] = [];
  for (const p of pasos) {
    const m = p.maneuver;
    // "new name" y "continue" derecho: la calle cambia de nombre, no se dobla.
    const tipo = m.type === 'new name' ? null : tipoDeGiro(`${m.type} ${m.modifier ?? ''}`);
    if (tipo) giros.push({ indice: Math.max(0, puntos.length - 1), tipo, calle: calle([p.name]) });
    const g = p.geometry.coordinates.map((c: number[]) => [c[1], c[0]] as [number, number]);
    puntos.push(...(puntos.length ? g.slice(1) : g));
  }
  return { puntos, giros };
}
