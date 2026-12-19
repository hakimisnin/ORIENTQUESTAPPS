"""Builds assets/data/questions.json from the nine "QUESTION TOPIC" PDFs.

Usage (needs poppler's pdftotext and pdfimages, plus Pillow):
    python3 tool/build_questions.py "lib/QUESTIONS UNTUK GAME ORIENTALIS pdf"

Level 1 = Topic 1, 2 = Topic 2, 3 = Topics 3-5, 4 = Topics 6-8, 5 = Topics 9-10,
6 = Topic 11, 7 = Topic 12, 8 = Topic 13, 9 = Topics 14-15.
Picture-question images are saved as assets/images/pic_l<level>_q<n>.jpg.
"""
import re, json, sys, subprocess

import os
PDF_DIR = sys.argv[1] if len(sys.argv) > 1 else "lib/QUESTIONS UNTUK GAME ORIENTALIS pdf"
SRC = os.path.join(PDF_DIR, "QUESTION TOPIC {}.pdf")
LEVELS = [  # level, file tag, units
    (1, "1", [1]), (2, "2", [2]), (3, "3-5", [3, 4, 5]), (4, "6-8", [6, 7, 8]),
    (5, "9-10", [9, 10]), (6, "11", [11]), (7, "12", [12]), (8, "13", [13]),
    (9, "14-15", [14, 15]),
]
TYPE_MAP = [
    (r"direct", "Direct Question"), (r"fill", "Fill in the Blank"),
    (r"year|chrono", "Years"), (r"^name|name q", "Name"),
    (r"choice", "Question Choices"), (r"yes", "Yes or No"),
    (r"true", "True or Wrong"), (r"kbat", "KBAT"), (r"picture", "Picture"),
]

def norm_type(s):
    s = s.strip().lower()
    for pat, t in TYPE_MAP:
        if re.search(pat, s):
            return t
    return None

HEADING = re.compile(
    r"^(?:(?:Part|Section)\s+[A-Z]\s*:\s*)?(Direct Questions?|Fill in the Blanks?(?: Questions)?|Years.*|Name(?: Questions)?|"
    r"Question Choices.*|Yes or No(?: Questions)?|True or Wrong(?: Questions)?|KBAT.*|Picture(?: Questions?)?)\s*(\(.*\))?\s*$")

def text_of(tag):
    return subprocess.run(["pdftotext", "-layout", SRC.format(tag), "-"],
                          capture_output=True, text=True).stdout

def clean(s):
    s = s.replace("\u00ad", "")
    s = re.sub(r"\s+", " ", s).strip()
    return s.strip("* ").strip()

def parse(level, tag, units):
    raw = text_of(tag)
    lines = raw.replace("\f", "").split("\n")
    # split answer key
    key_at = next((i for i, l in enumerate(lines) if re.match(r"^\s*Answer Key", l)), None)
    body = lines[:key_at] if key_at is not None else lines
    keylines = lines[key_at:] if key_at is not None else []

    questions = []
    cur = None
    cur_type = None
    pending_caption = []
    expected = 1
    header_done = False
    for l in body:
        st = l.strip()
        if not st:
            continue
        if re.match(r"^Page \d+ of \d+$", st):
            continue
        if st.startswith("QNR 2043") and header_done:
            continue
        lead = len(l) - len(l.lstrip(" "))
        m = HEADING.match(st.strip("*"))
        if m and len(st) < 100:
            header_done = True
            cur_type = norm_type(m.group(1))
            if cur:
                questions.append(cur); cur = None
            continue
        if not header_done:
            continue
        qm = re.match(r"^\*?Q?(\d+)\.\s+(.*)$", st)
        if qm and int(qm.group(1)) == expected and lead < 10:
            if cur:
                questions.append(cur)
            cur = {"n": expected, "type": cur_type, "lines": [qm.group(2)],
                   "caption": " ".join(pending_caption) or None}
            pending_caption = []
            expected += 1
            continue
        if lead >= 15 and not st.startswith(("•", "A.", "B.", "C.", "D.")):
            # centred caption (picture questions)
            if cur and cur["type"] == "Picture" and not cur["caption"] and "below" in " ".join(cur["lines"]):
                cur["caption"] = st
            else:
                pending_caption.append(st)
            continue
        if cur:
            cur["lines"].append(st)
    if cur:
        questions.append(cur)

    # answer key
    keys = {}
    for l in keylines:
        km = re.match(r"^\s*Q?(\d+)\s{2,}(.+?)\s{2,}([A-D])\b\s*(.*)$", l)
        if km:
            keys[int(km.group(1))] = (km.group(2).strip(), km.group(3), km.group(4).strip())
    out = []
    for q in questions:
        # join lines, respecting roman-numeral items
        parts = []
        for ln in q["lines"]:
            ln = ln.strip("*").strip()
            ln = re.sub(r"^•\s*", "", ln)
            if re.match(r"^(i|ii|iii|iv|v)\.\s", ln):
                parts.append("\n" + ln)
            elif re.match(r"^[A-D]\.\s", ln):
                parts.append("\n@@" + ln)
            elif re.match(r"^Answer:", ln):
                parts.append("\n##" + ln)
            elif parts and parts[-1].endswith(("-", "–")):
                parts[-1] = parts[-1] + ln
            else:
                parts.append(" " + ln)
        blob = "".join(parts)
        ans_letter = None; note = None
        am = re.search(r"\n##Answer:\s*([A-D])\s*(?:\((.*)\))?", blob, re.S)
        if am:
            ans_letter = am.group(1)
            note = clean(am.group(2) or "") or None
            blob = blob[:am.start()]
        marks = re.findall(r"\n@@([A-D])\.\s", blob)
        if marks == ["A", "B", "C", "D"]:
            segs = re.split(r"\n@@[A-D]\.\s", blob)
            stem = segs[0]
            opts = [clean(o) for o in segs[1:]]
            stem_lines = [clean(x) for x in stem.split("\n")]
            stem = "\n".join(x for x in stem_lines if x)
            flat = None
        else:
            flat = blob.replace("\n@@", " ")
        # find options: last D, C, B, A markers
        def find_last(token, end):
            best = -1
            for mm in re.finditer(r"(?:(?<=\s)|^)" + token + r"\.\s", flat[:end]):
                best = mm.start()
            return best
        if flat is not None:
          d = find_last("D", len(flat)); c = find_last("C", d); b = find_last("B", c); a = find_last("A", b)
          if min(a, b, c, d) < 0:
            print("FAIL options", level, q["n"], flat[:200], file=sys.stderr); continue
          stem = flat[:a]
          opts = [flat[a+2:b], flat[b+2:c], flat[c+2:d], flat[d+2:]]
          opts = [clean(o) for o in opts]
          stem_lines = [clean(x) for x in stem.split("\n")]
          stem = "\n".join(x for x in stem_lines if x)
        typ = q["type"]
        if q["n"] in keys:
            kt, kl, kn = keys[q["n"]]
            typ = norm_type(kt) or typ
            if ans_letter and ans_letter != kl:
                print("KEY MISMATCH", level, q["n"], file=sys.stderr)
            ans_letter = ans_letter or kl
            note = note or (clean(kn) or None)
        if ans_letter is None:
            print("NO ANSWER", level, q["n"], file=sys.stderr); continue
        stem = re.sub(r"_{3,}", "__________", stem)
        out.append({
            "level": level, "n": q["n"], "type": typ, "question": stem,
            "options": opts, "answer": "ABCD".index(ans_letter), "note": note,
            "caption": q["caption"] if typ == "Picture" else None,
        })
    return out, keys

def main():
    import tempfile, glob
    from PIL import Image
    os.makedirs("assets/data", exist_ok=True)
    os.makedirs("assets/images", exist_ok=True)
    out = []
    for level, tag, units in LEVELS:
        qs, keys = parse(level, tag, units)
        print(f"Level {level} ({tag}): {len(qs)} questions", file=sys.stderr)
        with tempfile.TemporaryDirectory() as tmp:
            subprocess.run(["pdfimages", "-j", SRC.format(tag), os.path.join(tmp, "img")], check=True)
            imgs = sorted(f for f in glob.glob(os.path.join(tmp, "img-*")) if f.endswith(".jpg"))
            pics = [q for q in qs if q["type"] == "Picture"]
            for q in qs:
                item = {"id": f"L{level}-Q{q['n']}", "level": level, "unit": units[0], "n": q["n"],
                        "type": q["type"], "question": q["question"], "options": q["options"],
                        "answer": q["answer"]}
                if q["note"]:
                    item["note"] = q["note"]
                if q["type"] == "Picture":
                    idx = pics.index(q)
                    item["picture"] = q["caption"]
                    if idx < len(imgs):
                        name = f"pic_l{level}_q{q['n']}.jpg"
                        im = Image.open(imgs[idx]).convert("RGB")
                        im.thumbnail((900, 900))
                        im.save(os.path.join("assets/images", name), quality=84)
                        item["image"] = f"assets/images/{name}"
                out.append(item)
    with open("assets/data/questions.json", "w") as f:
        json.dump(out, f, ensure_ascii=False, indent=1)
    print(f"{len(out)} questions written", file=sys.stderr)


if __name__ == "__main__":
    main()
