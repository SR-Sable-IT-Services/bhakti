import { validateContent } from './validate.mjs';

const now = () => new Date().toISOString();

async function load(store, date, rashi) {
  const entry = await store.get(date, rashi);
  if (!entry) throw new RangeError(`no entry for ${date} ${rashi}`);
  return entry;
}

/** Reviewer edits the text. Any edit returns the entry to `draft`. */
export async function editEntry(store, { date, rashi, content, reviewer }) {
  requireReviewer(reviewer);
  const entry = await load(store, date, rashi);
  const { errors, warnings } = validateContent(content);
  entry.content = content;
  entry.errors = errors;
  entry.warnings = warnings;
  entry.status = 'draft';
  entry.reviewedBy = null;
  entry.reviewedAt = null;
  entry.history.push({ at: now(), by: reviewer, action: 'edit' });
  return store.put(entry);
}

/** Approve for publishing. Refuses while validation errors remain. */
export async function approveEntry(store, { date, rashi, reviewer }) {
  requireReviewer(reviewer);
  const entry = await load(store, date, rashi);
  const { errors, warnings } = validateContent(entry.content);
  entry.errors = errors;
  entry.warnings = warnings;
  if (errors.length > 0) {
    await store.put(entry);
    throw new Error(`cannot approve: ${errors.length} validation error(s)`);
  }
  entry.status = 'approved';
  entry.reviewedBy = reviewer;
  entry.reviewedAt = now();
  entry.history.push({ at: entry.reviewedAt, by: reviewer, action: 'approve' });
  return store.put(entry);
}

export async function rejectEntry(store, { date, rashi, reviewer, reason = '' }) {
  requireReviewer(reviewer);
  const entry = await load(store, date, rashi);
  entry.status = 'rejected';
  entry.reviewedBy = reviewer;
  entry.reviewedAt = now();
  entry.history.push({ at: entry.reviewedAt, by: reviewer, action: 'reject', reason });
  return store.put(entry);
}

function requireReviewer(reviewer) {
  if (typeof reviewer !== 'string' || reviewer.trim() === '') {
    throw new Error('reviewer name is required');
  }
}
