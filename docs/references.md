# References

Formulas and constants cited by parameter comments in `src/` and `tests/`, verified against the source document itself (not from memory), so later work can reuse them instead of re-fetching.

## ITU-R P.525-5 — "Calculation of free-space attenuation"

Source: https://www.itu.int/dms_pubrec/itu-r/rec/p/R-REC-P.525-5-202411-I!!PDF-E.pdf (fetched and extracted with `pdftotext`, 2026-12-16).

Eq. (6), free-space basic transmission loss:

```
Lbf = 32.4 + 20*log10(f) + 20*log10(d)   dB
```

where `f` is frequency in MHz and `d` is distance in km.

Used in `tests/test_fspl.m`, `testReferenceValue`, and in `tests/test_link_budget.m` (`testMarginAtReferenceDistance`, `hand_received_dbm`), where 32.4 is used as printed and 32.45 is the exact value.

## Heltec WiFi LoRa 32 V3 datasheet — HTIT-WB32LA V3.2

Source: https://resource.heltec.cn/download/WiFi_LoRa_32_V3/datasheet/HTIT-WB32LA_V3.2.pdf (page footers say Rev 1.1, Sep 2022, while its version table lists V1.2 of 2025-08-03; fetched and extracted with `pdftotext`, 2026-12-17). The Heltec docs page https://docs.heltec.org/en/node/esp32/wifi_lora_32/index.html also lists "LoRa TX Power 21±1 dBm" for V3.

- Table 3.5.1, transmit power: 867~870 MHz band, maximum power 21 ± 1 dBm.
- Table 3.5.2, receiving sensitivity (the datasheet calls the values typical), 125 kHz bandwidth: SF12 -137 dBm, SF10 -129 dBm, SF7 -122 dBm.

The spec of issue #12 says -124 dBm at SF7; the datasheet says -122 dBm and `config/link_inputs.json` uses the datasheet value.

Used in `config/link_inputs.json`.

## Not opened

Commission Implementing Decision (EU) 2025/105, band 54 (868 MHz band, 500 mW e.r.p., 10% duty cycle): EUR-Lex returned no content to the fetch, so it is source missing. Nothing in the code or inputs cites it yet.
