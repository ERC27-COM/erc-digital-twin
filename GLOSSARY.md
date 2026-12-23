# ERC Digital Twin

Simulation models of the ERC 2027 rover radio links and the competition drone, built by the COM team.

## Language

### Radio link

**Path loss**:
The power lost between the transmitting and receiving antennas, always given as a positive number in dB. A larger value means a weaker received signal.
_Avoid_: Attenuation, path gain, negative loss

**Free-space path loss (FSPL)**:
The **path loss** between two ideal isotropic antennas in empty space with nothing in between. It depends only on distance and frequency.
_Avoid_: Vaimennus (in English text), propagation loss

**Far field**:
The region where the distance between the antennas is much larger than the wavelength. **Free-space path loss** is valid only there.
_Avoid_: Far zone, Fraunhofer region

**Sensitivity**:
The weakest signal a receiver can still read at a given spreading factor and bandwidth, in dBm. A more negative number is better.
_Avoid_: Threshold, range

**Margin**:
How many dB the received signal is above the receiver's **sensitivity**.
_Avoid_: dB left, headroom

**Antenna gain**:
How much stronger an antenna is in its best direction than an antenna that spreads its signal equally in all directions, in dBi.
_Avoid_: Amplification

**Station**:
The team's fixed end of the radio link, with its own board and antenna.
_Avoid_: Base, ground station

**Job**:
One kind of data the radio link must carry in one direction, with its amount and how often it is sent.
_Avoid_: Task, data stream

**Required job**:
A **job** that must work for the answer at the top of the **results page** to be yes: driving and stop, status and science numbers. The science photo and the video are checked as if added to the required jobs of the rover, but they never change the answer for them.

**Duty cycle**:
The share of time a board is sending. The law limits it on some frequency bands.
_Avoid_: Sending limit, airtime

**Sending time**:
How long the board transmits to send one message, in seconds.
_Avoid_: Airtime, time on air

**Piece**:
One part of the data of a **job**, sent as a message of its own so that it is short enough to fit in the **gap between driving messages**. The last piece counts at the full piece size, which never gives a duty cycle that is too low.

**Gap between driving messages**:
The time from the end of one driving message to the start of the next: one divided by the driving message rate, minus the **sending time** of one driving message. The rover cannot listen while it sends, so each message from the rover must fit in this gap.

**Spreading factor (SF)**:
LoRa's speed setting. One step up roughly doubles the **sending time**, but the receiver can read a weaker signal.
_Avoid_: Speed, data rate

**Short drop**:
A brief loss of signal strength when the rover moves a little. Radio engineers call this fading.
_Avoid_: Noise

**Number label**:
How a number is known: assumed, datasheet, rule (from a law or from the competition rules), calculated or measured.
_Avoid_: Status, confidence

**Results page**:
The file `RESULTS.md`, where the team reads the answers of the calculations. A script writes it, and nobody edits it by hand.
_Avoid_: Report, output

**Input file**:
The file with all the numbers a calculation starts from, each with its unit, source and **number label**.
_Avoid_: Config, settings, parameters

**Board**:
The radio circuit board at one end of the link, such as the Heltec WiFi LoRa 32 V3. It sets that end's transmit power, sensitivity and LoRa settings.
_Avoid_: Radio, module, chip

**Radiated power (EIRP)**:
How strong the signal leaves the antenna in its best direction, given as the power an ideal antenna that sends equally in all directions would need for the same signal, in dBm. **EIRP** is the short form.
_Avoid_: Radiated power (on its own), transmit power, output power

**e.r.p.**:
The same as **EIRP**, but compared with a dipole antenna instead of an ideal one. For the same signal, e.r.p. is always 2.15 dB lower than EIRP. The law gives power limits in e.r.p.
_Avoid_: ERP

**Safety reserve**:
A margin the team chooses on top of a limit to cover errors in assumed numbers. Unlike the **legal power limit**, the team can change it.
_Avoid_: Buffer, headroom

**Legal power limit**:
The highest **EIRP** that the law or the competition rules allow, whichever is stricter. The team cannot change it.
_Avoid_: Legal limit, limit (on its own)

**Team power limit**:
The **legal power limit** minus the **safety reserve**. If an end would go above it, its power is lowered.
_Avoid_: Limit used

**Room left**:
How many dB the **EIRP** of an end is below the **team power limit**.
_Avoid_: Headroom

**Set power**:
The transmit power set on the **board**. A real board sends a little more or less.
_Avoid_: Nominal power

**Weak board**:
A **board** that sends as much below its **set power** as the datasheet tolerance allows. The **margin** is calculated with it.
_Avoid_: Bad end, weak end

**Strong board**:
A **board** that sends as much above its **set power** as the datasheet tolerance allows. The check against the **team power limit** uses it.
_Avoid_: Good end, strong end

**Transmit power**:
The power the **board** sends into the antenna cable, in dBm.
_Avoid_: Output power

**Transmit power tolerance**:
How much the **transmit power** of a real **board** can differ from its **set power**, up or down, in dB. It comes from the datasheet.

**Cable loss**:
The power lost in the cable and connectors at one end, as a positive number in dB.

**Received power**:
The power that reaches the receiving **board**, after the **antenna gain** and **cable loss** of that end, in dBm.

**Required margin**:
The smallest **margin** that gives a **job** a yes. The team chooses it.

**Duty cycle limit**:
The highest **duty cycle** the law or the competition rules allow for each end, whichever is stricter.
_Avoid_: Limit (on its own)
