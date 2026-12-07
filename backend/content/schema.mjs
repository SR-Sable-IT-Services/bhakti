// Shape of one forecast and of what the model returns (both languages).
export const FIELDS = ['headline', 'overall', 'career', 'money', 'health', 'relations',
  'luckyColour', 'caution'];
export const LANGS = ['mr', 'en'];

// Max characters per field, enforced by validate.mjs (JSON-schema length
// keywords aren't supported by structured outputs, so the prompt asks and the
// validator checks).
export const MAX_LEN = { headline: 80, overall: 320, career: 180, money: 180,
  health: 180, relations: 180, luckyColour: 30, caution: 160 };

const langSchema = {
  type: 'object',
  properties: {
    headline: { type: 'string' },
    overall: { type: 'string' },
    career: { type: 'string' },
    money: { type: 'string' },
    health: { type: 'string' },
    relations: { type: 'string' },
    luckyColour: { type: 'string' },
    luckyNumber: { type: 'integer' },
    caution: { type: 'string' },
  },
  required: [...FIELDS, 'luckyNumber'],
  additionalProperties: false,
};

export const OUTPUT_SCHEMA = {
  type: 'object',
  properties: { mr: langSchema, en: langSchema },
  required: LANGS,
  additionalProperties: false,
};
