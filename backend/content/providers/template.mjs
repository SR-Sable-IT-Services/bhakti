// Deterministic, offline "provider": composes plain text from the facts.
// Used in development and tests, and as a visible baseline for reviewers.
// Its output is marked source "template" and is never auto-approved in prod.
const THEME = {
  mr: ['स्वतःकडे लक्ष द्या; आत्मविश्वास टिकवा.', 'कुटुंब आणि बचतीकडे लक्ष द्या.',
    'प्रयत्न आणि भावंडांशी सहकार्य उपयोगी ठरेल.', 'घरातील शांतता आणि विश्रांतीला प्राधान्य द्या.',
    'शिकण्यावर आणि मुलांशी संवादावर भर द्या.', 'दैनंदिन कामांत आणि स्पर्धेत संयम ठेवा.',
    'जोडीदार किंवा भागीदारांशी मोकळा संवाद साधा.', 'घाई टाळा; थोडा विलंब झाला तरी धीर धरा.',
    'अनुभवी व्यक्तींचे मार्गदर्शन उपयुक्त ठरेल.', 'कामाच्या ठिकाणी जबाबदारी चांगली पार पाडा.',
    'मित्रांचे सहकार्य आणि अपेक्षित लाभ संभवतात.', 'खर्च आणि विश्रांती यांचा समतोल राखा.'],
  en: ['Look after yourself and keep your confidence.', 'Pay attention to family and savings.',
    'Steady effort and cooperation with siblings will help.', 'Give priority to peace at home and rest.',
    'Focus on learning and talking with children.', 'Stay patient in daily work and competition.',
    'Talk openly with your partner or associates.', 'Avoid haste; be patient if things run slow.',
    'Guidance from experienced people will help.', 'Carry out your responsibilities at work well.',
    'Friends\' support and hoped-for gains are possible.', 'Balance spending with rest.'],
};
const FRAME = {
  favourable: { mr: ['आजचा दिवस अनुकूल आहे', 'आज चांगली संधी मिळू शकते'],
    en: ['A supportive day ahead', 'A good day to move ahead'] },
  challenging: { mr: ['आज संयमाने पुढे जा', 'आजचा दिवस शांतपणे घ्या'],
    en: ['Take today calmly', 'A day for patience'] },
};
const POOL = {
  favourable: {
    mr: { career: 'कामात प्रगतीची शक्यता आहे.', money: 'आर्थिक बाबतीत समाधानकारक दिवस.',
      health: 'पुरेशी विश्रांती आणि पाणी घ्या.', relations: 'जवळच्या लोकांशी सलोखा राहील.',
      caution: 'अति आत्मविश्वास टाळा.' },
    en: { career: 'Progress at work looks likely.', money: 'A reasonably comfortable day for finances.',
      health: 'Rest well and drink enough water.', relations: 'Good harmony with those close to you.',
      caution: 'Avoid overconfidence.' },
  },
  challenging: {
    mr: { career: 'कामात संयम आणि सातत्य ठेवा.', money: 'मोठे आर्थिक निर्णय पुढे ढकला.',
      health: 'थोडी विश्रांती घ्या आणि हलके चाला.', relations: 'बोलताना शांत राहा.',
      caution: 'घाईत निर्णय टाळा.' },
    en: { career: 'Keep steady and patient at work.', money: 'Put big money decisions off for now.',
      health: 'Take a little rest and a gentle walk.', relations: 'Stay calm when speaking.',
      caution: 'Avoid hasty decisions.' },
  },
};
const COLOURS = {
  mr: { Sunday: 'केशरी', Monday: 'पांढरा', Tuesday: 'लाल', Wednesday: 'हिरवा', Thursday: 'पिवळा',
    Friday: 'गुलाबी', Saturday: 'निळा' },
  en: { Sunday: 'Orange', Monday: 'White', Tuesday: 'Red', Wednesday: 'Green', Thursday: 'Yellow',
    Friday: 'Pink', Saturday: 'Blue' },
};

/** The wording tables, exported so other implementations (backend/spring) use the same text. */
export const TEMPLATE_DATA = { THEME, FRAME, POOL, COLOURS };

export const templateProvider = {
  name: 'template',
  async generate(facts) {
    const bala = facts.chandraBala;
    const day = Number(facts.date.slice(8, 10));
    const luckyNumber = ((facts.rashiIndex + day) % 9) + 1;
    const out = {};
    for (const lang of ['mr', 'en']) {
      const special = (lang === 'mr' ? facts.panchang.specialsMr : facts.panchang.specials)[0];
      const frame = FRAME[bala][lang][day % 2];
      const theme = THEME[lang][facts.moonHouseFromRashi - 1];
      out[lang] = {
        headline: frame,
        overall: special ? `${special}. ${theme}` : theme,
        ...POOL[bala][lang],
        luckyColour: COLOURS[lang][facts.weekday],
        luckyNumber,
      };
    }
    return out;
  },
  async generateWeekly(facts) {
    const out = {};
    const WEEKDAY_MR = { Sunday: 'रविवार', Monday: 'सोमवार', Tuesday: 'मंगळवार', Wednesday: 'बुधवार',
      Thursday: 'गुरुवार', Friday: 'शुक्रवार', Saturday: 'शनिवार' };
    const luckyNumber = (facts.rashiIndex % 9) + 1;
    for (const lang of ['mr', 'en']) {
      const good = facts.favourableDays.length >= 4;
      const sp = facts.specials[0];
      out[lang] = {
        headline: good ? (lang === 'mr' ? 'सुखद आठवडा' : 'A supportive week')
          : (lang === 'mr' ? 'संयमाचा आठवडा' : 'A week for patience'),
        overall: lang === 'mr'
          ? `सक्रिय कामासाठी योग्य दिवस: ${facts.favourableDays.map((d) => WEEKDAY_MR[d]).join(', ')}. विश्रांतीसाठी: ${facts.challengingDays.map((d) => WEEKDAY_MR[d]).join(', ')}.${sp ? ` ${WEEKDAY_MR[sp.weekday]}: ${sp.nameMr}.` : ''}`
          : `Better for active work: ${facts.favourableDays.join(', ')}. Better for rest: ${facts.challengingDays.join(', ')}.${sp ? ` ${sp.weekday}: ${sp.name}.` : ''}`,
        ...POOL[good ? 'favourable' : 'challenging'][lang],
        luckyColour: COLOURS[lang][facts.days[0].weekday],
        luckyNumber,
      };
    }
    return out;
  },
};
