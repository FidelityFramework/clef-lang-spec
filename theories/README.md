# Clef Specification Formal Theories (`theories/`)

This directory holds mechanized Rocq 9.1 proofs for the core normative invariants of `clef-lang-spec`.

> **Routing Policy**: Do **not** invoke `rocq`, `coqc`, `coqdep`, or `rocqchk` directly in the shell.
> All compilation, incremental checking, kernel verification, axiom audits, and cleanup MUST run through the repository's NativeAOT `Ranvier.Build` executable (`./build.ps1 ...` or `.artifacts/build/ClefSpec.Build.exe ...`).

## Commands

| Command | Purpose |
|---|---|
| `./build.ps1 spec-check` | Run all 15 spec hygiene, `Catalog.json` parity, and YAML front-matter gates |
| `./build.ps1 proofs check` | Fast incremental `Ranvier.Dag` check (`-vos` content-firewall early cutoff + parallel `-vok`) |
| `./build.ps1 proofs verify` | Full `.vo` build + incremental `rocqchk -norec -o` content-addressed trust gate (zero axioms enforced) |
| `./build.ps1 proofs graph` | Inspect the `coqdep` module dependency DAG and per-module cache state |
| `./build.ps1 proofs axioms` | Audit verified module assumptions (`Closed under the global context`) |
| `./build.ps1 proofs watch` | Live `Ranvier.Dag` watch mode re-checking edited `.v` files incrementally |
| `./build.ps1 proofs clean` | Remove compiled `.vo`/`.vos`/`.vok`/`.glob` outputs and `.artifacts/rocq-cache/` |
| `./build.ps1 ci` | Full gate (`spec-check` + `proofs verify`) |
| `./build.ps1 tui` | Interactive `Ranvier.Build.Tui` console UI |

## Current Modules

- **`AccessLattice.v`**: 2-bit `QF_BV` access-kind coeffect lattice (`Neither`, `ReadOnly`, `WriteOnly`, `ReadWrite`), transitive projection soundness, Option 3 binding/forwarding conversions, and operational load/store/forward safety (`CCS8020`–`CCS8022`).
- **`SpecAudit.v`**: Top-level audit module importing all spec theories for consolidated verification.
