import { itemId } from './store.mjs';
import { validateItem } from './validate.mjs';

const now = () => new Date().toISOString();

function need(reviewer) {
  if (typeof reviewer !== 'string' || reviewer.trim() === '') throw new Error('reviewer name is required');
}

async function withItem(store, monthDay, id, fn) {
  const day = await store.load(monthDay);
  const item = day.items.find((i) => i.id === id);
  if (!item) throw new RangeError(`no item ${id} on ${monthDay}`);
  fn(item, day);
  await store.save(day);
  return item;
}

export async function approveItem(store, { monthDay, id, reviewer }) {
  need(reviewer);
  return withItem(store, monthDay, id, (item, day) => {
    const errors = validateItem(item);
    if (errors.length) throw new Error(`cannot approve: ${errors.join('; ')}`);
    item.status = 'approved';
    item.reviewedBy = reviewer;
    item.reviewedAt = now();
    day.history.push({ at: item.reviewedAt, by: reviewer, action: 'approve', id });
  });
}

export async function rejectItem(store, { monthDay, id, reviewer }) {
  need(reviewer);
  return withItem(store, monthDay, id, (item, day) => {
    item.status = 'rejected';
    item.reviewedBy = reviewer;
    item.reviewedAt = now();
    day.history.push({ at: item.reviewedAt, by: reviewer, action: 'reject', id });
  });
}

/** Editing returns the item to `pending` (and re-ids it, since the id covers the text). */
export async function editItem(store, { monthDay, id, text, year, kind, reviewer }) {
  need(reviewer);
  return withItem(store, monthDay, id, (item, day) => {
    if (text) item.text = text;
    if (year !== undefined) item.year = year;
    if (kind) item.kind = kind;
    item.status = 'pending';
    item.reviewedBy = null;
    item.reviewedAt = null;
    item.edited = true;
    day.history.push({ at: now(), by: reviewer, action: 'edit', id });
    // Keep the id stable for the UI; origin+edited marks it as changed content.
    item.id = id;
  });
}

export { itemId };
