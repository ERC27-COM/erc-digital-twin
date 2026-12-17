# erc-digital-twin

MATLAB/Simulink models for the European Rover Challenge (ERC) 2027: rover radio link budget and drone flight control.

Built by the ERC27-COM communications team (ASA x AROC).

## Overview

A digital twin of the rover radio links and the competition drone:

- **Radio link (A):** link budget, terrain effects and radio coverage of the Mars Yard.
- **Drone (B):** flight dynamics, control and vision-based landing in simulation.

## Status

Level 0: project setup. MATLAB project, folder structure and Git are in place.

The radio link budget for the jobs between the station and the rover (driving, status, science numbers, photo and video) is calculated but not yet tested outdoors. The drone models have not been started.

## How to run

1. Clone the repository.
2. Open `erc-digital-twin.prj` in MATLAB. The project adds the code folders to the path.
3. Run the tests: `runtests("tests")`

## Results

- [Radio link results](RESULTS.md): do the required jobs work over 100 m? Calculated, not yet tested outdoors. Written by `scripts/write_results.m` from `config/link_inputs.json`.
- Altitude controller: coming with level 1.

## Requirements

- MATLAB R2026a

Toolboxes needed by later levels:

- Simulink
- Control System Toolbox
- Simulink Control Design
- Stateflow
- Aerospace Blockset
- UAV Toolbox
- Navigation Toolbox
- Computer Vision Toolbox
- Antenna Toolbox
- MATLAB Coder

## Data policy

- Organiser material (rules, appendices, briefings, the Mars Yard 3D model and point coordinates) is **not** stored in this repository. Single numbers from the rules, such as a power limit, may be used when the source is cited.
- Local data goes into `data/`, which is excluded in `.gitignore`.
- Tests run without organiser data. Tests that need it are skipped when `data/` is missing.
- No personal data is stored in this repository.
