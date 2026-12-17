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
The weakest signal a receiver can still read at a given speed setting, in dBm. A more negative number is better.
_Avoid_: Threshold, range

**Margin**:
How many dB the received signal is above the receiver's **sensitivity**.
_Avoid_: dB left, headroom

**Antenna gain**:
How much stronger an antenna is in its best direction than an antenna that spreads its signal equally in all directions, in dBi.
_Avoid_: Amplification

**Station**:
The team's fixed end of the radio link, with its own radio and antenna.
_Avoid_: Base, ground station

**Job**:
One kind of data the radio link must carry in one direction, with its amount and how often it is sent.
_Avoid_: Task, data stream

**Duty cycle**:
The share of time a radio is sending. The law limits it on some frequency bands.
_Avoid_: Sending limit, airtime

**Sending time**:
How long the radio transmits to send one message, in seconds.
_Avoid_: Airtime, time on air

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
