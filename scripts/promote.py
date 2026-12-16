#!/usr/bin/env python3
"""Promote TEST workflows to PROD copies.

Reads workflows/test/*.json and writes workflows/prod/*.json with:
  - new, stable workflow IDs (so importing PROD never overwrites TEST)
  - names [TEST] -> [PROD], and links between workflows pointing at the PROD copies
  - the PROD Google Sheet and Calendar instead of the TEST ones
  - webhook paths with a -prod suffix and new webhook IDs
  - every workflow switched off (active: false)
Run it again after any TEST change; the PROD IDs stay the same.
"""
import glob, hashlib, json, os, string, uuid

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SWAP = {  # TEST value -> PROD value
    "15_SyH5MKo3YFzW7geJHw_b9tCLpgyRfAOYAoP_8i0PE": "1qIgsPiyVHFZvMmEFj7F64-iz5cjFATQVWnWURZHeCuk",  # Google Sheet
    "4359b81fd01c982c7edcf3c94e8b55d49ef8100f5dd180c155905782a5d6ea39@group.calendar.google.com":
        "242b3c3be5e2e3b838bcf21b99f8eab4b1e3dea181a9312120ad028a87f30391@group.calendar.google.com",  # Calendar
    "[TEST]": "[PROD]",
}
DROP = ["shared", "activeVersionId", "activeVersion", "versionCounter", "versionMetadata",
        "triggerCount", "createdAt", "updatedAt", "tags"]
ALPHABET = string.ascii_letters + string.digits
NS = uuid.UUID("6f1c2a52-6b0e-4c1e-9a55-0b5e3f0c7d11")


def prod_id(test_id):
    n = int(hashlib.sha256((test_id + ":prod").encode()).hexdigest(), 16)
    return "".join(ALPHABET[(n >> (6 * i)) % 62] for i in range(16))


files = sorted(f for f in glob.glob(os.path.join(ROOT, "workflows/test/*.json")))
wfs = {}
for f in files:
    data = json.load(open(f))
    wfs[f] = data[0] if isinstance(data, list) else data

ids = {w["id"]: prod_id(w["id"]) for w in wfs.values()}
ids["ysqfya0cOBXkKRXK"] = prod_id("ysqfya0cOBXkKRXK")  # Error Alerts (also referenced in settings)

# Webhook paths: whatsapp -> whatsapp-prod, and fix links that point at them.
paths = {}
for w in wfs.values():
    for n in w["nodes"]:
        if n["type"] == "n8n-nodes-base.webhook":
            p = n["parameters"]["path"]
            if not p.endswith("-prod"):
                paths[p] = p + "-prod"

os.makedirs(os.path.join(ROOT, "workflows/prod"), exist_ok=True)
for f, w in wfs.items():
    for k in DROP:
        w.pop(k, None)
    w["active"] = False
    w["versionId"] = str(uuid.uuid5(NS, w["id"] + ":version"))
    for n in w["nodes"]:
        if n["type"] == "n8n-nodes-base.webhook":
            n["parameters"]["path"] = paths.get(n["parameters"]["path"], n["parameters"]["path"])
            if n.get("webhookId"):
                n["webhookId"] = str(uuid.uuid5(NS, n["webhookId"] + ":prod"))
    text = json.dumps(w, indent=2, ensure_ascii=False)
    for a, b in list(SWAP.items()) + list(ids.items()):
        text = text.replace(a, b)
    for a, b in paths.items():
        text = text.replace("/webhook/" + a, "/webhook/" + b)
    out = os.path.join(ROOT, "workflows/prod", os.path.basename(f))
    open(out, "w").write(text + "\n")
    print(f"{os.path.basename(f)}: {w['name'].replace('[TEST]', '[PROD]')} -> {ids[w['id']]}")

print("Webhook paths:", ", ".join(f"{a} -> {b}" for a, b in paths.items()))
print("Written to workflows/prod/ (all switched off)")
