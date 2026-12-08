#!/usr/bin/env python3
"""Lists Marathi strings for a native-speaker review.

  python3 scripts/marathi-review.py [BASE_COMMIT]   # default: strings added or changed since M41

Writes docs/MARATHI_REVIEW.md: key, English, Marathi, and a blank column for the reviewer.
Strings the owner wrote are not listed; only those new or changed since BASE_COMMIT.
"""
import json
import subprocess
import sys

BASE = sys.argv[1] if len(sys.argv) > 1 else "5623626"  # M41, the last commit before the M42 UI strings


def load_old(path):
    try:
        return json.loads(subprocess.check_output(["git", "show", f"{BASE}:{path}"], text=True))
    except subprocess.CalledProcessError:
        return {}


en_old = load_old("app/lib/l10n/app_en.arb")
mr_old = load_old("app/lib/l10n/app_mr.arb")
en = json.load(open("app/lib/l10n/app_en.arb"))
mr = json.load(open("app/lib/l10n/app_mr.arb"))

rows = []
for k, v in mr.items():
    if k.startswith("@") or k == "@@locale":
        continue
    if mr_old.get(k) != v or en_old.get(k) != en.get(k):
        rows.append((k, en.get(k, ""), v, "new" if k not in mr_old else "changed"))

esc = lambda s: s.replace("|", "\\|").replace("\n", " ")
out = [
    "# Marathi wording review",
    "",
    f"Strings added or changed since commit `{BASE}`: **{len(rows)}**. They were written by an AI assistant,",
    "not a native speaker. Please check meaning, tone (polite, simple everyday Marathi), spelling, and that",
    "placeholders such as `{rashi}` or `{date}` stay unchanged. Write corrections in the last column and send",
    "the file back; the developer applies them in `app/lib/l10n/app_mr.arb`.",
    "",
    "| Key | English | Marathi | Correction / OK? |",
    "|---|---|---|---|",
]
for k, e, m, status in rows:
    out.append(f"| `{k}` | {esc(e)} | {esc(m)} |  |")
out.append("")
open("docs/MARATHI_REVIEW.md", "w", encoding="utf-8").write("\n".join(out))
print(f"wrote docs/MARATHI_REVIEW.md with {len(rows)} strings")
