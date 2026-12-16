# References

Formulas and constants cited by parameter comments in `src/` and `tests/`, verified against the source document itself (not from memory), so later work can reuse them instead of re-fetching.

## ITU-R P.525-5 — "Calculation of free-space attenuation"

Source: https://www.itu.int/dms_pubrec/itu-r/rec/p/R-REC-P.525-5-202411-I!!PDF-E.pdf (fetched and extracted with `pdftotext`, 2026-12-16).

Eq. (6), free-space basic transmission loss:

```
Lbf = 32.4 + 20*log10(f) + 20*log10(d)   dB
```

where `f` is frequency in MHz and `d` is distance in km.

Used in `tests/test_fspl.m`, `testReferenceValue`.
