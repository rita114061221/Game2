# Project brief

Status: draft — gameplay C and visual direction 03 selected; system design awaiting approval.

## Goal

Build **智慧輔具工程師（Assistive Lab）**, an educational, first-person circuit engineering game that teaches Arduino circuit design and assistive-device prototyping through two interactive missions.

## Target users and context

High school and university students learning electronics, programming, or assistive technology design.

## Evidence and pain points

User brief requests a realistic electronic engineering workbench, component-level interaction, editable code, and immediate circuit testing. The reference game suggests task-based workshop progression and first-person object handling. No learner observation or playtest evidence has been collected.

## Problem statement

Learners need a safe, visual way to connect circuit structure, Arduino code, and device behavior, including how sensor thresholds produce accessible feedback.

## Inputs, processing, and outputs

- Inputs: wire connections, editable Arduino-style code, and test actions.
- Processing: deterministic checks of connection topology and code features.
- Outputs: per-level score, corrective feedback, earned KEY, and final learning summary.

## AI role and authority

AI is used during development for concept exploration and implementation support. Runtime scoring must use deterministic rules. The game must not claim that its scores are validated measures of learning.

## MVP and non-goals

- MVP (selected concept C, Fault Detective): two first-person fault cases: LED + resistor + Arduino control; ultrasonic sensor + buzzer smart guide aid.
- Allow free connection attempts and code editing, then run a circuit test.
- Require successful test to earn the level KEY; show level scores and an end-of-game learning summary.
- Non-goals: online accounts, cloud analytics, multiplayer, hardware control, or formal research study.

## Constraints and risks

- The published build must be a static website deployable to GitHub Pages or Netlify.
- User requested Godot at `C:\Godot` and Blender-made 3D models. That folder currently contains Godot 4.7.2 executables only; Blender 5.3 is installed.
- The current work environment writes only to the task workspace. Copying output to `C:\Godot` may require an elevated file operation.
- The reference game's workflow and overall realism may inform original design, but its art, UI, text, and assets must not be copied.

## Delivery context

Static web build, intended for GitHub Pages or Netlify, with a Godot Web export preferred if its export template is present; otherwise use a static HTML fallback.

## Success measures

- Learners can complete both missions by making functional connections and code edits.
- Each test result links circuit/code state to visible device behavior.
- Each mission reports a deterministic score and unlocks its KEY only after passing.
- Final screen states the circuit/programming concepts demonstrated.
- Responsive and keyboard-operable static build.

## Assumptions to test

- A first-person workbench can make wiring feel tangible while keeping instructions readable.
- Moderate hints and forgiving retries will support beginners without rewarding random guessing.
- A simple local score and reflection provide useful formative feedback; this requires learner testing.

## Acceptance examples

- Level 1 passes only when D5 drives the LED through a current-limiting resistor and the editable program configures and toggles D5.
- Level 2 passes only when the ultrasonic trigger/echo and buzzer are wired correctly and the editable program computes distance and controls an alert threshold.
- After the second KEY, the final screen summarizes polarity/current limiting, digital output, pulse/distance conversion, and threshold-based feedback.

## Open questions

- Gameplay selection recorded: C, Fault Detective.
- Visual direction selected: 03, Industrial Diagnostic Bench.
- System design and export-template setup awaiting approval.

## User approval

Gameplay C and visual direction 03 are selected. DT/SDLC design handoff is still pending approval of `system-spec.md`.
