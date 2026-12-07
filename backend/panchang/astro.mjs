// Low-precision astronomy for Panchang (no dependencies).
// Moon: main terms of Meeus, Astronomical Algorithms ch. 47 (~0.05 deg).
// Sun: Meeus ch. 25 low-accuracy (~0.01 deg). Sunrise/sunset: NOAA method.
// All instants are milliseconds since the Unix epoch (UTC).

const RAD = Math.PI / 180;
export const norm = (d) => ((d % 360) + 360) % 360;
const wrap180 = (d) => ((((d + 180) % 360) + 360) % 360) - 180;
const centuries = (ms) => (ms / 86400000 + 2440587.5 - 2451545) / 36525;

/** Lahiri ayanamsa in degrees (same formula as the app's RashiCalculator). */
export const ayanamsa = (ms) => 23.853 + 1.396 * centuries(ms);

// [D, M, M', F, coefficient in 1e-6 degrees]
const MOON_TERMS = [
  [0, 0, 1, 0, 6288774],
  [2, 0, -1, 0, 1274027],
  [2, 0, 0, 0, 658314],
  [0, 0, 2, 0, 213618],
  [0, 1, 0, 0, -185116],
  [0, 0, 0, 2, -114332],
  [2, 0, -2, 0, 58793],
  [2, -1, -1, 0, 57066],
  [2, 0, 1, 0, 53322],
  [2, -1, 0, 0, 45758],
  [0, 1, -1, 0, -40923],
  [1, 0, 0, 0, -34720],
  [0, 1, 1, 0, -30383],
  [2, 0, 0, -2, 15327],
  [0, 0, 1, 2, -12528],
  [0, 0, 1, -2, 10980],
  [4, 0, -1, 0, 10675],
  [0, 0, 3, 0, 10034],
  [4, 0, -2, 0, 8548],
  [2, 1, -1, 0, -7888],
  [2, 1, 0, 0, -6766],
  [1, 0, -1, 0, -5163],
  [1, 1, 0, 0, 4987],
  [2, -1, 1, 0, 4036],
  [2, 0, 2, 0, 3994],
  [4, 0, 0, 0, 3861],
  [2, 0, -3, 0, 3665],
  [0, 1, -2, 0, -2689],
  [2, 0, -1, 2, -2602],
  [2, -1, -2, 0, 2390],
  [1, 0, 1, 0, -2348],
  [2, -2, 0, 0, 2236],
  [0, 1, 2, 0, -2120],
  [0, 2, 0, 0, -2069],
  [2, -2, -1, 0, 2048],
  [2, 0, 1, -2, -1773],
  [2, 0, 0, 2, -1595],
  [4, -1, -1, 0, 1215],
  [0, 0, 2, 2, -1110],
  [3, 0, -1, 0, -892],
  [2, 1, 1, 0, -810],
  [4, -1, -2, 0, 759],
  [0, 2, -1, 0, -713],
  [2, 2, -1, 0, -700],
  [2, 1, -2, 0, 691],
  [2, -1, 0, -2, 596],
  [4, 0, 1, 0, 549],
  [0, 0, 4, 0, 537],
  [4, -1, 0, 0, 520],
  [1, 0, -2, 0, -487]
];

export function moonTropical(ms) {
  const t = centuries(ms);
  const t2 = t * t;
  const lp = 218.3164477 + 481267.88123421 * t - 0.0015786 * t2;
  const d = norm(297.8501921 + 445267.1114034 * t - 0.0018819 * t2);
  const m = norm(357.5291092 + 35999.0502909 * t - 0.0001536 * t2);
  const mp = norm(134.9633964 + 477198.8675055 * t + 0.0087414 * t2);
  const f = norm(93.272095 + 483202.0175233 * t - 0.0036539 * t2);
  const e = 1 - 0.002516 * t - 0.0000074 * t2;
  let sum = 0;
  for (const [td, tm, tmp, tf, coef] of MOON_TERMS) {
    const arg = (td * d + tm * m + tmp * mp + tf * f) * RAD;
    const ef = Math.abs(tm) === 1 ? e : Math.abs(tm) === 2 ? e * e : 1;
    sum += coef * ef * Math.sin(arg);
  }
  sum += 3958 * Math.sin((119.75 + 131.849 * t) * RAD)
    + 1962 * Math.sin((lp - f) * RAD)
    + 318 * Math.sin((53.09 + 479264.29 * t) * RAD);
  return norm(lp + sum / 1e6);
}

export function sunTropical(ms) {
  const t = centuries(ms);
  const l0 = 280.46646 + 36000.76983 * t;
  const m = (357.52911 + 35999.05029 * t) * RAD;
  const c = (1.914602 - 0.004817 * t) * Math.sin(m)
    + 0.019993 * Math.sin(2 * m) + 0.000290 * Math.sin(3 * m);
  const omega = (125.04 - 1934.136 * t) * RAD;
  return norm(l0 + c - 0.00569 - 0.00478 * Math.sin(omega));
}

export const moonSidereal = (ms) => norm(moonTropical(ms) - ayanamsa(ms));
export const sunSidereal = (ms) => norm(sunTropical(ms) - ayanamsa(ms));

/** Moon-minus-sun longitude, 0..360. 12 degrees = one tithi. */
export const elongation = (ms) => norm(moonTropical(ms) - sunTropical(ms));

const MEAN_RATE = 12.19; // degrees per day, mean

/** Finds the instant near `guessMs` when elongation equals `target` degrees. */
export function solveElongation(target, guessMs) {
  let t = guessMs;
  for (let i = 0; i < 14; i++) {
    const err = wrap180(elongation(t) - target);
    t -= (err / MEAN_RATE) * 86400000;
  }
  return t;
}

/** Instant when the current tithi ends. */
export function tithiEnd(ms) {
  const e = elongation(ms);
  const target = ((Math.floor(e / 12) + 1) * 12) % 360;
  const guess = ms + ((((target - e) % 360) + 360) % 360 / MEAN_RATE) * 86400000;
  return solveElongation(target, guess);
}

export function previousNewMoon(ms) {
  return solveElongation(0, ms - (elongation(ms) / MEAN_RATE) * 86400000);
}

export function nextNewMoon(ms) {
  return solveElongation(0, previousNewMoon(ms) + 29.53 * 86400000);
}

/** NOAA sunrise/sunset for a local calendar date; returns UTC ms. */
export function sunriseSunset(year, month, day, lat, lon) {
  const base = Date.UTC(year, month - 1, day);
  const at = (rising) => {
    let tMs = base + (720 - 4 * lon) * 60000; // local solar noon, first guess
    for (let i = 0; i < 4; i++) {
      const t = centuries(tMs);
      const l0 = norm(280.46646 + 36000.76983 * t) * RAD;
      const m = (357.52911 + 35999.05029 * t) * RAD;
      const ecc = 0.016708634 - 0.000042037 * t;
      const eps = (23.4393 - 0.013 * t) * RAD;
      const y = Math.tan(eps / 2) ** 2;
      const eqTime = 4 / RAD * (y * Math.sin(2 * l0) - 2 * ecc * Math.sin(m)
        + 4 * ecc * y * Math.sin(m) * Math.cos(2 * l0)
        - 0.5 * y * y * Math.sin(4 * l0) - 1.25 * ecc * ecc * Math.sin(2 * m));
      const lam = sunTropical(tMs) * RAD;
      const decl = Math.asin(Math.sin(eps) * Math.sin(lam));
      const latR = lat * RAD;
      const cosHa = Math.cos(90.833 * RAD) / (Math.cos(latR) * Math.cos(decl))
        - Math.tan(latR) * Math.tan(decl);
      const ha = Math.acos(Math.max(-1, Math.min(1, cosHa))) / RAD;
      const minutes = 720 - 4 * lon - eqTime + (rising ? -4 * ha : 4 * ha);
      tMs = base + minutes * 60000;
    }
    return tMs;
  };
  return { sunrise: at(true), sunset: at(false) };
}
