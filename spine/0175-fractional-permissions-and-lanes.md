---
key: spine-0175
title: Spine 175: fractional permissions and execution lanes
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** fractional permission shares are 100% implicit in interior code with zero fractional-share annotations in source (matching `fractional-permissions.md` §2 item 3). The project owner's words: "1". The alternative considered was allowing optional explicit fractional-share or lane annotations in source alongside implicit splitting. The other calls in this set are proposals in their wording.

A follow-up to sets 144 (`use`), 145 (`access-kind`), 164 (`and!`, `CCS8470`), and 167 (`memory-regions`). `fractional-permissions.md` governs two closely linked compile-time mechanisms on the Program Hypergraph:
1. **Fractional permissions (`QF_LRA`, outside Hindley-Milner generalization):** each `use`, `use!`, or `Owner`-scoped resource starts with exclusive share `1` (full `ReadWrite` + disposal authority). When `k >= 2` sibling `and!` arms read that resource, the compiler splits the share implicitly into `1/k` read-only fractions with zero source annotations (revoking writes and disposal: `CCS8470`; splitting `WriteOnly` without disjoint sub-slicing is `CCS8472`). At the structured `and!` join, summing the returned shares restores `1` (without ever weakening `AccessLattice` `canConvert ReadOnly ReadWrite = false`, `CCS8022`), and every `use`/`use!` scope must exit with share `1` (`CCS8471` on leaked/unbalanced share) for deterministic single-free cleanup.
2. **Three-lane execution classification:** saturated PHG regions route to **`DCont`** (sequential/imperative: `while`, `while!`, `for`, `mutable` writes, actor `receive`, FFI/MMIO), **`Tensor`** (dense data-parallel: pure indexed loops with bounded ranges, disjoint write targets, fractional read-only inputs), or **`Inet`** (irregular parallel fan-out: pure `and!` with conserved fractional shares and zero mutable aliasing), with `CCS8473` when a parallel-constrained region contains a sequential-lane anchor.

```
fractional permissions & execution lanes (compile-time PHG coeffects; QF_LRA separate from QF_BV)
├─ fractional share pi in (0, 1]
│  ├─ exclusive (pi = 1)           full ReadWrite + disposal authority at use / use! scope exit
│  ├─ split across k and! arms     pi -> (pi/k, ..., pi/k); projects to ReadOnly; write/dispose -> CCS8470
│  ├─ WriteOnly split              refused without disjoint sub-slicing (CCS8472)
│  └─ structured join restoration  sum pi_i = 1 restores exclusive authority (never widens AccessLattice); leak -> CCS8471
├─ three execution lanes           DCont (sequential/imperative), Tensor (dense parallel), Inet (irregular parallel)
│  └─ parallel-lane violation      sequential anchor or mutable alias inside parallel-constrained region -> CCS8473
└─ source syntax for fractional shares
   ├─ 100% implicit in interior code (zero share annotations in source; matches fractional-permissions.md §2)  (decided)
   └─ allow optional explicit share annotations in source alongside implicit splitting                         (not chosen)
```

Where each entry comes from: the decision; `fractional-permissions.md` §§1–6; sets 144, 145, 164, and 167.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is a fractional permission? | An exact rational share `pi` in `(0, 1]` tracked on the PHG for each `use`, `use!`, or `Owner`-scoped resource outside HM generalization | `term.fractional-permission` |
| What happens when `k >= 2` sibling `and!` arms read an owned resource? | The share splits evenly into read-only fractions (`CCS8470` on any write or premature disposal; `CCS8472` on splitting `WriteOnly` without disjoint sub-slicing) and recombines to `1` at the structured join | `rule.fractional.split-and-recombine`, `rule.fractional.no-write-only-split` |
| Must a `use`/`use!` scope restore full share `1` before exiting? | Yes: leaked or unbalanced shares are refused (`CCS8471`) | `rule.fractional.full-share-at-exit` |
| Does fractional recombination weaken `AccessLattice` narrowing-only? | No: arbitrary `ReadOnly -> ReadWrite` widening remains unconditionally refused (`CCS8022`); only balanced sibling join restores exclusive ownership | `rule.fractional.split-and-recombine` |
| What are the three execution lanes? | `DCont` (sequential/imperative), `Tensor` (dense data-parallel), and `Inet` (irregular parallel reduction); sequential anchors in a parallel-constrained region are refused (`CCS8473`) | `term.execution-lane`, `rule.execution-lane.parallel-constraint` |
| How is fractional conservation discharged? | In `QF_LRA` as an independent query, separate from `QF_BV` access-lattice queries and `QF_LIA` region-lifetime queries | `rule.fractional.separate-lra-query` |
| Are fractional shares written as source annotations? | No: splitting and recombination are 100% implicit in interior code. The question of the set | `rule.fractional.implicit-in-source` |

**In a program.**

```clef
let process () = AsyncCe {
    use buf = acquireBuffer ()
    let! a = summarize buf
    and! b = checksum buf
    // Both arms hold share 1/2 (ReadOnly); join restores share 1
    writeHeader buf (a + b)
    return a + b
} // buf exits with share 1 -> deterministic disposal
```

| Written | Outcome |
|---|---|
| `use buf = ...` read concurrently by two `and!` arms, then written after join | accepted: `1 -> (1/2, 1/2) -> 1` implicitly |
| one `and!` arm mutating or disposing `buf` while another reads `buf` | refused (`CCS8470`): mutation/disposal while holding `0 < pi < 1` |
| spawning/leaking a split share of `buf` past `use` scope exit | refused (`CCS8471`): share fails to recombine to `1` |
| splitting a `WriteOnlyView` across two `and!` arms without disjoint sub-slicing | refused (`CCS8472`) |
| `while` loop or `mutable` write inside a region constrained to `Tensor` / `Inet` | refused (`CCS8473`) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| Compilation units without `use`/`use!`/`and!` fractional splits pay zero `QF_LRA` solver cost | `fractional-permissions.md` §5 item 1 |
| Deterministic single-free cleanup needs no reference counting and no garbage collection | `rule.fractional.full-share-at-exit` and set 144 |
| Imperative `while`, `while!`, `for`, and `mutable` remain valid as Layer-1 enablers anchored to `DCont` | `term.execution-lane.dcont` and sets 40, 41, 147 |
| The fractional conservation laws are backed by `theories/Semantics/FractionalPermissions.v` | `fractional-permissions.md` §6 |

**Four calls I made.**

1. **Keep fractional share splitting and recombination 100% implicit in interior code (no share annotations in source).** This is the question of the set, matching `fractional-permissions.md` §2 item 3 verbatim and matching Clef's no-lifetime-annotation principle in set 167.
2. **Reuse `CCS8470` (entered in set 164) and enter `CCS8471`, `CCS8472`, `CCS8473`** directly from `fractional-permissions.md` §4.
3. **Enter `term.execution-lane` and its three children (`DCont`, `Tensor`, `Inet`)** directly from `fractional-permissions.md` §1.
4. **State the `QF_LRA` solver separation rule explicitly** (`rule.fractional.separate-lra-query`), matching §3 and §5 item 6.

**The alternative.** Keep implicit splitting as the default, but also permit optional explicit fractional-share annotations (e.g. for library functions accepting a fractional read share across explicit handoffs) or explicit lane-pinning attributes on functions.

**Left to later sets.**

- Concrete source syntax (if any) for constraining a region to the `Tensor` or `Inet` execution lane.
- Interaction between `Tensor` lane lowering and `View.disjoint` (set 154).

**Found in the chapters, not resolved.**

- **`fractional-permissions.md` §4 defines `CCS8473` (`SequentialLaneConstraintViolation`)** ("Region constrained to a parallel lane (`Tensor`/`Inet`) contains a sequential-lane anchor"), without yet specifying the source syntax by which a user constrains a region to `Tensor` or `Inet`.

:::add{key=sec.representation.fractional-permissions kind=section parent=ch.representation after=sec.representation.borrowing}
# Fractional permissions and execution lanes
Compile-time rational ownership shares across `and!` splits and three-lane (`DCont`, `Tensor`, `Inet`) execution classification.
:::

:::add{key=term.fractional-permission kind=term parent=sec.representation.fractional-permissions forms="fractional permission,fractional permissions,fractional share"}
# fractional permission
An exact rational ownership share `pi` in `(0, 1]` recorded on the Program Hypergraph outside Hindley-Milner generalization for an owned resource introduced by `use`, `use!`, or an `Owner`-scoped allocation.
:::

:::add{key=term.execution-lane kind=term parent=sec.representation.fractional-permissions after=term.fractional-permission forms="execution lane,execution lanes"}
# execution lane
One of the three compile-time lowering classifications (`DCont`, `Tensor`, or `Inet`) assigned to a saturated Program Hypergraph region from its dependency and fractional-ownership structure.
:::

:::add{key=term.execution-lane.dcont kind=term parent=term.execution-lane forms="DCont lane,DCont"}
# DCont
The sequential and imperative [execution lane][term.execution-lane] for delimited continuations, actors, loops, mutable writes, and Layer-1 FFI or MMIO boundaries.
:::

:::add{key=term.execution-lane.tensor kind=term parent=term.execution-lane after=term.execution-lane.dcont forms="Tensor lane,Tensor"}
# Tensor
The dense data-parallel [execution lane][term.execution-lane] for pure indexed computations with statically bounded ranges, disjoint write targets, and fractional read-only inputs.
:::

:::add{key=term.execution-lane.inet kind=term parent=term.execution-lane after=term.execution-lane.tensor forms="Inet lane,Inet"}
# Inet
The irregular parallel [execution lane][term.execution-lane] for pure `and!` fan-out graphs with conserved fractional shares and zero mutable aliasing.
:::

:::add{key=diag.CCS8471 kind=diagnostic parent=sec.representation.fractional-permissions code=CLEF7012}
# CCS8471
Split fractional permission shares fail to recombine to `1` before `use`/`use!` scope exit or resource disposal.
:::

:::add{key=diag.CCS8472 kind=diagnostic parent=sec.representation.fractional-permissions after=diag.CCS8471 code=CLEF7013}
# CCS8472
A program attempts to fractionally split a `WriteOnly` capability across concurrent arms without disjoint sub-slicing.
:::

:::add{key=diag.CCS8473 kind=diagnostic parent=sec.representation.fractional-permissions after=diag.CCS8472 code=CLEF7014}
# CCS8473
A region constrained to a parallel execution lane (`Tensor` or `Inet`) contains a sequential-lane anchor or conflicting mutable alias.
:::

:::add{key=rule.fractional.implicit-in-source kind=rule parent=sec.representation.fractional-permissions keyword=SHALL binds=term.party.implementation
       subject=term.fractional-permission}
The implementation SHALL infer, split, and recombine [fractional permissions][term.fractional-permission] implicitly in interior code without requiring fractional-share annotations in source.
:::

:::add{key=rule.fractional.split-and-recombine kind=rule parent=sec.representation.fractional-permissions keyword=SHALL binds=term.party.implementation
       subject=term.fractional-permission}
Where `k >= 2` sibling `and!` arms of a [computation expression][term.expression.computation] read a resource holding [fractional permission][term.fractional-permission] `pi`, the implementation SHALL split `pi` into `k` shares summing to `pi` with effective [ReadOnly][term.access-kind.read-only] access and revoked disposal authority (`CCS8470` on write or disposal), restoring exclusive authority strictly upon balanced recombination at the structured join without weakening `AccessLattice` non-widening (`CCS8022`).
:::

:::add{key=rule.fractional.no-write-only-split kind=rule parent=sec.representation.fractional-permissions keyword="SHALL NOT" binds=term.party.program
       subject=term.fractional-permission raises=diag.CCS8472}
A program SHALL NOT split a [WriteOnly][term.access-kind.write-only] capability across concurrent `and!` arms using [fractional permissions][term.fractional-permission] without disjoint sub-slicing.
:::

:::add{key=rule.fractional.full-share-at-exit kind=rule parent=sec.representation.fractional-permissions keyword="SHALL NOT" binds=term.party.program
       subject=term.fractional-permission raises=diag.CCS8471}
A program SHALL NOT exit a [use binding][term.expression.definition.use] or `use!` scope without all split [fractional permissions][term.fractional-permission] of its owned resource recombining to `1`.
:::

:::add{key=rule.execution-lane.parallel-constraint kind=rule parent=sec.representation.fractional-permissions keyword="SHALL NOT" binds=term.party.program
       subject=term.execution-lane raises=diag.CCS8473}
A program SHALL NOT place a [DCont][term.execution-lane.dcont] sequential-lane anchor or conflicting mutable alias inside a region constrained to the [Tensor][term.execution-lane.tensor] or [Inet][term.execution-lane.inet] [execution lane][term.execution-lane].
:::

:::add{key=rule.fractional.separate-lra-query kind=rule parent=sec.representation.fractional-permissions keyword=SHALL binds=term.party.implementation
       subject=term.fractional-permission}
The implementation SHALL discharge [fractional permission][term.fractional-permission] conservation in `QF_LRA` as an independent solver query separate from `QF_BV` [access kind][term.access-kind] queries and `QF_LIA` [memory region][term.region] lifetime queries.
:::
