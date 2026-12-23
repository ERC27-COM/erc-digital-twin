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

The spec of issue #12 first said -124 dBm at SF7. On 2026-12-18 it was changed to -122 dBm, the datasheet value, which `config/link_inputs.json` uses.

Used in `config/link_inputs.json`.

## Semtech SX1261/2 datasheet — DS.SX1261-2.W.APP, Rev. 1.2, June 2019

Source: https://cdn.sparkfun.com/assets/6/b/5/1/4/SX1262_datasheet.pdf (a copy of the Semtech datasheet; Semtech's own download link returned a web page, not the PDF. 111 pages; fetched, extracted with `pdftotext` and the equation page rendered as an image and read, 2026-12-17). The Heltec V3 uses the SX1262.

Section 6.1.4, LoRa time on air (page 41). The equations are images in the PDF:

```
ToA = 2^SF / BW * Nsymbol                       (BW in kHz gives ToA in ms)
Nsymbol = Npreamble + 4.25 + 8
          + ceil( max(8*PL + N_bit_CRC - 4*SF + 8 + N_symbol_header, 0) / (4*SF) ) * (CR + 4)
```

for SF7 to SF12 without low data rate optimization, where PL is the payload in bytes, N_bit_CRC = 16 if CRC is on and 0 if not, and N_symbol_header = 20 with explicit header and 0 with implicit. With low data rate optimization the divisor is 4*(SF - 2). SF5 and SF6 use 6.25 instead of 4.25 and no "+ 8" in the ceil. CR is 1, 2, 3 or 4 for coding rates 4/5, 4/6, 4/7 and 4/8. Section 6.1.1.4: low data rate optimization is usually recommended when the symbol time is 16.38 ms or more.

Table 13-68 (page 92), LoRa PayloadLength: 0x00 to 0xFF, so 0 to 255 bytes.

Used in `src/rf/sending_time_s.m`, `tests/test_link_budget.m` (`testSendingTimeMatchesTheLoraFormula`) and `tests/test_sending_time.m`.

## Commission Implementing Decision (EU) 2025/105

Source: https://publications.europa.eu/resource/celex/32025D0105, fetched with the headers `Accept: application/xhtml+xml` and `Accept-Language: eng` (the EUR-Lex pages themselves answered with an empty bot-check page; the Official Journal text is the same document; fetched 2026-12-17).

Annex, table of non-specific short-range devices, row 54: 869.4 - 869.65 MHz, 500 mW e.r.p., "Requirements on techniques to access spectrum and mitigate interference apply. Alternatively, a duty cycle <= 10 % applies." In force from 1 January 2020.

The Annex defines duty cycle as the sum of the "on" times of a single transmitter divided by the observation period, which is a continuous hour unless the annex says otherwise.

The 10% is therefore the duty cycle limit for a transmitter that does not use the spectrum access techniques. The decision does not say what happens if it does.

Used in `config/link_inputs.json` (`link.duty_cycle_limit_ratio`, `link.legal_power_limit_dbm`) and `tests/test_link_budget.m` (`testDrivingFitsJustUnderAndJustOverTheDutyCycleLimit`).

## ITU-R BS.1195-1 — "Transmitting antenna characteristics at VHF and UHF"

Source: https://www.itu.int/dms_pubrec/itu-r/rec/bs/R-REC-BS.1195-1-201301-I!!PDF-E.pdf (fetched and extracted with `pdftotext`, 2026-12-23).

Eq. (6), gain relative to a half-wave dipole: `Gd = Gi - 2.15` dB, where `Gi` is the gain relative to an isotropic antenna. So EIRP = e.r.p. + 2.15 dB.

Used in `config/link_inputs.json` (`link.legal_power_limit_dbm`). 500 mW is 26.99 dBm; issue #18 rounds it to 27.0 dBm, so the legal power limit is entered as 29.15 dBm, 0.01 dB above the exact value.

## ERC 2026 rules, Rev.3, section 5.2.1 "Accepted Frequencies"

The organisers' rules document (not stored in this repository; read with `pdftotext`, 2026-12-23). Under "ISM Bands" it allows ISM bands within European regulations and gives no power number for them.

Used in `config/link_inputs.json` (`link.legal_power_limit_dbm`).

## Not opened

Nothing is source missing at the moment.
