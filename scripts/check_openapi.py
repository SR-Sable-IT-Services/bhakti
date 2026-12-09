#!/usr/bin/env python3
"""Checks a running backend against docs/api/openapi.yaml.

    python3 scripts/check_openapi.py http://localhost:8787

Every sampled response is validated against its schema, each card payload against its
typed payload schema, and error cases against the Error schema. Exits 1 on any violation.
Needs PyYAML and jsonschema.
"""
import copy
import itertools
import json
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

import jsonschema
import yaml

SPEC = yaml.safe_load((Path(__file__).parent.parent / "docs/api/openapi.yaml").read_text())
SCHEMAS = SPEC["components"]["schemas"]


def convert(node):
    """OpenAPI 3.0 schema -> JSON Schema (resolves $ref into #/$defs, handles nullable)."""
    if isinstance(node, list):
        return [convert(n) for n in node]
    if not isinstance(node, dict):
        return node
    out = {}
    for k, v in node.items():
        if k == "$ref":
            out["$ref"] = v.replace("#/components/schemas/", "#/$defs/")
        elif k in ("discriminator", "format", "example"):
            continue
        elif k == "nullable":
            continue
        else:
            out[k] = convert(v)
    if node.get("nullable") and "type" in out:
        out["type"] = [out["type"], "null"]
    return out


DEFS = {name: convert(s) for name, s in SCHEMAS.items()}


def validator(schema):
    return jsonschema.Draft202012Validator({"$defs": DEFS, **convert(schema)})


def response_schema(path):
    return SPEC["paths"][path]["get"]["responses"]["200"]["content"]["application/json"]["schema"]


PAYLOADS = {"panchang": "PanchangPayload", "rashi_prediction": "RashiPredictionPayload",
            "rashi_weekly": "RashiWeeklyPayload", "rashi_monthly": "RashiMonthlyPayload", "devotion": "DevotionPayload", "dinvishesh": "DinvisheshPayload"}
problems = []
checked = 0


def get(base, path, **q):
    url = f"{base}{path}?{urllib.parse.urlencode(q)}"
    try:
        with urllib.request.urlopen(url) as r:
            return r.status, json.load(r), r.headers
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read() or b"{}"), e.headers


def check(what, schema, doc):
    global checked
    checked += 1
    for err in validator(schema).iter_errors(doc):
        problems.append(f"{what}: {'/'.join(map(str, err.absolute_path))}: {err.message[:160]}")


def check_bundle(what, b):
    check(what, {"$ref": "#/components/schemas/DailyBundle"}, b)
    for c in b.get("cards", []) if isinstance(b, dict) else []:
        name = PAYLOADS.get(c.get("type"))
        if name and isinstance(c.get("payload"), dict):
            check(f"{what} [{c['type']}]", {"$ref": f"#/components/schemas/{name}"}, c["payload"])


def main(base):
    rashis = SCHEMAS["RashiKey"]["enum"]
    cities = SCHEMAS["LocationKey"]["enum"]
    # Every city once, every rashi once, both languages.
    for i, (city, lang) in enumerate(itertools.product(cities, ["mr", "en"])):
        rashi = rashis[i % 12]
        for date in ("2026-03-03", "2026-12-08"):
            st, doc, _ = get(base, "/v1/bundle", date=date, rashi=rashi, lang=lang, location=city)
            what = f"bundle {date} {rashi} {lang} {city}"
            if st != 200:
                problems.append(f"{what}: HTTP {st}")
            else:
                check_bundle(what, doc)
    for rashi in rashis:
        st, doc, _ = get(base, "/v1/bundles", date="2026-12-07", days=14, rashi=rashi, lang="mr", location="pune")
        if st != 200:
            problems.append(f"bundles {rashi}: HTTP {st}")
            continue
        check(f"bundles {rashi}", response_schema("/v1/bundles"), doc)
        for b in doc.get("bundles", []) if isinstance(doc, dict) else []:
            check_bundle(f"bundles {rashi} {b['date']}", b)
    for month in (f"2026-{m:02d}" for m in range(1, 13)):
        st, doc, _ = get(base, "/v1/calendar", month=month, lang="en", location="mumbai")
        if st != 200:
            problems.append(f"calendar {month}: HTTP {st}")
        else:
            check(f"calendar {month}", response_schema("/v1/calendar"), doc)
    for act in ("venture", "vehicle", "home", "education"):
        for lang in ("mr", "en"):
            st, doc, _ = get(base, "/v1/muhurat", date="2026-12-08", activity=act, days=30, lang=lang, location="pune")
            if st != 200:
                problems.append(f"muhurat {act} {lang}: HTTP {st}")
            else:
                check(f"muhurat {act} {lang}", response_schema("/v1/muhurat"), doc)
    for what, path, q in [
        ("bad activity", "/v1/muhurat", dict(date="2026-12-08", activity="zz")),
        ("bad date", "/v1/bundle", dict(date="x", rashi="karka")),
        ("bad rashi", "/v1/bundle", dict(date="2026-12-08", rashi="zz")),
        ("bad lang", "/v1/bundle", dict(date="2026-12-08", rashi="karka", lang="fr")),
        ("bad location", "/v1/bundle", dict(date="2026-12-08", rashi="karka", location="zz")),
        ("days too big", "/v1/bundles", dict(date="2026-12-08", rashi="karka", days=99)),
        ("bad month", "/v1/calendar", dict(month="2026-13")),
    ]:
        st, doc, _ = get(base, path, **q)
        if st != 400:
            problems.append(f"{what}: expected 400, got {st}")
        else:
            check(f"error {what}", {"$ref": "#/components/schemas/Error"}, doc)
    print(f"{checked} documents checked against openapi.yaml; {len(problems)} problem(s)")
    for p in problems[:40]:
        print(" -", p)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1].rstrip("/") if len(sys.argv) > 1 else "http://localhost:8787"))
