# clef-lang-spec — Normative Specification & Global Proof Hub

This repository is the single source of truth for the Clef Language Specification (spec/Catalog.json), global Rocq 9.1 proofs (	heories/), canonical extractions (xtract/), and manifest-driven verification/fuzzing runners (	heories/runners.json).

- Follow [`../AGENTS.md`](../AGENTS.md) and the `clef-spec-proofs` skill ([`.agents/skills/clef-spec-proofs/SKILL.md`](.agents/skills/clef-spec-proofs/SKILL.md)).
- Route **all** hygiene checks, Rocq proof builds/verifications, extractions, drift gates, and differential fuzzing exclusively through `./build.ps1` (never invoke `rocq`, `coqc`, `coqdep`, or `rocqchk` directly).
- Keep `Build/` adaptive: add theories under `theories/`, extraction scripts under `extract/`, and runners in `theories/runners.json` without modifying `Build/`.