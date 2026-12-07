import { readFileSync } from 'node:fs';
import {
  ayanamsa, elongation, moonSidereal, nextNewMoon, previousNewMoon, sunSidereal,
  sunriseSunset, tithiEnd,
} from './astro.mjs';
import * as N from './names.mjs';

export const LOCATIONS = JSON.parse(
  readFileSync(new URL('./locations.json', import.meta.url), 'utf8'),
);
export const findLocation = (key) => LOCATIONS.find((l) => l.key === key);

/** All supported locations are on India Standard Time. */
const IST_MINUTES = 330;
const DAY = 86400000;

const pad = (n) => String(n).padStart(2, '0');
const local = (ms) => new Date(ms + IST_MINUTES * 60000);
export const hhmm = (ms) => local(ms).toISOString().slice(11, 16);
export const localIso = (ms) => local(ms).toISOString().slice(0, 16);

/** Tithi number 1..30 (1-15 shukla, 16-30 krishna) at an instant. */
export const tithiNumber = (ms) => Math.floor(elongation(ms) / 12) + 1;

/** Amanta month index (0 = Chaitra) and adhik flag for the lunar month at `ms`. */
export function lunarMonth(ms) {
  const start = previousNewMoon(ms);
  const end = nextNewMoon(ms);
  const signStart = Math.floor(sunSidereal(start) / 30);
  const signEnd = Math.floor(sunSidereal(end) / 30);
  return { index: (signStart + 1) % 12, adhik: signStart === signEnd };
}

// Rahu's slot (0-based, of 8 equal parts of the day) by weekday, Sunday = 0.
const RAHU_SLOT = [7, 1, 6, 4, 5, 3, 2];
// Same eighths-of-daylight scheme, Sunday first (0-based slot of the 8).
const YAMAGANDA_SLOT = [4, 3, 2, 1, 0, 6, 5];
const GULIKA_SLOT = [6, 5, 4, 3, 2, 1, 0];

function karanaName(elong, lang) {
  const k = Math.floor(elong / 6);
  if (k === 0 || k >= 57) return N.KARANA_FIXED[lang][k];
  return N.KARANA_MOVABLE[lang][(k - 1) % 7];
}

/** A named special day; `kind` is 'vrat' (observance) or 'festival'. */
const S = (mr, en, kind = 'vrat') => ({ mr, en, kind });
const F = (mr, en) => S(mr, en, 'festival');

function nextDay(y, m, d) {
  const n = new Date(Date.UTC(y, m - 1, d) + DAY);
  return [n.getUTCFullYear(), n.getUTCMonth() + 1, n.getUTCDate()];
}

function prevDay(y, m, d) {
  const n = new Date(Date.UTC(y, m - 1, d) - DAY);
  return [n.getUTCFullYear(), n.getUTCMonth() + 1, n.getUTCDate()];
}

/**
 * Special days. A vrat or festival is assigned to the date on which its tithi
 * prevails at a conventional time of day:
 *   sunrise (Ekadashi, Purnima, Amavasya), midday (Gudi Padwa, Ram Navami,
 *   Ganesh/Vinayaki Chaturthi), sunset (Pradosh), moonrise approximated as
 *   21:30 (Sankashti), local midnight (Maha Shivaratri).
 * For sunrise rules, if the tithi starts after one sunrise and ends before
 * the next (a "kshaya" tithi), the day on which it prevails at midday is used.
 * Where traditions differ by a day this follows the prevailing rule; festival
 * dates are to be reviewed by a domain expert before release.
 */
function specials({ t, weekday }) {
  const out = [];
  const n = (ms) => tithiNumber(ms);
  const monthAt = (ms) => {
    const m = lunarMonth(ms);
    return m.adhik ? -1 : m.index; // festivals never fall in an adhik month
  };
  // Instant at which one of `set` prevails for this date under the sunrise
  // rule, or null.
  const sunriseRule = (set) => {
    if (set.includes(n(t.sunrise))) return t.sunrise;
    if (set.includes(n(t.midday)) && !set.includes(n(t.nextSunrise))) return t.midday;
    return null;
  };
  const at = (ms, set) => (set.includes(n(ms)) ? ms : null);

  const ekadashi = sunriseRule([11, 26]);
  if (ekadashi !== null) {
    const m = monthAt(ekadashi);
    const shukla = n(ekadashi) === 11;
    if (m === 3 && shukla) out.push(S('देवशयनी (आषाढी) एकादशी', 'Devshayani (Ashadhi) Ekadashi'));
    else if (m === 7 && shukla) out.push(S('प्रबोधिनी (कार्तिकी) एकादशी', 'Prabodhini (Kartiki) Ekadashi'));
    else out.push(S('एकादशी', 'Ekadashi'));
  }
  if (at(t.evening, [19]) !== null) {
    out.push(weekday === 2 ? S('अंगारकी संकष्टी चतुर्थी', 'Angarki Sankashti Chaturthi')
      : S('संकष्टी चतुर्थी', 'Sankashti Chaturthi'));
  }
  if (at(t.midday, [4]) !== null) {
    out.push(monthAt(t.midday) === 5 ? S('गणेश चतुर्थी', 'Ganesh Chaturthi')
      : S('विनायकी चतुर्थी', 'Vinayaki Chaturthi'));
  }
  if (at(t.sunset, [13, 28]) !== null) out.push(S('प्रदोष', 'Pradosh'));
  const purnima = sunriseRule([15]);
  if (purnima !== null) {
    out.push(monthAt(purnima) === 3 ? S('गुरुपौर्णिमा', 'Guru Purnima') : S('पौर्णिमा', 'Purnima'));
  }
  if (sunriseRule([30]) !== null) out.push(S('अमावस्या', 'Amavasya'));
  if (at(t.midday, [1]) !== null && monthAt(t.midday) === 0) out.push(S('गुढीपाडवा', 'Gudi Padwa'));
  if (at(t.midday, [9]) !== null && monthAt(t.midday) === 0) out.push(S('रामनवमी', 'Ram Navami'));
  if (at(t.midnight, [29]) !== null && monthAt(t.midnight) === 10) {
    out.push(S('महाशिवरात्री', 'Maha Shivaratri'));
  }
  // Festivals (amanta months: 0 Chaitra ... 11 Phalguna). Tithi numbers 1-30.
  const festival = (ms, tithis, month, name) => {
    if (ms !== null && tithis.includes(n(ms)) && monthAt(ms) === month) out.push(name);
  };
  festival(t.sunset, [15], 11, F('होळी (होलिका दहन)', 'Holi (Holika Dahan)'));
  festival(sunriseRule([15]), [15], 0, F('हनुमान जयंती', 'Hanuman Jayanti'));
  festival(t.midday, [3], 1, F('अक्षय्य तृतीया', 'Akshaya Tritiya'));
  festival(t.midday, [5], 4, F('नागपंचमी', 'Nag Panchami'));
  festival(sunriseRule([15]), [15], 4, F('नारळी पौर्णिमा / रक्षाबंधन', 'Narali Purnima / Raksha Bandhan'));
  festival(t.midnight, [23], 4, F('गोकुळाष्टमी', 'Janmashtami'));
  festival(t.midday, [14], 5, F('अनंत चतुर्दशी', 'Anant Chaturdashi'));
  festival(sunriseRule([1]), [1], 6, F('नवरात्र प्रारंभ (घटस्थापना)', 'Navratri begins (Ghatasthapana)'));
  festival(t.midday, [10], 6, F('दसरा (विजयादशमी)', 'Dussehra (Vijayadashami)'));
  festival(t.sunset, [27], 6, F('वसुबारस', 'Vasubaras'));
  festival(t.sunset, [28], 6, F('धनत्रयोदशी', 'Dhantrayodashi'));
  festival(t.sunrise, [29], 6, F('नरक चतुर्दशी', 'Narak Chaturdashi'));
  festival(t.sunset, [30], 6, F('लक्ष्मीपूजन', 'Lakshmi Pujan'));
  festival(t.sunrise, [1], 7, F('दिवाळी पाडवा (बलिप्रतिपदा)', 'Diwali Padwa (Balipratipada)'));
  festival(t.midday, [2], 7, F('भाऊबीज', 'Bhaubeej'));
  // Makar Sankranti: the sun enters sidereal Makara (270 deg) after the
  // previous sunset and up to this sunset.
  if (sunSidereal(t.prevSunset) < 270 && sunSidereal(t.sunset) >= 270) {
    out.push(F('मकरसंक्रांती', 'Makar Sankranti'));
  }
  return out;
}

/**
 * Panchang for one local calendar date and city. `date` is `YYYY-MM-DD`.
 * Returns the payload of the API's `panchang` card (version 1).
 */
export function computePanchang({ date, location, lang }) {
  const loc = findLocation(location);
  if (!loc) throw new RangeError(`unknown location: ${location}`);
  const [y, mo, d] = date.split('-').map(Number);
  const midnightLocal = Date.UTC(y, mo - 1, d) - IST_MINUTES * 60000;
  const atLocal = (h, min = 0) => midnightLocal + (h * 60 + min) * 60000;

  const { sunrise, sunset } = sunriseSunset(y, mo, d, loc.lat, loc.lon);
  const weekday = new Date(Date.UTC(y, mo - 1, d)).getUTCDay();

  const e = elongation(sunrise);
  const num = Math.floor(e / 12) + 1;
  const paksha = num <= 15 ? 'shukla' : 'krishna';
  const inPaksha = ((num - 1) % 15) + 1;
  const tithi = inPaksha === 15 ? (num === 15 ? N.PURNIMA[lang] : N.AMAVASYA[lang])
    : N.TITHI[lang][inPaksha - 1];

  const moonSid = moonSidereal(sunrise);
  const nakshatra = N.NAKSHATRA[lang][Math.floor(moonSid / (360 / 27))];
  const yogaIdx = Math.floor(((moonSid + sunSidereal(sunrise)) % 360) / (360 / 27));

  const month = lunarMonth(sunrise);
  const monthName = (month.adhik ? `${N.ADHIK[lang]} ` : '') + N.MONTH[lang][month.index];

  const part = (sunset - sunrise) / 8;
  const rahuStart = sunrise + RAHU_SLOT[weekday] * part;

  const found = specials({
    t: {
      sunrise, sunset, midday: atLocal(12), evening: atLocal(21, 30),
      midnight: atLocal(23, 59),
      nextSunrise: sunriseSunset(...nextDay(y, mo, d), loc.lat, loc.lon).sunrise,
      prevSunset: sunriseSunset(...prevDay(y, mo, d), loc.lat, loc.lon).sunset,
    },
    weekday,
  });

  return {
    tithi, paksha, nakshatra,
    yoga: N.YOGA[lang][yogaIdx],
    karana: karanaName(e, lang),
    marathiMonth: monthName,
    sunrise: hhmm(sunrise),
    sunset: hhmm(sunset),
    rahukaal: `${hhmm(rahuStart)}-${hhmm(rahuStart + part)}`,
    yamaganda: `${hhmm(sunrise + YAMAGANDA_SLOT[weekday] * part)}-${hhmm(sunrise + (YAMAGANDA_SLOT[weekday] + 1) * part)}`,
    gulika: `${hhmm(sunrise + GULIKA_SLOT[weekday] * part)}-${hhmm(sunrise + (GULIKA_SLOT[weekday] + 1) * part)}`,
    // Abhijit: the 8th of the 15 daytime muhurtas, i.e. centred on local solar noon.
    abhijit: `${hhmm((sunrise + sunset) / 2 - (sunset - sunrise) / 30)}-${hhmm((sunrise + sunset) / 2 + (sunset - sunrise) / 30)}`,
    // Brahma muhurta: 96 to 48 minutes before sunrise.
    brahmaMuhurta: `${hhmm(sunrise - 96 * 60000)}-${hhmm(sunrise - 48 * 60000)}`,
    moonRashi: N.RASHI[lang][Math.floor(moonSid / 30)],
    tithiEndsAt: localIso(tithiEnd(sunrise)),
    specials: found.map((s) => ({ name: s[lang], kind: s.kind })),
  };
}

export { ayanamsa };
