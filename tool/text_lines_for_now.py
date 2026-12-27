import collections, csv, json, sys
rows = [json.loads(l) for l in open("out/text/other.jsonl")]
label = {r["path"]: r for r in csv.DictReader(open("testdata/labels.csv", encoding="utf-8"))}
def lines(r):
    return " / ".join(f"{l['text']}~{l['sure']:.2f}~{l['lang']}~{l['box'][3]-l['box'][1]:.3f}" for l in r["lines"])
spread = collections.defaultdict(collections.Counter)
for r in sorted(rows, key=lambda r: r["name"]):
    if "/other/" in r["name"]:
        print("OTHER", r["name"].split("/")[-1], lines(r))
        continue
    k = label[r["name"].split("/gallery/")[-1]]
    for l in r["lines"]:
        spread[k["language"] or k["kind"]][min(9, int(l["sure"] * 10)), l["lang"]] += 1
        if l["sure"] < 0.6 or not k["text"]:
            print("LOW", k["kind"], k["language"], l["text"], round(l["sure"], 2), l["lang"], round(l["box"][3]-l["box"][1], 3))
for k, v in spread.items():
    print("SPREAD", k, sorted(v.items()))
