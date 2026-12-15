---
key: spine-0194
title: Spine 194: dimension declarations on cyclic scaled measures
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** in a mutually consistent scaled-measure cycle, at least one measure must declare its dimension (`: D`), which all other measures in the cycle inherit (`CCS8051` on disagreement; completely dimension-free cycles remain refused via `diag.measure-definition.circle-needs-dimension`). The project owner's words: "1". The alternatives considered were allowing completely dimension-free cycles to introduce a fresh anonymous dimension, and keeping set 131's requirement that every measure in the cycle write `: D`. Set 131 is updated the same day. The other calls in this set are proposals in their wording.

Closes the final unconfirmed side-call from the earlier spine sets (`0131-form-of-a-measure-definition.md`, line 12 and call 2). Set 131 decided that scaled measures may be defined in a mutually consistent cycle (`measure a : Length = 10 * b` and `measure b : Length = a / 10`, where the product of scales around the cycle is `1`; inconsistent cycles fail with `CCS8052`). Because set 129 gives a scaled measure the dimension of what it is defined from, a cycle has no base measure outside itself to ground its dimension. Set 131 drafted `rule.measure-definition.circle-writes-dimension`, requiring **every** measure in the cycle to write `: D` explicitly. That raises one crisp usability question: when scaled measures form a consistent cycle, must **at least one** measure in the cycle declare its dimension explicitly (letting the rest of the cycle inherit it, while refusing completely dimension-free cycles), may a completely dimension-free cycle **introduce a fresh anonymous dimension** (just as bare `measure pixel` does in set 128), or must **every** measure in the cycle write `: D` explicitly?

```
consistent scaled-measure cycle  (product of scales around cycle = 1; else CCS8052)
├─ measure a : Length = 10 * b  and  measure b : Length = a / 10     accepted under all options
├─ measure a : Length = 10 * b  and  measure b : Time   = a / 10     refused: CCS8051 (dimensions disagree)
├─ measure a : Length = 10 * b  and  measure b          = a / 10     one writes Length, one omits
│  ├─ accepted: b inherits Length from a (exception to set 131)                          (decided)
│  └─ or refused: every measure in the cycle must write ': D' (set 131 as written)       (not chosen)
└─ measure a          = 10 * b  and  measure b          = a / 10     neither writes a dimension
   ├─ refused: diag.measure-definition.circle-needs-dimension                            (decided)
   └─ or accepted: cycle introduces one shared fresh anonymous dimension (like set 128)  (not chosen)
```

Where each entry comes from: `units-of-measure.md`, "Exact Rational Scale Graph"; sets 128, 129, and 131.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| In a consistent scaled-measure cycle, must every measure repeat `: D`? | No: a measure in the cycle may omit `: D` as long as at least one measure in the cycle declares a dimension explicitly, which the whole cycle shares (and any explicit dimensions in the cycle must agree, else `CCS8051`) (decided) | `rule.measure-definition.circle-inherits-dimension` |
| What if *no* measure in the cycle declares a dimension (`measure a = 10 * b` and `measure b = a / 10`)? | Refused (`diag.measure-definition.circle-needs-dimension`, via set 131 `rule.measure-definition.circle-writes-dimension`) | set 131 (`rule.measure-definition.circle-writes-dimension`) |

**In a program.** `dimension Length` and `dimension Time` are in scope.

| Written | Option 1 (at least one declares `: D`) | Option 2 (fresh dimension if none) | Option 3 (every one writes `: D`, set 131) |
|---|---|---|---|
| `measure a : Length = 10 * b` and `measure b : Length = a / 10` | accepted (both `Length`) | accepted (both `Length`) | accepted (both `Length`) |
| `measure a : Length = 10 * b` and `measure b = a / 10` | accepted (`b` inherits `Length`) | accepted (`b` inherits `Length`) | refused (`b` omits `: Length`) |
| `measure a = 10 * b` and `measure b = a / 10` | refused (`diag.measure-definition.circle-needs-dimension`) | accepted (one shared fresh dimension) | refused (`diag.measure-definition.circle-needs-dimension`) |
| `measure a : Length = 10 * b` and `measure b : Time = a / 10` | refused (`CCS8051`) | refused (`CCS8051`) | refused (`CCS8051`) |
| `measure a : Length = 2 / 2 * a` | accepted (`a` has `Length`) | accepted (`a` has `Length`) | accepted (`a` has `Length`) |
| `measure a = 2 / 2 * a` | refused (no dimension written in cycle) | accepted (fresh dimension) | refused |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| If two measures in the same cycle declare different dimensions (`Length` vs `Time`), `CCS8051` still fires because the RHS dimension disagrees with the declared dimension | set 129 (`rule.measure-definition.scaled-dimension-agrees`, `CCS8051`) |
| Under Option 1, a cycle never silently invents an anonymous unnameable dimension, while avoiding boilerplate `: Length` repetition on every alias in the cycle | `rule.measure-definition.circle-inherits-dimension` and set 131 |
| Under Option 2, `rule.measure-definition.circle-writes-dimension` and `diag.measure-definition.circle-needs-dimension` would be removed from set 131 | Invariant 8 |

**Two calls I made.**

1. **Require at least one measure in the cycle to declare a dimension explicitly, and let the rest of the cycle inherit it (an exception to set 131's `rule.measure-definition.circle-writes-dimension`).** This was the question of the set, and it is decided so. Requiring every measure in a cycle to repeat `: Length` is noisy when `measure a : Length = 10 * b` already fixes the dimension uniquely, yet refusing a completely ungrounded cycle (`measure a = 10 * b` and `measure b = a / 10`) prevents accidental anonymous dimensions.
2. **Keep `CCS8051` for conflicting explicit dimensions inside a cycle.** No new diagnostic is needed.

**The alternatives, not chosen.**
- **Option 2 (fresh anonymous dimension):** Allow a completely dimension-free cycle (`measure a = 10 * b` and `measure b = a / 10`) to introduce one shared fresh dimension (matching how bare `measure pixel` introduces a fresh dimension in set 128), removing `rule.measure-definition.circle-writes-dimension` and `diag.measure-definition.circle-needs-dimension` from set 131.
- **Option 3 (strict set 131):** Keep `rule.measure-definition.circle-writes-dimension` unchanged, requiring every scaled measure in a cycle to write `: D` explicitly (withdrawing this set under Invariant 8).

**Left to later sets.**

- Assigning a numeric `CCS` code to `diag.measure-definition.circle-needs-dimension` (if Option 1 or Option 3 is chosen).

**Found in the chapters, not resolved.**

- **`units-of-measure.md` ("Exact Rational Scale Graph")** checks cycle scale consistency (`CCS8052`) and dimension agreement (`CCS8051`), but does not state what dimension a scale cycle has when some or all of its members omit `: D`.

:::add{key=rule.measure-definition.circle-inherits-dimension kind=rule parent=sec.types.numeric keyword=MAY binds=term.party.program
       subject=term.measure.definition.scaled outcome=term.dimension}
A program MAY omit the explicit [dimension][term.dimension] on a [scaled measure][term.measure.definition.scaled] in a consistent scale cycle where at least one other scaled measure in that cycle writes a dimension explicitly, in which case every measure in the cycle takes that declared dimension.
:::

:::relate{from=rule.measure-definition.circle-inherits-dimension kind=exception_to to=rule.measure-definition.circle-writes-dimension}
:::
