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
