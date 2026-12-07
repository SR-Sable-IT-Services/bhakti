import { LOCATIONS } from '../shared/panchang/panchang.mjs';

/** Cities to render audio for. Cities with identical text share one audio file. */
export const locations = LOCATIONS.map((l) => l.key);
