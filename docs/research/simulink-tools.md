# Simulink tools: can Claude Code build models on a Mac, and which add-ons are needed?

Research date: 2026-12-16. The current MathWorks release is R2026b. I used the archived R2026a doc pages (`/help/releases/R2026a/...`) wherever they exist. Pages marked "(R2026b page)" had no R2026a copy I could open.

## Answer

- **Yes, once Simulink is installed.** Claude Code can build, run and test Simulink models on this Mac. Simulink R2026a runs on Apple silicon: it is not on the R2026a "Products Not Available for macOS" list [11]. The 8 GB M3 meets the minimum RAM. 16 GB is recommended [11].
- **Recommended path: MATLAB scripts run with `matlab -batch`.** A build script creates the model with `new_system`, `add_block`, `Simulink.connectBlocks` or `add_line`, `set_param` and `save_system` [16][17]. Tests call `sim` and check logged signals with plain `matlab.unittest` [18]. Keep the script in git and treat the SLX as a generated file. MathWorks says SLX content "is subject to change" and tells you to use documented functions instead [20].
- **Optional: MathWorks' agent tools.** The MATLAB MCP Server has a macOS arm64 binary and is added with `claude mcp add` [1]. The Simulink Agentic Toolkit adds tools that read, edit, check and test Simulink models. It supports Claude Code and needs R2023a or later with Simulink [4][9]. First release 16 Apr 2026, latest 10 Dec 2026 [5]. Neither tool is labelled beta or GA. They help, but the project does not need them.
- **No agent-friendly text model format, no Python engine.** I found no text-based Simulink model format in R2025a–R2026a [20][21]. MATLAB Engine for Python in R2026a supports Python 3.9–3.13, not the Mac's 3.14 [22]. Skip it.
- **CI:** add `products: Simulink ...` (names use underscores) to setup-matlab v3 [24]. In public repos the actions license all products automatically, except transformation products such as MATLAB Coder and MATLAB Compiler [24]. MathWorks' own examples imply that Simulink runs on GitHub-hosted Linux, but no page says it outright [24][25]. Prove it with a small smoke test first.
- **Simple drone: Simulink only.** The PID Controller block is in the Simulink/Continuous library [31]. Optional: Simulink Control Design adds automatic tuning and linearization [31][33]. It requires Control System Toolbox, which provides `pidtune` [12][32].
- **Full drone: Simulink is enough** if we write the 6DOF equations ourselves (Integrator and MATLAB Function blocks). **Recommended optional add-on:** Aerospace Blockset, plus Aerospace Toolbox, which it requires. It provides the 6DOF (Euler Angles or Quaternion), Multirotor, Discrete Wind Gust Model and Dryden turbulence blocks [12][34][35][36][37]. Not needed: the UAV Toolbox Guidance Model, because its multirotor environment input is gravity only, with no wind [39]. Simscape Multibody is not needed either.
- **3D view: plain MATLAB graphics, no add-on.** Use `hgtransform`/`patch`, then `exportgraphics` for images and `VideoWriter` for video [43][45]. It is the simplest option that works on the Mac and from scripts. Optional: UAV Toolbox `plotTransforms` with its `multirotor.stl` mesh [49]. Avoid three options. Unreal-based Simulation 3D is not supported on Mac and recommends 32 GB RAM and 8 GB of video memory [53][54]. FlightGear is third-party and needs a high-performance graphics card [55]. Aero.Animation records video by capturing the screen [46].
- **Install on the Mac (a person does this, not the agent).** Install Simulink, and for the full drone Aerospace Toolbox and Aerospace Blockset. Optionally add Control System Toolbox and Simulink Control Design. Use the MathWorks installer [30] or `mpm`, which has a `maca64` build. For `mpm`, set `--destination` to the existing MATLAB folder [27][28]. A typical install takes 4–6 GB in total. MathWorks does not publish per-product sizes [11].

## Measured locally on the team's Mac (2026-12-16)

Apple M3, 8 GB RAM, macOS 15.3, MATLAB R2026a. Nothing was installed. The probe scripts are in [`simulink-tools/`](simulink-tools/).

- **Simulink is not installed.** `ver` lists only MATLAB 26.1 and Signal Processing Toolbox 26.1. `new_system` and `load_system` are undefined. `license('test', ...)` returns 1 for Simulink, Aerospace Blockset, Aerospace Toolbox, UAV Toolbox, Control System Toolbox, Simulink Control Design, Simulink 3D Animation, Simscape Multibody, Simulink Test and others, so the license covers them but none is installed. A made-up feature name returns 0, so the check is not always 1.
- **`matlab -batch` works from Claude Code's shell.** A trivial call returns in about 5 s.
- **A headless 3D view works with no add-on.** [`probe_3d_view.m`](simulink-tools/probe_3d_view.m) draws a 250 mm quadrotor with `hgtransform` and `patch` in an invisible figure, under `-batch` (`usejava('desktop')` is 0). `exportgraphics` wrote a PNG in 1–3 s. `VideoWriter` `'MPEG-4'` wrote a 90-frame, 1280×960 video in about 3 s. Graphics used WebGL on Metal (Apple M3). [`probe_frame45.png`](simulink-tools/probe_frame45.png) is frame 45, read back with `VideoReader`. The Mac is in dark mode, so figures come out dark unless the script calls `theme(f, 'light')`.
- **A plain-MATLAB fallback for the simple drone works.** [`probe_simple_drone.m`](simulink-tools/probe_simple_drone.m) is a vertical-only drone, using `ode45` and a PID on height. [`test_probe_simple_drone.m`](simulink-tools/test_probe_simple_drone.m) passed 2 of 2 under `runtests`: free fall matches z0 − g·t²/2 within 1e-6 m, and the drone holds 3 m within 0.05 m.
- **C compiler:** Xcode Command Line Tools are present (Apple clang 17.0.0), but `mex.getCompilerConfigurations('C','Selected')` returns empty. MATLAB has no C compiler selected.
- **Not present:** no MATLAB MCP server, no `mpm`, no MATLAB Engine for Python. Python is 3.14.

## A. Building, running and testing models

### A1. Programmatic Simulink API from `matlab -batch`

- **Mac support.** R2026a for Mac needs an M-series chip and runs on macOS 14, 15 and 26. RAM: 8 GB minimum, 16 GB recommended [11]. Simulink is not on the "Products Not Available for macOS" list [11]. The Apple silicon page lists only Simulink Desktop Real-Time among Simulink products as unavailable [13]. The Simulink requirements page lists Mac and adds that "Some features require the use of a C Compiler" [14].
- **What `-batch` does (R2026a).** It runs a statement "non-interactively". It exits with code 0 on success and a non-zero code otherwise [15]. It "Displays figure windows, unless combined with the `-noFigureWindows` or `-nodisplay` options" [15]. Code that opens dialog boxes needing input throws an error (R2026b page) [57].
- **Model-building API.** `load_system` loads a model "and does not open it in the Simulink Editor". You can edit in the Editor "only if you open the model" [16]. The same page covers `new_system`, `add_block`, `set_param`/`get_param`, `save_system`, `Simulink.BlockDiagram.arrangeSystem` and `Simulink.BlockDiagram.routeLine` [16]. `Simulink.connectBlocks` (since R2024b) wires blocks with "smart automatic line routing" [17]. Running `sim` on a `Simulink.SimulationInput` returns a `Simulink.SimulationOutput` that holds the logged data [18].
- **Documented limits.** No MathWorks page I found says "Simulink is supported in -batch". The limits I did find:
  - "When MATLAB is in no display mode, all Simulink printing functionality, including printing to a file, is turned off" [19]. Model diagram images for a report therefore need a session with a display.
  - Visualization blocks "do not update during simulation" when you run Rapid Accelerator simulations programmatically [18].
  - `open_system` and `hilite_system` work on an open model in the Editor [16]. Use `load_system` in scripts.
  - Scope windows in `-batch`: not documented (see Open questions).
- **Indirect evidence that headless Simulink works:**
  - The run-tests action "runs MATLAB and Simulink tests" and uses `-batch` from R2019a [25].
  - The Simulink Agentic Toolkit drives Simulink from agents [4].

### A2. MathWorks MCP servers and agent integrations

- **MATLAB MCP Server** [1][2]. The URL in the brief, `github.com/matlab/matlab-mcp-core-server`, now shows the `matlab/matlab-mcp-server` repo. The MATLAB Agentic Toolkit README still uses the old name for manual setup [8].
  - **Tools:** `detect_matlab_toolboxes`, `check_matlab_code`, `evaluate_matlab_code`, `run_matlab_file`, `run_matlab_test_file` [1]. The Agentic Toolkit also mentions desktop tools for R2025a and later [8].
  - **Binaries:** `matlab-mcp-server-macos-arm64`, and builds for macOS x64, Linux x64 and Windows x64 [1].
  - **Requirements:** MATLAB R2021a or later. The `existing` session mode needs R2023a or later [1].
  - **Add to Claude Code:** `claude mcp add --transport stdio matlab -- /fullpath/to/matlab-mcp-server-binary` [1]. The scopes are local, project (`.mcp.json`) and user. Claude Code asks before it uses a project-scope server [10].
  - **Display:** with `--matlab-display-mode=nodesktop`, GUI commands such as `open_system` still open windows [1].
  - **Status:** versions are v0.x, from v0.1.0 (2025-10-31) to v0.17.0 (2026-12-10). The dates come from the GitHub API, checked by the main session. No release is marked pre-release [2]. The README states no beta or GA status.
  - **Usage terms:** telemetry is on by default. MCP servers "must not be shared by multiple users" [1].
- **Simulink Agentic Toolkit** [3][4][5][6]. This is MathWorks' Simulink-specific package for AI agents.
  - **Requirements:** "MATLAB R2023a or later with Simulink". Simulink Test is optional and needed only for `model_test` [4].
  - **MCP tools:** `model_overview`, `model_read`, `model_edit`, `model_check`, `model_read_diagnostics`, `model_test` (Gherkin tests with automatic test harnesses), `model_query_params`, `model_resolve_params`, `model_scan` (regex search over the SLX on disk) [4].
  - **Skills:** 15 groups, including Simulink Modeling, Simulink Simulation, Control Systems, Aerospace and Verification/Test [4][6]. Some skills need other products. For example, `simulink-linearize-model` needs Simulink Control Design [6].
  - **Agents:** Claude Code, Copilot and Codex [4].
  - **Releases:** first SATK-v2026.04.16 (16 Apr 2026), latest SATK-2026.12.b (10 Dec 2026) [5]. No release is marked pre-release. The README has no platform list [4].
- **Agentic Toolkit Installer** [9]. One command-line tool installs the MATLAB MCP Server, the MATLAB Agentic Toolkit and the Simulink Agentic Toolkit.
  - **Platforms:** Windows x64, Linux x64, and macOS on Intel and Apple silicon (`agentic-toolkit-installer-macos-arm64`) [9].
  - **Usage:** `./agentic-toolkit-installer install`. It "install[s] required MATLAB toolboxes into detected MATLAB installations" [9].
  - **Claude Code setup:** it registers MCP servers at user scope only [9].
  - **Note:** this installs software, so a person must run it.
- **MATLAB Agentic Toolkit** [7][8]. Skills for MATLAB (testing, code review and more). Needs R2021a or later. The repo has a `.claude-plugin` folder, but the README does not describe it [8].
- **What I did not find:** a separate "Simulink MCP server" beyond the toolkit, or a text model format meant for agents.

### A3. Model file formats

- SLX is "a compressed package that conforms to the Open Packaging Conventions (OPC)". It stores model data "using Unicode UTF-8 in XML" [20]. MDL is still a supported save format [20].
- MathWorks discourages hand-editing. "The format of content within MDL and SLX files is subject to change". Use "documented functions such as `get_param`, `find_system`, and `Simulink.MDLInfo`" [20]. Register `.slx` as a binary file in third-party source control [20].
- **Diff tooling:** `visdiff` and the Comparison Tool.
  - R2026a adds PDF/A comparison reports, "not supported on Linux" [21].
  - R2026b (not our release) adds a `Result` property for comparisons at the Command Window, JSON data dictionaries and JSON comparison filters [21].
  - I read only part of the very long release notes [21]. In that part I found no text-based model file format in R2025a–R2026a.
- **Conclusion:** the reviewable source should be the MATLAB build script. The SLX is a build output.

### A4. Alternatives

- **MATLAB Engine for Python:** R2026a supports Python 3.9, 3.10, 3.11, 3.12 and 3.13. Python 3.14 is supported only from R2026b [22]. Public-project and batch licensing in CI "do not support external language interfaces, including MATLAB Engine APIs for Python" [24]. Not worth it here.
- **MATLAB MCP Server with `shareMATLABSession()`:** this keeps one live MATLAB session, which avoids the start-up cost of each `-batch` call [1][8]. It is the only other credible option I found.

### A5. Testing

- **Plain `matlab.unittest` is enough.** `sim` returns a `Simulink.SimulationOutput` with "all data logged from simulation" [18]. A normal `TestCase` can call `sim` and verify logged values. This combines documented features; MathWorks has no single page for it.
- **What Simulink Test adds:**
  - `sltest.TestCase` (since R2020b), with `simulate`, `loadSystem`, `verifySignalsMatch`, and harness runs through `createSimulationInput(..., WithHarness)` [23].
  - The Test Manager. Exporting its results from CI needs a Simulink Test license [25].
  - The project does not need it now. The license covers it if baseline signal comparison becomes useful.
- **CI runners.** `run-command@v3` already works. `run-tests@v3` adds JUnit XML, code coverage, Simulink Test results and model coverage. Model coverage needs Simulink Coverage [25][26]. Both actions use `-batch` [25][26].

### A6. CI with setup-matlab v3

- **`products` input:** a space-separated list, multi-word names with underscores. Example: `products: Simulink Simulink_Test` [24]. I checked these names in the R2026a mpm input file [29]: `Simulink`, `Aerospace_Blockset`, `Aerospace_Toolbox`, `Control_System_Toolbox`, `Simulink_Control_Design`, `UAV_Toolbox`, `Simulink_3D_Animation`, `Simscape`, `Simscape_Multibody`, `Simulink_Test`, `MATLAB_Test`, `Stateflow`, `Navigation_Toolbox`.
- **Licensing:** for public repos, the actions "automatically license all products for you, except for transformation products, such as MATLAB Coder and MATLAB Compiler" [24]. Private repos need a batch token in `MLM_LICENSE_TOKEN` [24].
- **Limits:** the README names no restricted products besides transformation products and external language interfaces [24]. It says nothing about Xvfb or a display [24].
- **Headless Simulink on `ubuntu-latest`:** implied by the README examples and by run-tests [24][25], but never stated. Graphics output on a runner with no display is not documented.

### A7. Installing Simulink into the existing R2026a

- **MathWorks installer:** rerun it and add products. "This procedure is exactly the same as when you installed your original products" (R2026b page) [30].
- **`mpm`:**
  - Download from `https://www.mathworks.com/mpm/maca64/mpm` [28]. Syntax: `mpm install --release=R2026a --destination=<MATLAB folder> --products=Simulink ...` [27].
  - For an existing installation, "specify the path to the folder where MATLAB is installed" [27]. The Mac example folder is `/Applications/MATLAB_RXXXX.app` [29].
  - Installing from a mounted DMG "is not supported" [27]. `mpm` is no longer available on Intel Macs. Apple silicon is still supported [29].
- **Add-On Explorer:** the install page mentions add-ons but gives no product-install steps [30]. I did not verify it as a route for products such as Simulink.
- **Disk:** R2026a Mac needs 3.7 GB for MATLAB only, 4–6 GB for a typical install and 17 GB for all products [11]. Per-product sizes are not documented. The ~31 GB free (measured locally) is enough.

## B. Add-ons

Required products for each add-on come from the R2026a product table [12]. For example, Aerospace Blockset needs Simulink and Aerospace Toolbox. Simulink Control Design needs Control System Toolbox. Simscape Multibody needs Simscape. UAV Toolbox and Simulink 3D Animation need only MATLAB.

| Piece | Required | Optional | Why | Source |
|---|---|---|---|---|
| Simple drone (vertical only, PID) | Simulink | Simulink Control Design (+ Control System Toolbox) | The PID Controller block is in Simulink/Continuous. Manual gains need no add-on. "Automatic tuning requires Simulink Control Design". `pidtune` (Control System Toolbox) tunes an LTI plant model. | [31][32][33][12] |
| Full drone (6DOF, wind gusts, +20 % mass) | Simulink | Aerospace Blockset (+ Aerospace Toolbox). Simulink Control Design for autotuning. | 6DOF Euler/Quaternion equations of motion; Multirotor block (X or + layout, since R2023a); Discrete Wind Gust Model (1-cosine, MIL-F-8785C); Dryden turbulence. Without them we write the equations in MATLAB Function blocks. | [34][35][36][37][41] |
| Full drone: not recommended | — | UAV Toolbox Guidance Model; Simscape Multibody | The Guidance Model is reduced-order, and its multirotor environment input is "Gravity only", so wind cannot be applied. Simscape Multibody adds CAD-based multibody modelling and 3D animation that a rigid quadrotor does not need. | [39][42] |
| 3D view | none (MATLAB graphics) | UAV Toolbox (`plotTransforms` with `multirotor.stl`) | Plot logged poses after the run, save with `exportgraphics` and `VideoWriter`. | [43][45][49] |

**MathWorks quadcopter reference examples (useful to read, too heavy to copy):**
- **Quadcopter Project** (`openProject('asbQuadcopter')`) uses Aerospace Blockset, Computer Vision Toolbox, Simulink 3D Animation, Signal Processing Toolbox, Optimization Toolbox and Simulink Control Design [38].
- **UAV Package Delivery** uses UAV Toolbox, Aerospace Blockset, Aerospace Toolbox, Control System Toolbox, Navigation Toolbox, Stateflow, Simulink and Simulink 3D Animation. Its multirotor plant comes in low-, mid- and high-fidelity versions. The page does not mention wind [40].
- **PID Autotuning for UAV Quadcopter** adds Simulink Control Design (Closed-Loop PID Autotuner, 8 cascaded loops) [41].

**Wind model notes:**
- The Discrete Wind Gust Model takes a gust amplitude for each axis. The default is [3.5 3.5 3.0] m/s [35].
- The Dryden block assumes "frozen turbulence": turbulence intensity "small relative to the aircraft's ground speed" [36]. That assumption is weak for a hovering drone. A 1-cosine gust, or our own gust profile, fits the 3 m/s gust requirement better.

### 3D view options

- **Plain MATLAB graphics (no add-on).** Runs on Mac.
  - `exportgraphics` writes PNG, PDF and SVG, plus animated GIF through `Append` [45].
  - `VideoWriter` `'MPEG-4'` is listed for "Windows 7 or later, or macOS 10.7 and later". Linux is not mentioned, so use `'Motion JPEG AVI'` or GIF in CI [43].
  - `getframe` image size depends on screen resolution. Hidden figures can be captured, but more slowly [44].
  - Headless: `-batch` shows figures unless you add `-noFigureWindows` or `-nodisplay` [15]. Export from invisible figures in `-batch` is not documented, but it worked on the team's Mac, as PNG and MPEG-4 (see "Measured locally"). Linux CI is still untested.
- **Aerospace Toolbox `Aero.Animation`.** Needs only Aerospace Toolbox [46]. It has `VideoRecord`/`VideoFileName` properties. The docs warn that a screen saver or virtual desktop can spoil the recording, so it captures from the screen and is not headless-safe [46]. Its MPEG-4 option says "Windows 7 systems only" [46].
- **Aerospace Blockset 6DOF Animation block.** In Animation/MATLAB-Based Animation, uses MATLAB graphics. No video recording is documented [47].
- **UAV Toolbox.** The UAV Animation block (UAV Toolbox/Utilities) opens a MATLAB figure with a multirotor mesh. No recording is documented [48]. `plotTransforms` returns axes, so `exportgraphics` should work on its output [49].
- **Simulink 3D Animation.** The product is available on Mac in R2026a (not on the unavailable list) [11]. But "3D simulation and visualization using Unreal Engine® is not currently supported on Mac" [50]. The legacy "Classic Virtual Reality World" (VRML) functions and blocks "will be removed in a future release" [52]. The product now centres on Unreal Engine [51].
- **Unreal "Simulation 3D" in Aerospace Blockset, UAV Toolbox and Simulink 3D Animation.**
  - "Mac platforms do not support co-simulation between Simulink and the Unreal Engine" [53][54][56].
  - Platforms: Windows 64-bit, or Linux on Debian 12 with Vulkan.
  - Recommended hardware: 32 GB RAM, 8 GB of video memory, and an NVIDIA GTX 960 or better on Linux. Uses Unreal Engine 5.4 and requires Simulink 3D Animation [53][54][56].
  - It cannot run on the 8 GB M3, and GitHub-hosted runners have no such GPU.
- **FlightGear (Aerospace Blockset).** A third-party simulator, v2.6 or later. Listed for Windows, Linux and Mac. Needs "a high-performance graphics card" and hardware-accelerated OpenGL [55]. Not suitable for headless CI.

## Open questions / could not verify

- No MathWorks page explicitly states that Simulink is supported in `-batch` or `-nodisplay` mode, or what happens to Scope windows there. The evidence is indirect [24][25].
- Whether `exportgraphics` and `VideoWriter` work on GitHub-hosted `ubuntu-latest` with no display. Not documented in [24][43][45]. Both work in `-batch` on the team's Mac (measured). Linux needs a CI smoke test.
- Whether MATLAB Function blocks need a C compiler (Xcode) on the Mac in Normal mode. [14] says only that "some features" need one. Xcode Command Line Tools are installed, but MATLAB has no C compiler selected (measured). Check this on the first model that uses a MATLAB Function block.
- Whether Add-On Explorer can install Simulink into this R2026a. The R2026b install page mentions only the installer [30]. I could not open an R2026a copy.
- macOS arm64 support of the Simulink Agentic Toolkit itself. Its README has no platform list [4]. The installer [9] and the MCP server [1] do list macOS arm64.
- Per-product disk sizes for Simulink and the toolboxes. Not published [11].
- I read only the first ~200,000 of ~955,000 characters of the Simulink release notes [21]. A later R2025a/R2025b item on file formats could have been missed.
- `-batch` dialog-box behaviour is quoted from the R2026b page of the same doc [57]. The R2026a copy [15] confirmed the other quotes but I did not check that line there.
- Simulink 3D Animation product page [50] lists "Windows, Linux" as platforms, which conflicts with the R2026a Mac PDF [11]. That PDF does not list it as unavailable on macOS. The Unreal parts are clearly not on Mac.

## Sources

All accessed 2026-12-16.

1. MATLAB MCP Server README — https://github.com/matlab/matlab-mcp-server (reached from https://github.com/matlab/matlab-mcp-core-server)
2. MATLAB MCP Server releases — https://github.com/matlab/matlab-mcp-server/releases (and ?page=3)
3. Simulink Agentic Toolkit product page — https://www.mathworks.com/products/simulink-agentic-toolkit.html
4. Simulink Agentic Toolkit README — https://github.com/matlab/simulink-agentic-toolkit
5. Simulink Agentic Toolkit releases — https://github.com/matlab/simulink-agentic-toolkit/releases (and ?page=4)
6. Simulink Agentic Toolkit skills catalog — https://github.com/matlab/simulink-agentic-toolkit/blob/main/skills-catalog/README.md
7. MATLAB Agentic Toolkit product page — https://www.mathworks.com/products/matlab-agentic-toolkit.html
8. MATLAB Agentic Toolkit README — https://github.com/matlab/matlab-agentic-toolkit
9. Agentic Toolkit Installer README — https://github.com/matlab/agentic-toolkit-installer
10. Claude Code docs, "Connect Claude Code to tools via MCP" — https://code.claude.com/docs/en/mcp
11. System Requirements - Release 2026a - Mac (PDF) — https://www.mathworks.com/content/dam/mathworks/mathworks-dot-com/support/sysreq/files/system-requirements-release-2026a-macintosh.pdf
12. System Requirements & Platform Availability by Product for R2026a (PDF) — https://www.mathworks.com/content/dam/mathworks/mathworks-dot-com/support/sysreq/files/2026a-product-availability.pdf
13. MATLAB on Apple Silicon Macs — https://www.mathworks.com/support/requirements/apple-silicon.html
14. Product Requirements & Platform Availability for Simulink — https://www.mathworks.com/support/requirements/simulink.html
15. matlab (macOS) command, R2026a — https://www.mathworks.com/help/releases/R2026a/matlab/ref/matlabmacos.html
16. Programmatic Modeling Basics, R2026a — https://www.mathworks.com/help/releases/R2026a/simulink/ug/approach-modeling-programmatically.html
17. Simulink.connectBlocks, R2026a — https://www.mathworks.com/help/releases/R2026a/simulink/slref/simulink.connectblocks.html
18. sim, R2026a — https://www.mathworks.com/help/releases/R2026a/simulink/slref/sim.html
19. print, R2026a — https://www.mathworks.com/help/releases/R2026a/matlab/ref/print.html
20. Save Models, R2026a — https://www.mathworks.com/help/releases/R2026a/simulink/ug/save-models.html
21. Simulink Release Notes (markdown, partly read) — https://www.mathworks.com/help/simulink/release-notes.md
22. Versions of Python Compatible with MATLAB Products — https://www.mathworks.com/support/requirements/python-compatibility.html
23. sltest.TestCase class, R2026a — https://www.mathworks.com/help/releases/R2026a/sltest/ref/sltest.testcase-class.html
24. matlab-actions/setup-matlab README — https://github.com/matlab-actions/setup-matlab
25. matlab-actions/run-tests README — https://github.com/matlab-actions/run-tests
26. matlab-actions/run-command README — https://github.com/matlab-actions/run-command
27. mpm install (R2026b page) — https://www.mathworks.com/help/install/ug/mpminstall.html
28. Get MATLAB Package Manager (R2026b page) — https://www.mathworks.com/help/install/ug/get-mpm-os-command-line.html
29. MPM.md and R2026a mpm input file — https://github.com/mathworks-ref-arch/matlab-dockerfile/blob/main/MPM.md ; https://raw.githubusercontent.com/mathworks-ref-arch/matlab-dockerfile/main/mpm-input-files/R2026a/mpm-input-r2026a.txt
30. Add Toolboxes and Products to MATLAB Installation (R2026b page) — https://www.mathworks.com/help/install/ug/add-to-existing-installation.html
31. PID Controller block, R2026a — https://www.mathworks.com/help/releases/R2026a/simulink/slref/pidcontroller.html
32. pidtune, R2026a — https://www.mathworks.com/help/releases/R2026a/control/ref/dynamicsystem.pidtune.html
33. Simulink Control Design documentation, R2026a — https://www.mathworks.com/help/releases/R2026a/slcontrol/index.html
34. 6DOF (Euler Angles) block, R2026a — https://www.mathworks.com/help/releases/R2026a/aeroblks/6dofeulerangles.html
35. Discrete Wind Gust Model block, R2026a — https://www.mathworks.com/help/releases/R2026a/aeroblks/discretewindgustmodel.html
36. Dryden Wind Turbulence Model (Discrete) block, R2026a — https://www.mathworks.com/help/releases/R2026a/aeroblks/drydenwindturbulencemodeldiscrete.html
37. Multirotor block, R2026a — https://www.mathworks.com/help/releases/R2026a/aeroblks/multirotor.html
38. Model a Quadcopter Based on Parrot Minidrones (Quadcopter Project), R2026a — https://www.mathworks.com/help/releases/R2026a/aeroblks/quadcopter-project.html
39. UAV Guidance Model block, R2026a — https://www.mathworks.com/help/releases/R2026a/uav/ref/guidancemodel.html
40. UAV Package Delivery, R2026a — https://www.mathworks.com/help/releases/R2026a/uav/ug/uav-package-delivery.html
41. PID Autotuning for UAV Quadcopter, R2026a — https://www.mathworks.com/help/releases/R2026a/slcontrol/ug/pid-controller-tuning-for-a-uav-quadcopter.html
42. Simscape Multibody documentation, R2026a — https://www.mathworks.com/help/releases/R2026a/sm/index.html
43. VideoWriter, R2026a — https://www.mathworks.com/help/releases/R2026a/matlab/ref/videowriter.html
44. getframe, R2026a — https://www.mathworks.com/help/releases/R2026a/matlab/ref/getframe.html
45. exportgraphics, R2026a — https://www.mathworks.com/help/releases/R2026a/matlab/ref/exportgraphics.html
46. Aero.Animation class, R2026a — https://www.mathworks.com/help/releases/R2026a/aerotbx/ug/aero.animation-class.html
47. 6DOF Animation block, R2026a — https://www.mathworks.com/help/releases/R2026a/aeroblks/6dofanimation.html
48. UAV Animation block, R2026a — https://www.mathworks.com/help/releases/R2026a/uav/ref/uavanimation.html
49. plotTransforms, R2026a — https://www.mathworks.com/help/releases/R2026a/uav/ref/plottransforms.html
50. Product Requirements & Platform Availability for Simulink 3D Animation — https://www.mathworks.com/support/requirements/simulink-3d-animation.html
51. Simulink 3D Animation documentation, R2026a — https://www.mathworks.com/help/releases/R2026a/sl3d/index.html
52. Classic Virtual Reality World, R2026a — https://www.mathworks.com/help/releases/R2026a/sl3d/classic-virtual-reality-world.html
53. Unreal Engine Simulation Environment Requirements and Limitations (Simulink 3D Animation), R2026a — https://www.mathworks.com/help/releases/R2026a/sl3d/unreal-engine-simulation-environment-requirements-and-limitations.html
54. Unreal Engine Simulation Environment Requirements and Limitations (UAV Toolbox), R2026a — https://www.mathworks.com/help/releases/R2026a/uav/ug/unreal-engine-simulation-environment-requirements-and-limitations.html
55. Flight Simulator Interface (FlightGear), R2026a — https://www.mathworks.com/help/releases/R2026a/aeroblks/introducing-the-flight-simulator-interface.html
56. Unreal Engine Simulation Environment Requirements and Limitations (Aerospace Blockset), R2026a — https://www.mathworks.com/help/releases/R2026a/aeroblks/unreal-engine-simulation-environment-requirements-and-limitations.html
57. matlab (macOS) command, current release (R2026b) — https://www.mathworks.com/help/matlab/ref/matlabmacos.html
