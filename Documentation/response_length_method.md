# Response-length estimation

Response-body length was estimated from the Arabic text layer of Appendix 4 in the
submitted anonymised PDF. The Arabic glyphs are stored as Arabic Presentation Forms
(U+FE70–U+FEFF), so the script counts whitespace-delimited tokens containing at least
one Arabic character. Lines identified as source lists (containing WHO, UNICEF, UNFPA,
UNESCO, "المصدر", "المراجع", or a URL) were excluded from the body count. This is an
approximate count, not a formal morphological tokenisation. The script does not modify
the source PDF.

Outputs: `outputs/results/response_length_estimates.csv` and
`outputs/results/response_length_summary.csv`.
