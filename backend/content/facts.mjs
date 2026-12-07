// Grounding facts for one (date, rashi): everything the forecast text may rely
// on. The model is told to use ONLY these, so a reviewer can check the text
// against the facts shown next to it.
import { moonSidereal, sunriseSunset } from '../panchang/astro.mjs';
import { computePanchang, findLocation } from '../panchang/panchang.mjs';

export const RASHIS = ['mesha', 'vrishabha', 'mithuna', 'karka', 'simha', 'kanya',
  'tula', 'vrishchika', 'dhanu', 'makara', 'kumbha', 'meena'];

// Traditional Chandra bala: the Moon's house counted from the natal moon sign.
const FAVOURABLE_HOUSES = [1, 3, 6, 7, 10, 11];
const HOUSE_THEME = [
  'self, confidence', 'family, speech, savings', 'effort, courage, siblings',
  'home, peace of mind', 'intellect, learning, children', 'daily work, competition',
  'partnerships, spouse', 'delays, hidden matters, patience', 'guidance, luck, travel',
  'career, responsibility', 'gains, friends, fulfilled wishes', 'expenses, rest, solitude',
];
const WEEKDAY = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
const IST_MS = 330 * 60000;

export function buildFacts({ date, rashi, location = 'pune' }) {
  const loc = findLocation(location);
  if (!loc) throw new RangeError(`unknown location: ${location}`);
  const rashiIndex = RASHIS.indexOf(rashi);
  if (rashiIndex < 0) throw new RangeError(`unknown rashi: ${rashi}`);
  const [y, m, d] = date.split('-').map(Number);

  const { sunrise } = sunriseSunset(y, m, d, loc.lat, loc.lon);
  const morningSign = Math.floor(moonSidereal(sunrise) / 30);
  const lateEvening = Date.UTC(y, m - 1, d, 23, 59) - IST_MS;
  const eveningSign = Math.floor(moonSidereal(lateEvening) / 30);

  const house = ((morningSign - rashiIndex + 12) % 12) + 1;
  const pan = computePanchang({ date, location, lang: 'en' });
  return {
    date,
    weekday: WEEKDAY[new Date(Date.UTC(y, m - 1, d)).getUTCDay()],
    rashi,
    rashiIndex,
    moonSignAtSunrise: RASHIS[morningSign],
    moonChangesSignLaterToday: morningSign !== eveningSign ? RASHIS[eveningSign] : null,
    moonHouseFromRashi: house,
    houseTheme: HOUSE_THEME[house - 1],
    chandraBala: FAVOURABLE_HOUSES.includes(house) ? 'favourable' : 'challenging',
    panchang: {
      tithi: pan.tithi, paksha: pan.paksha, nakshatra: pan.nakshatra,
      yoga: pan.yoga, month: pan.marathiMonth,
      specials: pan.specials.map((s) => s.name),
    },
  };
}
