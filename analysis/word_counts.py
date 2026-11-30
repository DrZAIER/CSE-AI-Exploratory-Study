#!/usr/bin/env python3
"""
Estimate response-body length from the Arabic text layer of Appendix 4.

The Arabic glyphs in the submitted PDF are stored as Arabic Presentation
Forms (U+FE70-U+FEFF). The text layer preserves word boundaries, so a
whitespace-delimited token containing at least one Arabic character is used
as an approximate word count. This is not a formal morphological tokeniser.

The script reads the original PDF without modifying it and writes:
  outputs/results/response_length_estimates.csv
  outputs/results/response_length_summary.csv
  documentation/response_length_method.md

Requires PyMuPDF (pymupdf).
"""
import csv, json, os, re, statistics
import pymupdf

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PDF = os.path.join(ROOT, "Manuscript_anonymous.pdf")
PAGES = [25, 26, 27, 28]  # 0-based PDF pages 26-29 (Appendix 4)


def is_arabic_token(t):
    return any(0x0600 <= ord(c) <= 0x06FF or 0xFE70 <= ord(c) <= 0xFEFF for c in t)


def main():
    if not os.path.exists(PDF):
        raise SystemExit(f"Source PDF not found: {PDF}")
    doc = pymupdf.open(PDF)
    current_q = None
    records = []
    for pno in PAGES:
        page = doc[pno]
        d = page.get_text("dict")
        lines = []
        for block in d["blocks"]:
            if block.get("type") != 0:
                continue
            for line in block["lines"]:
                text = "".join(span["text"] for span in line["spans"]).strip()
                if not text:
                    continue
                x0, y0, x1, y1 = line["bbox"]
                lines.append((y0, x0, text))
        lines.sort(key=lambda t: (round(t[0], 1), t[1]))
        for y0, x0, text in lines:
            if y0 > 800:
                continue
            m = re.match(r"Q(\d+)\s*:", text)
            if m and x0 < 300:
                current_q = int(m.group(1))
                continue
            if current_q is None:
                continue
            if x0 < 300:
                cond = "A"
            elif x0 > 300:
                cond = "B"
            else:
                continue
            records.append(dict(q=current_q, cond=cond, text=text))

    summary = {}
    for r in records:
        key = (r["q"], r["cond"])
        toks = re.findall(r"\S+", r["text"])
        n_arab = sum(1 for t in toks if is_arabic_token(t))
        is_source = bool(re.search(r"WHO|UNICEF|UNFPA|UNESCO|المصدر|المراجع|https?://|www\.|Source",
                                   r["text"], re.I))
        s = summary.setdefault(key, dict(q=r["q"], condition=r["cond"],
                                         total_arab_tokens=0, source_tokens=0, lines=0))
        s["total_arab_tokens"] += n_arab
        s["lines"] += 1
        if is_source:
            s["source_tokens"] += n_arab

    rows = []
    for key in sorted(summary):
        s = summary[key]
        rows.append(dict(
            question=f"Q{s['q']}", condition=s["condition"],
            total_arab_tokens=s["total_arab_tokens"],
            source_tokens=s["source_tokens"],
            body_tokens=s["total_arab_tokens"] - s["source_tokens"],
            extracted_lines=s["lines"],
        ))

    os.makedirs(os.path.join(ROOT, "outputs", "results"), exist_ok=True)
    out_path = os.path.join(ROOT, "outputs", "results", "response_length_estimates.csv")
    with open(out_path, "w", encoding="utf-8", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
        w.writeheader()
        w.writerows(rows)

    summary_rows = []
    for cond in ["A", "B"]:
        vals = [r["body_tokens"] for r in rows if r["condition"] == cond]
        summary_rows.append(dict(
            condition=cond, n=len(vals),
            median=statistics.median(vals), minimum=min(vals), maximum=max(vals),
            mean=round(statistics.mean(vals), 2),
        ))
    sum_path = os.path.join(ROOT, "outputs", "results", "response_length_summary.csv")
    with open(sum_path, "w", encoding="utf-8", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(summary_rows[0].keys()))
        w.writeheader()
        w.writerows(summary_rows)

    os.makedirs(os.path.join(ROOT, "documentation"), exist_ok=True)
    note = """# Response-length estimation

Response-body length was estimated from the Arabic text layer of Appendix 4 in the
submitted anonymised PDF. The Arabic glyphs are stored as Arabic Presentation Forms
(U+FE70–U+FEFF), so the script counts whitespace-delimited tokens containing at least
one Arabic character. Lines identified as source lists (containing WHO, UNICEF, UNFPA,
UNESCO, "المصدر", "المراجع", or a URL) were excluded from the body count. This is an
approximate count, not a formal morphological tokenisation. The script does not modify
the source PDF.

Outputs: `outputs/results/response_length_estimates.csv` and
`outputs/results/response_length_summary.csv`.
"""
    with open(os.path.join(ROOT, "documentation", "response_length_method.md"), "w", encoding="utf-8") as f:
        f.write(note)

    print(f"Wrote {out_path} and {sum_path}")
    for r in summary_rows:
        print(r)


if __name__ == "__main__":
    main()
