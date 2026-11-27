#!/usr/bin/env python3
"""Compile tools/content/questions_p*.txt into assets/data/questions.json.

Source line format (pipe separated, 8 fields):
  topic|page|stem|correct|wrong1|wrong2|wrong3|explanation
A leading '*' on the stem puts a question from Parts 1-3 into the values pool.
Every question in Part 4 is in the values pool.
The first option is always the correct one; the app shuffles at run time.
"""
import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / "tools" / "content"
OUT = ROOT / "assets" / "data" / "questions.json"

_TOPIC_FILE = json.loads((SRC / "topics.json").read_text(encoding="utf-8"))
TOPICS = {p: {t["id"] for t in _TOPIC_FILE["topics"] if t["part"] == p} for p in (1, 2, 3, 4)}


def main() -> int:
    out, errors, seen = [], [], set()
    for part in (1, 2, 3, 4):
        lines = (SRC / f"questions_p{part}.txt").read_text(encoding="utf-8").splitlines()
        n = 0
        for no, raw in enumerate(lines, 1):
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            f = line.split("|")
            where = f"p{part}:{no}"
            if len(f) != 8:
                errors.append(f"{where}: expected 8 fields, got {len(f)}")
                continue
            topic, page, stem, c, w1, w2, w3, why = [x.strip() for x in f]
            values = part == 4
            if stem.startswith("*"):
                values, stem = True, stem[1:].strip()
            if topic not in TOPICS[part]:
                errors.append(f"{where}: unknown topic {topic}")
            if not page.isdigit():
                errors.append(f"{where}: bad page")
            opts = [c, w1, w2, w3]
            if len({o.lower() for o in opts}) != 4 or not all(opts):
                errors.append(f"{where}: options must be 4 distinct non-empty")
            if stem.lower() in seen:
                errors.append(f"{where}: duplicate stem")
            seen.add(stem.lower())
            n += 1
            out.append({
                "id": f"p{part}q{n:03d}", "part": part, "topic": topic, "page": int(page),
                "q": stem, "o": opts, "why": why, "v": values,
            })
    pages = {}
    for q in out:
        pages.setdefault(q["topic"], q["page"])
    topic_part = {t: p for p, ts in TOPICS.items() for t in ts}
    n = 0
    for no, raw in enumerate((SRC / "questions_c.txt").read_text(encoding="utf-8").splitlines(), 1):
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        f = [x.strip() for x in line.split("|")]
        where = f"c:{no}"
        if len(f) != 8:
            errors.append(f"{where}: expected 8 fields, got {len(f)}")
            continue
        topic, page, stem, c, w1, w2, w3, why = f
        if topic not in topic_part:
            errors.append(f"{where}: unknown topic {topic}")
            continue
        opts = [c, w1, w2, w3]
        if len({o.lower() for o in opts}) != 4 or not all(opts):
            errors.append(f"{where}: options must be 4 distinct non-empty")
        if stem.lower() in seen:
            errors.append(f"{where}: duplicate stem")
        seen.add(stem.lower())
        n += 1
        part = topic_part[topic]
        out.append({
            "id": f"cq{n:03d}", "part": part, "topic": topic,
            "page": pages[topic] if page == "auto" else int(page),
            "q": stem, "o": opts, "why": why, "v": part == 4, "h": True,
        })
    if errors:
        print("\n".join(errors))
        return 1
    used = {q["topic"] for q in out}
    missing = set().union(*TOPICS.values()) - used
    if missing:
        print("topics without questions:", sorted(missing))
        return 1
    (ROOT / "assets" / "data" / "topics.json").write_text(json.dumps(_TOPIC_FILE, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    OUT.write_text(json.dumps(out, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    by_part = {p: sum(1 for q in out if q["part"] == p) for p in (1, 2, 3, 4)}
    print(f"{len(out)} questions {by_part}, values pool {sum(q['v'] for q in out)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
