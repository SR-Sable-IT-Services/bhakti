// Minimal in-memory stand-in for the Firestore calls the stores use.
export class FakeFirestore {
  constructor() { this.cols = new Map(); }
  collection(name) {
    if (!this.cols.has(name)) this.cols.set(name, new Map());
    const docs = this.cols.get(name);
    const snap = (id) => ({ id, exists: docs.has(id), data: () => structuredClone(docs.get(id)) });
    return {
      doc: (id) => ({
        get: async () => snap(id),
        set: async (v) => {
          // Mirror Firestore: undefined is not allowed.
          JSON.stringify(v, (k, x) => { if (x === undefined) throw new Error(`undefined at ${k}`); return x; });
          docs.set(id, structuredClone(v));
        },
      }),
      where: (field, op, value) => ({
        get: async () => ({
          docs: [...docs.entries()].filter(([, d]) => op === '==' && d[field] === value).map(([id]) => snap(id)),
        }),
      }),
    };
  }
}
