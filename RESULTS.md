Calculated, not yet tested outdoors

**The legal power limit and the duty cycle limit come from the law and the ERC 2026 rules, and the 2027 rules are not out yet.**

**Yes: all required jobs work at 100 m along the ground.**

| Job | Direction | Required | Works | Margin | Duty cycle | Reason |
|---|---|---|---|---|---|---|
| Driving and stop | station to rover | yes | yes | 70.8 dB | 8.2% |  |
| Status | rover to station | yes | yes | 70.8 dB | 2.0% |  |
| Science numbers | rover to station | yes | yes | 70.8 dB | 2.6% |  |
| Science photo | rover to station | not known yet | no | 70.8 dB | 264.7% | The photo should reach the station within 60 s, but next to the required jobs of the rover it takes about 49 minutes. |
| Video | rover to station | no, for comparison | no | 70.8 dB | 99280.0% | LoRa is far too slow for video, so the video needs another radio. |

Duty cycle of the required jobs sent from the station: 8.2%; from the rover: 4.6%; at most 10% is allowed for each end. Largest driving message that still fits at 2 messages per second: 15 bytes. The answer depends most on these assumed numbers: the distance of 100 m, the required margin of 20 dB, the driving message size of 10 bytes and the driving message rate of 2 messages per second. The table of assumed numbers below lists all of them.

Station: Heltec WiFi LoRa 32 V3, rover: Heltec WiFi LoRa 32 V3. Both are examples, not the final choice.

# Link budget results

## Driving commands, station to rover

| Line | Value | Unit |
|---|---|---|
| Transmit power, station (weak board) | 20.0 | dBm |
| Antenna gain, station | 2.0 | dBi |
| Cable loss, station | 1.0 | dB |
| Free-space path loss | 71.2 | dB |
| Antenna gain, rover | 0.0 | dBi |
| Cable loss, rover | 1.0 | dB |
| Received power | -51.2 | dBm |
| Receiver sensitivity, rover | -122.0 | dBm |
| Margin | 70.8 | dB |
| Radiated power (EIRP), strong board | 23.00 | dBm |
| Legal power limit (EIRP) | 29.15 | dBm |
| Team power limit (EIRP, 2 dB safety reserve) | 27.15 | dBm |
| Room left (team power limit minus EIRP) | 4.15 | dB |

## Jobs from the rover, rover to station

| Line | Value | Unit |
|---|---|---|
| Transmit power, rover (weak board) | 20.0 | dBm |
| Antenna gain, rover | 0.0 | dBi |
| Cable loss, rover | 1.0 | dB |
| Free-space path loss | 71.2 | dB |
| Antenna gain, station | 2.0 | dBi |
| Cable loss, station | 1.0 | dB |
| Received power | -51.2 | dBm |
| Receiver sensitivity, station | -122.0 | dBm |
| Margin | 70.8 | dB |
| Radiated power (EIRP), strong board | 21.00 | dBm |
| Legal power limit (EIRP) | 29.15 | dBm |
| Team power limit (EIRP, 2 dB safety reserve) | 27.15 | dBm |
| Room left (team power limit minus EIRP) | 6.15 | dB |

## Input numbers

### assumed

| Input | Value | Unit | Source | Why |
|---|---|---|---|---|
| link.ground_distance_m | 100 | m | COM team link budget spec, GitHub issue 12 | Distance along the ground between the station and the rover that the link must work over. |
| link.frequency_hz | 869525000 | Hz | COM team choice; inside the 867-870 MHz range of Heltec WiFi LoRa 32 V3 datasheet (HTIT-WB32LA V3.2; page footers say Rev 1.1, its version table lists V1.2 of 2025-08-03), Table 3.5.1, and inside the 869.4-869.65 MHz of band 54 of Commission Implementing Decision (EU) 2025/105, Annex (see docs/references.md) | A frequency in the European 868 MHz range that the example board supports and that the law allows (band 54); the choice itself is ours. |
| link.required_margin_db | 20 | dB | COM team link budget spec, GitHub issue 12 | Leaves room for losses that this calculation does not include, such as short drops. |
| link.safety_reserve_db | 2 | dB | COM team assumption, GitHub issue 18 | Covers errors in the antenna gain and the cable loss. |
| station_lora.spreading_factor | 7 | (no unit) | COM team link budget spec, GitHub issue 12 | A low spreading factor keeps the sending time short; every step up roughly doubles it. |
| station_lora.bandwidth_hz | 125000 | Hz | COM team link budget spec, GitHub issue 12; Heltec WiFi LoRa 32 V3 datasheet (HTIT-WB32LA V3.2), Table 3.5.2 gives the sensitivity at 125 kHz | The channel width at which the example board's sensitivity is given. |
| station_lora.coding_rate_index | 1 | (no unit; 1 = 4/5, 2 = 4/6, 3 = 4/7, 4 = 4/8) | COM team link budget spec, GitHub issue 12; CR numbering from Semtech SX1261/2 datasheet Rev 1.2, section 6.1.4 | Coding rate 4/5 adds the least error correction and so the shortest sending time. |
| station_lora.preamble_symbols | 8 | symbols | COM team link budget spec, GitHub issue 12 | A short preamble keeps the sending time down; the formula adds 4.25 symbols to it. |
| rover_lora.spreading_factor | 7 | (no unit) | COM team link budget spec, GitHub issue 12 | A low spreading factor keeps the sending time short; every step up roughly doubles it. |
| rover_lora.bandwidth_hz | 125000 | Hz | COM team link budget spec, GitHub issue 12; Heltec WiFi LoRa 32 V3 datasheet (HTIT-WB32LA V3.2), Table 3.5.2 gives the sensitivity at 125 kHz | The channel width at which the example board's sensitivity is given. |
| rover_lora.coding_rate_index | 1 | (no unit; 1 = 4/5, 2 = 4/6, 3 = 4/7, 4 = 4/8) | COM team link budget spec, GitHub issue 12; CR numbering from Semtech SX1261/2 datasheet Rev 1.2, section 6.1.4 | Coding rate 4/5 adds the least error correction and so the shortest sending time. |
| rover_lora.preamble_symbols | 8 | symbols | COM team link budget spec, GitHub issue 12 | A short preamble keeps the sending time down; the formula adds 4.25 symbols to it. |
| driving.message_bytes | 10 | bytes | COM team link budget spec, GitHub issue 12 | Size of one driving or stop message sent to the rover. |
| driving.messages_per_s | 2 | messages per second | COM team link budget spec, GitHub issue 12 | The rover gets a driving or stop message twice a second. |
| status.message_bytes | 50 | bytes | COM team link budget spec, GitHub issue 12 | Size of one status message the rover sends to the station. |
| status.messages_per_s | 0.2 | messages per second | COM team link budget spec, GitHub issue 12 | The rover sends a status message every 5 seconds. |
| science_numbers.total_bytes | 1000 | bytes | COM team link budget spec, GitHub issue 12 | Amount of science numbers the rover sends in one go; 1 kB is 1000 bytes. |
| science_numbers.within_s | 60 | s | COM team link budget spec, GitHub issue 12 | The science numbers must reach the station within a minute. |
| science_numbers.piece_bytes | 200 | bytes | COM team link budget spec, GitHub issue 12 | Science data is sent in pieces so that one piece fits between two driving messages. |
| science_photo.total_bytes | 100000 | bytes | COM team link budget spec, GitHub issue 12 | Size of one science photo; 100 kB is 100000 bytes. Whether science needs photos is not known yet. |
| science_photo.within_s | 60 | s | COM team link budget spec, GitHub issue 12 | The photo should reach the station within a minute. |
| science_photo.piece_bytes | 200 | bytes | COM team link budget spec, GitHub issue 12 | Photo data is sent in the same 200-byte pieces as the science numbers. |
| video.bits_per_s | 5000000 | bit/s | COM team link budget spec, GitHub issue 12 | A video stream of 5 Mbit/s, kept for comparison; video is not a required job. |
| video.piece_bytes | 200 | bytes | COM team assumption; the link budget spec gives no message size for video | Video is sent in the same 200-byte pieces as the photo. |
| station.board | Heltec WiFi LoRa 32 V3 | (text) | Heltec WiFi LoRa 32 V3 datasheet (HTIT-WB32LA V3.2); COM team link budget spec, GitHub issue 12 | An example board; the team has not chosen one yet. |
| station.antenna_gain_dbi | 2 | dBi | COM team assumption; no station antenna chosen yet | A small gain is assumed until the station antenna is chosen. |
| station.cable_loss_db | 1 | dB | COM team assumption; station not built yet | Placeholder for cable and connector loss until the station is built. |
| station.antenna_height_m | 2 | m | COM team assumption; no mast chosen yet | Station antenna on a mast above the ground. |
| rover.board | Heltec WiFi LoRa 32 V3 | (text) | Heltec WiFi LoRa 32 V3 datasheet (HTIT-WB32LA V3.2); COM team link budget spec, GitHub issue 12 | An example board; the team has not chosen one yet. |
| rover.antenna_gain_dbi | 0 | dBi | COM team assumption; no rover antenna chosen yet | A simple antenna with no gain is assumed until the rover antenna is chosen. |
| rover.cable_loss_db | 1 | dB | COM team assumption; rover not built yet | Placeholder for cable and connector loss until the rover is built. |
| rover.antenna_height_m | 1 | m | COM team assumption; rover antenna mounting not chosen yet | Rover antenna about one metre above the ground. |

### rule

| Input | Value | Unit | Source | Why |
|---|---|---|---|---|
| link.duty_cycle_limit_ratio | 0.1 | ratio | Commission Implementing Decision (EU) 2025/105, Annex, band 54 (869.4-869.65 MHz): a duty cycle of at most 10 % applies as the alternative to spectrum access techniques; counted per transmitter over one hour. COM team link budget spec, GitHub issue 12. The competition's own duty cycle limit is not checked here | The legal duty cycle limit of the band, taken from the law and not measured; the stricter of the law and the competition rules would apply. |
| link.legal_power_limit_dbm | 29.15 | dBm | Commission Implementing Decision (EU) 2025/105, Annex, band 54: 500 mW e.r.p. (27.0 dBm); plus 2.15 dB from e.r.p. to EIRP, ITU-R BS.1195-1, eq. (6). ERC 2026 rules, section 5.2.1, sends ISM bands to European regulations and gives no number of its own (see docs/references.md) | The legal power limit of the band. When new competition rules give a stricter number, enter that one. |

### datasheet

| Input | Value | Unit | Source | Why |
|---|---|---|---|---|
| station.tx_power_dbm | 21 | dBm | Heltec WiFi LoRa 32 V3 datasheet (HTIT-WB32LA V3.2; page footers say Rev 1.1, its version table lists V1.2 of 2025-08-03), Table 3.5.1, band 867~870 MHz: 21 +/- 1 dBm |  |
| station.tx_power_tolerance_db | 1 | dB | Heltec WiFi LoRa 32 V3 datasheet (HTIT-WB32LA V3.2; page footers say Rev 1.1, its version table lists V1.2 of 2025-08-03), Table 3.5.1, band 867~870 MHz: 21 +/- 1 dBm |  |
| station.sensitivity_dbm | -122 | dBm | Heltec WiFi LoRa 32 V3 datasheet (HTIT-WB32LA V3.2; page footers say Rev 1.1, its version table lists V1.2 of 2025-08-03), Table 3.5.2, SF7, 125 kHz bandwidth: -122 dBm (the datasheet calls these typical values) |  |
| rover.tx_power_dbm | 21 | dBm | Heltec WiFi LoRa 32 V3 datasheet (HTIT-WB32LA V3.2; page footers say Rev 1.1, its version table lists V1.2 of 2025-08-03), Table 3.5.1, band 867~870 MHz: 21 +/- 1 dBm |  |
| rover.tx_power_tolerance_db | 1 | dB | Heltec WiFi LoRa 32 V3 datasheet (HTIT-WB32LA V3.2; page footers say Rev 1.1, its version table lists V1.2 of 2025-08-03), Table 3.5.1, band 867~870 MHz: 21 +/- 1 dBm |  |
| rover.sensitivity_dbm | -122 | dBm | Heltec WiFi LoRa 32 V3 datasheet (HTIT-WB32LA V3.2; page footers say Rev 1.1, its version table lists V1.2 of 2025-08-03), Table 3.5.2, SF7, 125 kHz bandwidth: -122 dBm (the datasheet calls these typical values) |  |

## Safety reserves

The answer keeps these reserves, so it depends on their sizes. We chose the first two sizes ourselves, and the tolerance comes from the datasheet.

| Reserve | Size | Guards against | If it is lowered |
|---|---|---|---|
| Required margin | 20 dB | Losses that are not calculated, such as short drops. | A job gets a yes with a weaker signal, so the link can fail where this page says yes. |
| Safety reserve under the legal power limit | 2 dB | Errors in the antenna gain and the cable loss. | An end may send a higher EIRP, so such an error can take it over the legal power limit. |
| Transmit power tolerance | station 1 dB, rover 1 dB | A board that sends more or less than its set power: the margin is calculated with a weak board, and the check against the team power limit uses a strong board. | The margin looks better than a weak board gives, and a strong board can go over the team power limit. |

The legal power limit (29.15 dBm EIRP) and the 10% duty cycle limit are not safety reserves and cannot be relaxed.

## Left out

This page answers one question: do the required jobs (driving and stop, status and science numbers) work at the distance above, in an open field. It does not answer the following.

- Not calculated: the hill, short drops (fading), uneven ground and other teams' radios.
- The radio software that decides what is sent when.
- Slower LoRa settings are left out: at SF8, driving alone already breaks the 10% duty cycle limit.
- Added by later tickets: ground reflection, extra loss and the margin plot from 1 to 200 m.
