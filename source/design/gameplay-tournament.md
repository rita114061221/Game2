# Assistive Lab gameplay tournament

Status: **C — Fault Detective selected by the user.** All scores below are **AI pre-scores**, not player evidence or proof of learning. Confidence is low until a prototype is observed with students.

## Locked brief and diagnostic

Audience: high school and university students. Fixed constraints: two Arduino missions, first-person object handling, editable code, free wire attempts, functional circuit tests, KEY unlocks, per-level scoring, final learning summary, and static web deployment. Art and assets must be original; the Steam reference is used only as a market pattern for task-based workshop progression and physical-feeling tool interaction.

The chosen educational profile is the Skill's **Balanced baseline**:

`R_edu = 0.40L + 0.20E + 0.15M + 0.25A - 0.15G - 0.10C`

`L` learning, `E` engagement, `M` motivation/self-efficacy, `A` appropriate challenge, `G` guessing/exploitation, and `C` cognitive overload; all components are 0–100. No G/C hard gate was selected, so none is applied. Runtime values must be deterministic and locally computed; no telemetry is assumed. For a future prototype, use task accuracy and short concept explanations for L, voluntary replay/completion for E, an optional confidence prompt for M, retries/hint use for A, random/rapid invalid submissions for G, and repeated errors/help reopening for C. These are proposed observable indicators, not validated instruments.

All concepts retain the required two lessons and core interaction. Five separate review passes were used: game design, first-time-player clarity, electronics causality, learning-measure validity, and production feasibility. No independent human reviewers or player observations are represented here.

## Blind scorecard

R here is **educational-purpose fit**, not research-grade validity. All scores use separate axes and use the same hard constraints. Pareto front first; within the front, tie-break by weakest dimension, then mean, then lower prototype cost.

| ID | Concept | G | R / purpose fit | D | Result |
|---|---|---:|---:|---:|---|
| A | Precision Bench | 91 | 90 | 88 | Front 1; rank 1 |
| B | Guided Apprenticeship | 87 | 88 | 79 | Dominated by A |
| C | Fault Detective | 84 | 93 | 90 | Front 1; rank 3 |
| D | Parts Optimizer | 80 | 86 | 83 | Dominated by A |
| E | Timed Service Ticket | 89 | 82 | 75 | Dominated by A |
| F | Safety Inspection Sequence | 82 | 88 | 91 | Dominated by G |
| G | Field Calibration Lab | 86 | 89 | 92 | Front 1; rank 2 |
| H | Guided Video Walkthrough | — | — | — | Eliminated: fails first-person, free-wiring, and editable-code hard gates |

## Ranked shortlist

### 1. A — Precision Bench

- **Fantasy and loop:** Become the lab engineer; inspect the work order, place and wire parts, edit Arduino code, run a bench test, read the causal feedback, then earn the KEY.
- **Choice/trade-off:** Use hints and quick guided checks or explore independently; both are recoverable, but correct diagnosis matters for the score.
- **Escalation/recovery:** Level 1 introduces LED polarity and current limiting. Level 2 adds echo timing, distance conversion, and alert thresholds. The meter identifies the failing subsystem without giving away a connection.
- **Success/failure and session:** Pass each deterministic circuit test to earn its KEY; failed tests return actionable feedback. About 12–18 minutes for both missions.
- **Scores:** G 91 / R 90 / D 88. Educational components: `L=86, E=80, M=76, A=84, G=12, C=18`; weighted positive 82.8, guessing penalty 1.8, overload penalty 1.8, **R_edu=79.2**.
- **Evidence/confidence:** AI pre-score; low confidence. No learner data yet.
- **Strongest advantage:** Directly aligns hands-on wiring and editable code with observable device behavior.
- **Largest risk:** Free connection space could make terminal targets hard to discover or click, especially on touch screens.
- **Pattern/cost:** Task-based workbench missions, implemented with original components and UI. Medium vertical-slice cost.
- **Next falsifiable test:** Ask novice students to complete Level 1 without a verbal walkthrough; measure time to first correct connection, topology errors, and ability to explain why the resistor is in series.

### 2. G — Field Calibration Lab

- **Fantasy and loop:** Build the assistive device at the bench, then validate it in a short obstacle lane; adjust the threshold/code and retest until the cue is timely and reliable.
- **Choice/trade-off:** Earlier warnings improve reaction time but can trigger more false alerts; learners tune a threshold against shown distances.
- **Escalation/recovery:** LED lab teaches the electrical signal path; the guide-aid lab adds predictable obstacle distances and distinct buzzer cadence. A range display shows measured distance so learners can separate sensor errors from code errors.
- **Success/failure and session:** Complete a safe-distance check and pass both circuits; a retest follows each calibration change. About 15–20 minutes.
- **Scores:** G 86 / R 89 / D 92. Components: `L=82, E=84, M=79, A=87, G=14, C=23`; positive 83.2, penalties 2.1 and 2.3, **R_edu=78.8**.
- **Evidence/confidence:** AI pre-score; low confidence. No learner data yet.
- **Strongest advantage:** Makes the sensor-to-alert cause and the trade-off in threshold selection tangible.
- **Largest risk:** A movement or obstacle lane may distract from learning circuit topology; avoid implying that a prototype is a substitute for a real mobility aid.
- **Pattern/cost:** Workshop task followed by a compact field validation; original lab scene and simple obstacle props. Medium cost, with reusable assets.
- **Next falsifiable test:** Give learners three measured obstacle distances and ask them to choose a threshold and predict alert timing before testing; compare predictions with outcomes.

### 3. C — Fault Detective

- **Fantasy and loop:** Investigate a work-order symptom, inspect the board, find a seeded wiring or code fault, repair it, and explain the evidence before earning the KEY.
- **Choice/trade-off:** Probe the circuit for clues or edit immediately; early edits are fast but can obscure the original cause.
- **Escalation/recovery:** The LED case teaches polarity/series resistance; the guide-aid case teaches trigger/echo, ground, and buzzer threshold logic. Meter probes narrow the fault, while a reset preserves the lesson.
- **Success/failure and session:** Fix the seeded fault and provide a correct short explanation; retry is unlimited with increasing hints. About 12–18 minutes.
- **Scores:** G 84 / R 93 / D 90. Components: `L=90, E=76, M=74, A=78, G=8, C=30`; positive 81.8, penalties 1.2 and 3.0, **R_edu=77.6**.
- **Evidence/confidence:** AI pre-score; low confidence. No learner data yet.
- **Strongest advantage:** Tests causal understanding rather than memorization of one fixed wiring pattern.
- **Largest risk:** Novices may experience a hidden fault as arbitrary unless the initial clues and hint ladder are very clear.
- **Pattern/cost:** Repair-diagnosis missions common to simulation games, with original lab assets. Medium cost.
- **Next falsifiable test:** Test whether beginners can distinguish a polarity fault from a missing ground using only the meter and clues, then explain the cause after repair.

## Other concepts and eliminations

- **B — Guided Apprenticeship:** A tutorial demonstrates one safe operation, then removes a hint each round. Clear onboarding, but weaker agency and more modal instruction than A. G/R/D 87/88/79; dominated by A.
- **D — Parts Optimizer:** Choose among parts with different current, cost, or response constraints, then wire and code a valid design. Adds useful engineering trade-offs, but risks making component catalog knowledge a confound. 80/86/83; dominated by A.
- **E — Timed Service Ticket:** Accept a client job, prioritize steps, and finish both tasks under a timer. Adds pace, but time pressure can reward speed over explanation and hurts accessibility. 89/82/75; dominated by A.
- **F — Safety Inspection Sequence:** Complete a checklist, verify power/ground, then test and sign off. Strong production fit and safe procedure, but the rigid sequence reduces free experimentation. 82/88/91; dominated by G.
- **H — Guided Video Walkthrough:** Watch a first-person demonstration and answer checkpoints. Eliminated before scoring because it lacks free wiring and editable code, violating explicit requirements.

## Decision gate

The user selected **C — Fault Detective** and later selected visual direction **03 — Industrial Diagnostic Bench**. The next checkpoint is approval of the system design in `system-spec.md`; implementation is pending that design gate.
