---
title: "Grade Discipline"
weight: 170
category: Language
status: normative
---

The rules for parity and blade support use [units of measure](units-of-measure.md),
[NTU dimensions](ntu-dimensional-architecture.md) and [width inference](width-inference.md).

This chapter specifies the grade structure of geometric algebra as two annotation disciplines of different algebraic character, together with their inference, their interaction, and their erasure behaviour.

The discipline is optional. A compilation unit that declares no algebra (see [Algebra Declarations](#8-basis-declarations-dimensioned-algebras-and-coordinate-frames)) is unaffected by this chapter in every respect.

> **Research context (informative):** [*The Program Hypergraph*](https://arxiv.org/abs/2603.17627), §3.3, develops geometric-product sparsity from sound support inference. Excluded components can be omitted from arithmetic and storage; an admitted component may still vanish by coefficient cancellation. This chapter specifies the parity and support disciplines on which that specialization depends.

## 1. Why two disciplines and not one

The grade of a multivector is not a single quantity that composes under a single law. Three obstructions rule out a single integer-valued axis:

1. The geometric product of a grade-$p$ and a grade-$q$ blade occupies grades $|p-q|$, $|p-q|+2$, through $\min(p+q, n)$. The output is a set.
2. A general multivector is not homogeneous. A rotor is a sum of a grade-0 and a grade-2 part, and `v + B` is a legal expression with no single grade.
3. Grade admits no additive inverse in the value algebra, so the axis is a monoid and not a group.

Two quantities remain available as annotations.

**Parity** is $\mathbb{Z}_2$-valued, total on every multivector, and exact. It composes as a group under the geometric product. It is a measure generator and is specified in §2.

**Blade support** is a subset of the $2^n$ basis blades, total on every multivector, and a sound over-approximation. It composes as a bounded join semilattice under symmetric difference of the blade index sets. It is a coeffect and is specified in §3. Grade support, a subset of $\{0..n\}$, is its popcount image and is retained as a derived view.

A third quantity, the signature, is a property of the declared algebra and not of any value. It is specified in [Algebra Declarations](#8-basis-declarations-dimensioned-algebras-and-coordinate-frames).

## 2. Parity

### 2.1 Definition

Every element of a Clifford algebra decomposes uniquely into an even part and an odd part. The parity of a homogeneous element is its grade modulo 2. Parity is written as the compiler-supplied torsion generator `parity`, introduced by the algebra declaration. It belongs to the torsion sub-sort of `Measure` ([Units of Measure](units-of-measure.md#torsion-generators)) and is not user-declared via `dimension` or `measure`.

A multivector type carries a parity annotation as a measure parameter:

```clef
type Multivector<'A, measure 'P>
```

where `'A` is an algebra reference and `'P`, restricted to the torsion sub-sort, is `1` for even or `parity` for odd.

### 2.2 Composition

Parity composes under the geometric product by measure multiplication, with the torsion rule of [Units of Measure](units-of-measure.md#torsion-generators):

```fsgrammar
parity parity ≡ 1
```

The inference rules follow directly.

| Operation | Rule |
|---|---|
| `a * b` (geometric product) | $\pi_{\text{out}} = \pi_a \pi_b$ |
| `a ^ b` (outer product) | $\pi_{\text{out}} = \pi_a \pi_b$ |
| `a .| b` (inner product) | $\pi_{\text{out}} = \pi_a \pi_b$ |
| `a + b` | $\pi_a = \pi_b = \pi_{\text{out}}$ |
| `~a` (reversion) | $\pi_{\text{out}} = \pi_a$ |
| `-a` (grade involution) | $\pi_{\text{out}} = \pi_a$ |
| `grade<k> a` (projection) | $\pi_{\text{out}} = k \bmod 2$ |

Addition is the only operation that constrains its operands, and the constraint is an ordinary measure equation. No new solver machinery is required: the constraint `'Pa = 'Pb` is solved by the mechanism of [Constraint Solving](inference-constraint-solving.md#solving-equational-constraints) extended for torsion.

### 2.3 Parity is exact

The parity annotation is not an approximation. Where §3 gives a containment for blade support, §2 gives an equality. The compiler reports a parity constraint violation as a type error at the point of violation, diagnosed as `CLEF9620`, and does not defer it to elaboration.

In the majority of observed cases, the class of geometric-algebra error that produces a structurally meaningless result, as distinct from a numerically inaccurate one, is a parity error. The parity constraint is exact, and the check is one bit wide.

### 2.4 Erasure

Parity is a measure and erases with the other measures, per [Measure Parameter Erasure](units-of-measure.md#measure-parameter-erasure). It is absent from code generation and does not affect layout.

## 3. Blade support

### 3.1 Basis indexing

Index the basis blades of an algebra of dimension $n$ by subsets of $\{1..n\}$: the blade $e_A$ for $A \subseteq \{1..n\}$, with $e_\emptyset = 1$ and $\mathrm{gr}(e_A) = |A|$. The basis product is

$$e_A e_B = \pm\, e_{A \oplus B}$$

where $\oplus$ is symmetric difference. The sign is fixed by a transposition count together with the squares of the generators in $A \cap B$, and the product is zero where a degenerate generator lies in $A \cap B$. Signs are tabulated at algebra declaration. See [Algebra Declarations](#8-basis-declarations-dimensioned-algebras-and-coordinate-frames).

Where the algebra's generators are declared by `basis` items carrying a physical dimension, each blade $e_A$ additionally carries a derived dimension; see §8.2.

### 3.2 Definition

The blade support of a multivector is the set of basis blades at which it may have a non-zero coefficient:

$$\beta(x) \;\supseteq\; \{\, A \subseteq \{1..n\} \;:\; \text{the } e_A \text{ coefficient of } x \text{ is non-zero} \,\}$$

The containment is the sound direction. The compiler computes an over-approximation. A component the analysis admits may be zero at runtime. A component the analysis excludes is zero by construction.

### 3.3 Representation

The support is a bitvector of width $2^n$, one bit per basis blade, indexed so that bit $i$ corresponds to the blade whose index set is the binary expansion of $i$. The width is fixed at algebra declaration.

| Algebra | $n$ | $\beta$ width |
|---|---|---|
| VGA `Cl(3,0,0)` | 3 | 8 bits |
| PGA `Cl(3,0,1)` | 4 | 16 bits |
| STA `Cl(1,3,0)` | 4 | 16 bits |
| CGA `Cl(4,1,0)` | 5 | 32 bits |

#### 3.3.1 Which stage this width belongs to

Four widths arise in connection with a multivector, at four nested stages. Conformance statements MUST distinguish them.

| Stage | Quantity | Governed by |
|---|---|---|
| Specification | $\beta$ is $2^n$ bits | This chapter |
| Host | Mask storage, Cayley sign cache, QF_BV query width | Implementation, §3.3.2 |
| MLIR | $\lvert\beta\rvert$ values at portable dialect types, carrying inferred widths | [Width Inference](width-inference.md), §5.2 |
| Target pathway | The physical realization of each width | The pathway, §5.5 |

$\beta$ is present on the Program Hypergraph, is read by CCS during inference and by Alex during lowering, and is absent from the emitted MLIR. The boundary holds because §3.7 makes an unresolvable support an error and not a runtime fallback, so every $\beta$ is statically determined and nothing carries it past emission.

A specification statement about $\beta$ SHALL NOT be expressed in terms of a host type, an MLIR type, or a device resource.

#### 3.3.2 Host representation

The mask, the Cayley sign data, and the constraint queries are compiler data structures on the machine running CCS, Composer, and Alex. Their cost is real and is an implementation concern, not a language property.

- **Per-node annotation.** $2^n$ bits on each node carrying a multivector type.
- **Cayley signs.** The sign for an ordered pair $(A,B)$ is one of $\{+1, -1, 0\}$ over $4^n$ pairs, computable in $O(n)$ from $A$ and $B$. A stored table is a memoization. An implementation MAY cache it fully, cache it partially, or recompute per query.
- **Alternative structure.** An implementation MAY represent the support as an explicit list of occupied blade indices at $\lvert\beta\rvert \cdot n$ bits against $2^n$. The list is smaller where $\lvert\beta\rvert < 2^n / n$ and requires a merge per operation where the bitvector requires a bitwise operation.
- **Solver width.** QF_BV queries carry $2^n$-bit bitvectors. The theory is decidable and the query cost grows with $n$.

Each choice above is unobservable in the language and in the generated program. This specification imposes no host word size and no packing convention, and states no bound on $n$: the practical bound is a compiler-resource figure that an implementation determines against its own graph sizes and solver budget.

### 3.4 Composition

| Operation | Rule |
|---|---|
| `a + b` | $\beta_{\text{out}} = \beta_a \cup \beta_b$ |
| `a * b` | $\beta_{\text{out}} = \{\, A \oplus B : A \in \beta_a,\ B \in \beta_b \,\}$, less pairs annihilated by a degenerate generator |
| `a ^ b` | as `a * b`, restricted to $A \cap B = \emptyset$ |
| <code>a .&#124; b</code> | as `a * b`, restricted to $A \subseteq B$ or $B \subseteq A$ |
| `grade<k> a` | $\beta_{\text{out}} = \{\, A \in \beta_a : |A| = k \,\}$ |
| `~a`, `-a` | $\beta_{\text{out}} = \beta_a$ |
| complement (dual) | $\beta_{\text{out}} = \{\, \{1..n\} \setminus A : A \in \beta_a \,\}$ |
| `a ∨ b` (regressive product) | complement both operands, apply the `^` rule, complement the result; grade image $p + q - n$ where non-negative |
| $k$-ary join $\wedge(a_1, \ldots, a_k)$ | fold of the `^` rule over the $k$ operand masks, computed over the hyperedge's source set with no intermediate node ([Program Hypergraph](program-hypergraph.md)) |

On masks, symmetric difference is XOR. Addition is a bitwise OR. The product is an OR-reduction of $A \oplus B$ over the set bits of the two operand masks, bounded by $4^n$ bit operations and computable in $n\,2^n$ by an XOR-convolution. Every rule is a quantifier-free bitvector operation over a fixed-width bitvector and discharges in QF_BV. The bound is a compile-time cost and depends on no host or target word size.

The complement is the combinatorial right complement, defined on index sets, so it exists in a degenerate algebra where the pseudoscalar has no inverse. On the mask it is an involutive permutation of bit positions, index $i$ to index $(2^n - 1) \oplus i$, fixed at algebra declaration; signs do not affect support. The regressive product's rule follows from the complement identity and stays in QF_BV. The $k$-ary join is definable as a fold of the binary rule because the outer product is associative; it is stated for the hyperedge form directly so that no intermediate node is introduced; a binarized join would type intermediate nodes that carry no geometric identity.

No grade-indexed product table is required. Knowing that two operands are grade $p$ and grade $q$ leaves $|A \oplus B| = p + q - 2|A \cap B|$ undetermined, so a grade-indexed support would require a $(n{+}1)^2$ table of reachable grades to recover what the blade rule computes directly.

A derivative node carries a sound support over-approximation; that support alone
does not establish an exact parity constraint.

A sandwich product typed through these binary rules carries the sound
over-approximate support. Parity and blade support alone do not establish that
an operand is a versor and do not justify narrowing by a grade-preservation theorem.

### 3.5 The grade view

$$\sigma(x) = \{\, |A| : A \in \beta(x) \,\}$$

is the popcount image of $\beta$. It is the vocabulary of the user-facing constraint syntax (`'T : grade S`) and of the diagnostics, and it is strictly coarser: for $x = e_{12} + e_{13}$ in `Cl(3,0)`, $\beta(x)$ has two elements and $\sigma(x) = \{2\}$ admits three. Layout SHALL be computed from $\beta$ and not from $\sigma$.

### 3.6 Support is a coeffect, not a type parameter

Blade support follows the discipline established by [Width Inference §5](width-inference.md#5-width-and-representation-as-a-coeffect). It is a requirement settled during design-time analysis, carried on the Program Hypergraph, and read without recomputation by every later lowering pass.

Three consequences.

**It stays out of generalization.** A function polymorphic in blade support is annotated with the join of the masks at its call sites. The mask is a field on the PHG node, outside the unifier's input.

**It reports at elaboration.** The solver resolves support constraints by join and by containment check. Where a required support exceeds an inferred support, the compiler reports `CLEF9621` at the elaboration boundary, after constraint solving has completed.

**It is settled before witnessing.** CCS/Baker computes the packed layout from
the mask (component count $|\beta|$, one slot per set bit) and elaborates the
sparse product from the operand masks and Cayley sign table. The graph retains
the contributing occurrences, coefficients, selected representations and joint
proof premises. Alex passively witnesses that settled layout and arithmetic;
it computes neither support nor layout, width or product semantics.

### 3.7 Unresolvable support

Where the analysis cannot bound a support, the compiler reports `CLEF9624` and requests an annotation. It does not fall back to the full support.

A fallback to the full support would type-check and would produce correct code. It would also discard the sparsity the representation argument rests on.

## 4. Interaction of the two disciplines

Parity is recoverable from a blade support whose members share a popcount parity, and is not recoverable otherwise. Carrying both is not redundant.

- $\pi$ is exact. $\beta$ is an over-approximation, and cancellation widens the gap between $\beta$ and the true occupied set.
- $\beta$ gives the component count. $\pi$ gives one bit.

Where the two disagree, replace $\beta$ with $\{\, A \in \beta : |A| \equiv \pi \bmod 2 \,\}$. The narrowing is not diagnosed.

This narrowing occurs during propagation inside the compiler. Neither annotation appears in the other's constraint system, and no joint query is issued. See §4.1.

### 4.1 Two solver calls

The annotation disciplines fall into two families. The group family (dimensional exponents, parity) discharges in QF_LIA. The lattice family (blade support, escape classification, capability, target reachability) discharges in QF_BV.

The two families range over disjoint sets of constraint variables. They are therefore discharged as two independent queries, and the composite cost is the sum of the two. An implementation SHALL NOT combine them into a single query: QF_BV is not stably infinite, so the classical Nelson-Oppen combination result does not license the combination, and no combination is needed because the variable sets do not meet.

The two families above are the families this chapter's constraints occupy. Further annotation disciplines range over their own disjoint variable sets (enumeration sorts for memory dimensions discharge in QF_UF under the DTS treatment), and the rule extends unchanged: families are discharged as independent queries, and a hyperedge constraint whose fields span families SHALL decompose into per-family projections before discharge ([Program Hypergraph §4](program-hypergraph.md)).

## 5. Layout and lowering

Blade support fixes the number of coefficients a multivector carries. It does not fix their widths.

### 5.1 Component count

A multivector with blade support $\beta$ lowers to $|\beta|$ coefficients, one per set bit. It does not lower to a dense $2^n$ array, and it does not lower to a grade-padded layout allocating $\binom{n}{k}$ slots for each occupied grade $k$.

### 5.2 Component width at the MLIR level

The representation of each coefficient is selected independently by [Numeric Selection](numeric-selection.md) from that coefficient's analyzed range, under the discipline of [Width Inference](width-inference.md). Coefficients of one multivector are not required to share a representation, and an implementation SHALL NOT impose a common representation across a multivector's components in the absence of a range that justifies it.

Grouping components that share an analyzed range is a permitted coarsening. A grade band is a reasonable grouping heuristic and is not a rule.

Alex emits these as $\lvert\beta\rvert$ values at portable dialect types and commits to no target. A width at this level is a statement of what the computation requires, and not a claim about what any device provides.

### 5.3 Product generation

CCS/Baker elaboration of the geometric product enumerates pairs $(A, B)$ with $A \in \beta_a$ and $B \in \beta_b$, accumulating into the coefficient for $A \oplus B$ with the sign from the Cayley table. The number of pairs contributing to one output coefficient is the length of that accumulation. Those accumulations are the ones targeted by the source-owned quire nanopass of [Numeric Selection §10.2](numeric-selection.md#102-the-quire-pass). Their lengths and required arithmetic premises are settled from $\beta$ before Alex witnesses them.

### 5.4 Declared and derived support

Where a value is declared with a wider support than the analysis derives, the compiler emits `CLEF9625` as an advisory and packs to the derived support.

### 5.5 Pathway realization

The target pathway realizes the widths of §5.2. The same emitted MLIR is realized differently per pathway, and neither this chapter nor the annotation records the difference.

| Pathway | Realization of a $w$-bit inferred coefficient |
|---|---|
| LLVM (CPU, MCU) | Rounded up to a native integer or float size for arithmetic. The analyzed range still governs representation choice and overflow checking. |
| CIRCT (FPGA) | Exactly $w$ flip-flops. A multivector's coefficients may carry as many distinct widths as they have distinct ranges, each narrowing its own carry chain. Posit or fixed-point per range. |
| JSIR (JavaScript) | Binary64 host numbers per [Width Inference §8](width-inference.md): exact at or below 53 bits, the documented wide-integer realization above. Posit and fixed-point are software realizations on this pathway, available only as documented library forms. |

Arbitrary width is the intent on the pathways that realize layouts, achieved exactly on the CIRCT pathway and by rounding on the LLVM pathway; the JSIR pathway is binary64-bounded. Component count $\lvert\beta\rvert$ is invariant across pathways. Only the per-coefficient realization varies.

The quire is not a native capability of the JSIR pathway. An accumulation whose exactness obligation the quire pass targets (§5.3) is, on that pathway, a capability question under the gate of [Numeric Selection §7](numeric-selection.md): a documented software realization or a diagnosed capability failure, never a silent binary64 fallback.

## 6. Negative grade

Grade admits no additive inverse in the value algebra. During constraint solving, elimination may introduce a formal negative grade as an intermediate term. The constraint language is $\mathbb{Z}$ and admits it. The model is $\{0..n\}$ and does not.

A formal negative grade SHALL cancel before elaboration completes. A residual negative grade at the elaboration boundary is `CLEF9622`.

## 7. Normative Requirements

1. **Optionality.** A compilation unit that declares no algebra SHALL be unaffected by this chapter.
2. **Parity exactness.** Parity constraints SHALL be solved as equational constraints in the measure algebra and SHALL fail at the point of constraint violation.
3. **Support soundness.** An inferred blade support SHALL contain every basis blade at which the annotated value may have a non-zero coefficient.
4. **Support carriage.** Blade support SHALL be recorded as a coeffect on the PHG and preserved through lowering without recomputation.
5. **No silent default.** An unresolvable blade support SHALL be reported as an error requesting annotation. The compiler SHALL NOT default to the full support.
6. **Packed layout.** A multivector SHALL lower to a representation whose component count is the cardinality of its blade support.
7. **Grade view derivation.** Where a grade support is required, it SHALL be computed as the popcount image of the blade support. An implementation SHALL NOT carry a grade support as an independent annotation.
8. **Algebra identity.** Multivector types from distinct algebra declarations SHALL NOT unify.
9. **Negative-grade cancellation.** A formal negative grade SHALL NOT be present after elaboration.
10. **Parity precedence.** Where a parity annotation and a blade support are inconsistent, the support SHALL be narrowed to the parity-consistent subset and the narrowing SHALL NOT be diagnosed.
11. **Separate discharge.** The group-family and lattice-family constraints SHALL be discharged as independent queries. An implementation SHALL NOT issue a single combined query over both variable sets.
12. **Component width independence.** The representation of each coefficient of a multivector SHALL be selected from that coefficient's analyzed range. An implementation SHALL NOT impose a single representation across a multivector's components in the absence of a range that justifies it.
13. **Stage separation.** The blade support SHALL NOT appear in emitted MLIR or in the generated program. A conformance requirement SHALL NOT be stated in terms of a host type, an MLIR type, or a device resource, and a figure belonging to one of the four stages of §3.3.1 SHALL NOT be presented as governing another.
14. **Pathway invariance.** The component count $\lvert\beta\rvert$ SHALL be identical across target pathways for a given program. Only the per-coefficient realization of §5.5 varies by pathway.

## 8. Basis Declarations, Dimensioned Algebras, and Coordinate Frames

This section lands [RFC 0012](../rfcs/rfc-0012-geometric-axes-and-frames.md). It is strictly additive: a compilation unit that declares no `basis`, no `frame`, and no dimensioned `algebra` is unaffected by it.

### 8.1 Declarations

`basis` and `frame` are contextual declaration keywords at module, `algebra`, and `signature ... end` declaration head position, and contextual generic-parameter sort keywords inside `<...>` immediately before a `typar`. They are not members of `ident-keyword` ([Lexical Analysis](lexical-analysis.md#identifiers-and-keywords)) and remain ordinary identifiers in every other position.

```fsgrammar
basis-defn :=
    'basis' access~opt ident-list basis-dim-annot~opt basis-metric~opt

basis-dim-annot :=
    ':' dimension-expr

basis-metric :=
    '(' '+' ')'                    -- positive square: e^2 = +1
    '(' '-' ')'                    -- negative square: e^2 = -1
    '(' '0' ')'                    -- degenerate (null) square: e^2 = 0

frame-defn :=
    'frame' access~opt ident '=' '(' signed-basis-list ')'

signed-basis :=
    '+'~opt long-ident
    '-' long-ident
```

A `basis` declaration introduces one or more basis generators, each with a nominal identity of sort `Basis`, an optional dimension $d_k \in \mathcal{D}$ ([Units of Measure](units-of-measure.md#dimension-homomorphism)) defaulting to the dimensionless `1`, and an optional metric square $s_k \in \{+1, -1, 0\}$. An `algebra` declaration whose generators are given by `basis` items is a **dimensioned algebra**.

```clef
// Coordinate-frame basis directions and frames
basis North, East, Up : Length (+)
frame ENU = (East, North, Up)
frame NED = (North, East, -Up)

basis Forward, Right, Down : Length (+)
frame Body = (Forward, Right, Down)

// Dimensioned PGA Cl(3,0,1): dimensionless spatial directions, inverse-length ideal generator
algebra PGA =
    basis e1, e2, e3 : 1 (+)
    basis e0         : 1 / Length (0)

// Spacetime algebra Cl(1,3,0)
algebra STA =
    basis t          : Time (+)
    basis sx, sy, sz : Length (-)
```

1. **Metric required in an algebra.** Every `basis` generator declared inside an `algebra` SHALL carry a metric signature; an omitted `(+)`, `(-)`, or `(0)` is rejected with `CCS8545` (`MissingBasisMetric`). Outside an `algebra`, the metric is optional.
2. **No duplicate generators.** A single `frame` or `algebra` declaration SHALL NOT name the same `basis` generator twice; a duplicate is rejected with `CCS8541` (`DuplicateBasisInDeclaration`).
3. **Sort checking.** `basis 'B` and `frame 'F` generic parameters have sorts `Basis` and `Frame` respectively. Each element of a `frame` list SHALL resolve to a `basis` generator, and each argument supplied for a `Basis` or `Frame` parameter SHALL be a `basis` or `frame` identity respectively; any other identifier is rejected with `CCS8546` (`BasisSortMismatch`).
4. **Nominal identity.** Every `basis` generator, `frame`, and `algebra` declaration introduces a distinct nominal identity discharged in `QF_UF`. Items with identical names from distinct modules SHALL NOT unify unless explicitly imported or aliased (§7 requirement 8).

### 8.2 Derived blade dimension

For a dimensioned algebra with ordered generators $b_1, \dots, b_n$, metric squares $s_k$, and dimensions $d_k$, each basis blade $e_A$ ($A \subseteq \{1..n\}$) has the intrinsic dimension

$$\dim(e_A) = \prod_{k \in A} d_k$$

with $\dim(e_\emptyset) = 1$. For a multivector `x` with overall measure `'U` and settled blade support $\beta(x)$ (§3), the effective dimension of its component at $A \in \beta(x)$ is $\dim('U) \cdot \dim(e_A)$.

| Operation | Per-blade dimensional rule |
|---|---|
| `a + b` | For every $A \in \beta(a) \cap \beta(b)$, the effective dimensions of $a_A$ and $b_A$ SHALL unify |
| `a * b`, `a ^ b`, <code>a .&#124; b</code> | $a_A e_A \cdot b_B e_B$ contributes to $e_{A \oplus B}$ with coefficient measure `'Ua * 'Ub` multiplied by $\prod_{k \in A \cap B} d_k^2$ for generators with $s_k \neq 0$; pairs with a degenerate generator in $A \cap B$ are annihilated (§3.1) |

A non-homogeneous blade dimension in a dimensioned multivector addition or assignment is rejected with `CCS8544` (`BladeDimensionMismatch`).

> **Informative (homogeneous PGA motors).** With `e1, e2, e3 : 1 (+)` and `e0 : 1 / Length (0)`, a rotor $c + s\,e_{12}$ is dimensionless on every blade, and a translator term $\tfrac{1}{2} d\, e_{01}$ with $d : \text{float}\langle\text{m}\rangle$ has dimension $L \cdot L^{-1} = 1$, so a motor $R + e_0 T$ is homogeneous by construction and a point $x e_{032} + y e_{013} + z e_{021}$ with metre coordinates preserves metres under the sandwich $M P \tilde{M}$.

### 8.3 Solver separation

The disciplines of this section respect §4.1 without amendment:

- Basis, frame, and algebra identity discharges in `QF_UF`.
- Blade support $\beta$ is computed solely in `QF_BV` (§3).
- Once $\beta$ is settled on the PHG, the per-blade dimensional equations of §8.2 discharge in an independent `QF_LIA` query.

An implementation SHALL NOT issue a combined multi-theory query over these variable sets.

### 8.4 Frames and signed permutations

A `frame F = (σ_1 b_1, ..., σ_k b_k)` is an ordered orthogonal basis of $k$ distinct `basis` generators with signs $\sigma_i \in \{+1, -1\}$. A frame is **transparent** where its `frame-defn` is visible and **abstract** where only `frame F` is visible ([Namespace and Module Signatures](namespace-and-module-signatures.md#basis-and-frame-signatures)).

1. **Frame mismatch.** Values whose types differ only in frame identity SHALL NOT unify; for example `Vector<ENU, m/s> + Vector<NED, m/s>` is rejected with `CCS8540` (`FrameMismatch`).
2. **Reorientability.** Two transparent frames $F_1$ and $F_2$ are reorientable iff they span exactly the same set of `basis` generators with identical arity $k$. For a reorientable pair, CCS SHALL synthesize statically the unique signed permutation $P : F_1 \to F_2$, where slot $j$ of $F_2$ reads slot $\pi(j)$ of $F_1$ with sign $\tau_j \in \{+1, -1\}$, together with its orientation determinant

   $$\det(P) = \operatorname{sgn}(\pi) \prod_{j=1}^{k} \tau_j \in \{+1, -1\}$$

   $\det(P) = +1$ is a proper rotation (handedness-preserving); $\det(P) = -1$ is an improper reflection (handedness-reversing, sign-flipping axial bivectors and pseudovectors).

```clef
val Frame.reorient<frame 'To, frame 'From, measure 'U> :
    Vector<'From, 'U> -> Vector<'To, 'U>     // det(P) = +1 only

val Frame.reflect<frame 'To, frame 'From, measure 'U> :
    Vector<'From, 'U> -> Vector<'To, 'U>     // det(P) = -1 permitted (explicit opt-in)
```

3. **Non-reorientable or abstract frames.** `Frame.reorient` or `Frame.reflect` between frames that are not reorientable, or where either frame is abstract, is rejected with `CCS8542` (`FramesNotReorientable`).
4. **Improper reorientation.** `Frame.reorient` between frames whose synthesized permutation has $\det(P) = -1$ is rejected with `CCS8543` (`ImproperFrameReorientation`); the caller SHALL use `Frame.reflect` or an axial-aware geometric-algebra transformation.
5. **Zero-FLOP elaboration.** Baker SHALL elaborate `Frame.reorient` and `Frame.reflect` on the PHG strictly into settled component-permutation and sign-negation operations: zero multiplications, zero additions, and zero ULP rounding error ([Rounding](rounding.md)). Alex passively witnesses these settled operations in portable MLIR; it computes no permutation and inspects no frame definition.
6. **Fusion.** Baker MAY fuse adjacent reorientations by composing their signed permutations ($P_2 \circ P_1$); where the composite is the identity, Baker SHALL eliminate both nodes before PHG publication.
7. **Scope.** Zero-FLOP reorientation applies only to constant orthogonal signed permutations. Polar, spherical, and curvilinear coordinate transforms are explicit library functions carrying their full range and rounding obligations.

### 8.5 `Transform<'From -> 'To>` groupoid

General transforms between frames that are not signed permutations of each other (for example `Body` and `NED`) are values of the groupoid type `Transform<frame 'From, frame 'To>`, written `Transform<'From -> 'To>`:

```clef
val Transform.identity<frame 'F> : Transform<'F -> 'F>
val Transform.inverse<frame 'A, frame 'B> : Transform<'A -> 'B> -> Transform<'B -> 'A>
val Transform.compose<frame 'A, frame 'B, frame 'C> :
    Transform<'B -> 'C> -> Transform<'A -> 'B> -> Transform<'A -> 'C>
val Transform.apply<frame 'A, frame 'B, measure 'U> :
    Transform<'A -> 'B> -> Vector<'A, 'U> -> Vector<'B, 'U>
```

Composition SHALL type-check only where the intermediate frames agree (`CCS8540` otherwise). Transforms form a groupoid and not an Abelian group: composition is not commutative, and an endomorphism `Transform<'F -> 'F>` SHALL NOT be collapsed to a dimensionless `1`. Baker MAY fuse a `Frame.reorient` adjacent to a `Transform.apply` by permuting and negating the transform's rows or columns at zero runtime cost.

### 8.6 Tier separation

Frame and algebra identities are Tier-1 nominal dimensional identity components (`QF_UF`) and take part in type identity ([NTU Dimensional Architecture §7.2](ntu-dimensional-architecture.md#72-dimensional-type-identity)). Baker's signed-permutation fusion choices and per-component width selections are Tier-2 PHG coeffects retained through saturation and lowering; they SHALL NOT be branched on as `match 'T with` discriminants (`CCS8503`, [Closed-Set Type Constraints](closed-set-type-constraints.md)).

### 8.7 Normative requirements

1. **Optionality.** A compilation unit declaring no `basis`, `frame`, or dimensioned `algebra` SHALL be unaffected by §8.
2. **Blade dimension.** The dimension of a blade $e_A$ SHALL be $\prod_{k \in A} d_k$, and every dimensioned multivector addition or assignment SHALL be homogeneous per blade (`CCS8544`).
3. **Algebra metric.** Every `basis` generator inside an `algebra` SHALL declare its metric square (`CCS8545`).
4. **Distinct generators.** A `frame` or `algebra` declaration SHALL NOT repeat a `basis` generator (`CCS8541`).
5. **Sort discipline.** `Basis` and `Frame` positions SHALL accept only `basis` and `frame` identities (`CCS8546`).
6. **Frame identity.** Distinct frames SHALL NOT unify (`CCS8540`).
7. **Static permutation.** For every `Frame.reorient` and `Frame.reflect`, CCS SHALL synthesize the signed permutation and $\det(P) \in \{+1, -1\}$ statically; non-reorientable or abstract frames are `CCS8542`, and `Frame.reorient` with $\det(P) = -1$ is `CCS8543`.
8. **Zero-FLOP lowering.** Frame reorientation and reflection SHALL lower to component permutations and sign negations only, with zero ULP rounding error.
9. **Solver separation.** Identity (`QF_UF`), blade support (`QF_BV`), and per-blade dimension (`QF_LIA`) SHALL be discharged as independent queries.

## 9. Static-Basis Tensor Symmetry and `QF_BV` Sparsity Packing (RFC 0013)

This section lands [RFC 0013](../rfcs/rfc-0013-static-basis-symmetry-and-sparsity-packing.md). It extends the support-coeffect and packed-slot discipline of §3 and §5 from multivectors to small, fixed-cardinality rank-2 tensors indexed by `frame` / `basis` spaces (§8). It is strictly additive and introduces no keyword and no attribute: a compilation unit declaring no static-basis structured tensor is unaffected by it.

### 9.1 Scope: static-basis spaces only (Regime 1)

1. **Static-basis tensors.** This section applies exclusively to rank-2 tensors whose two indices range over a `frame` or `basis` set of compile-time-fixed cardinality $k$, with dense entry count $K = k^2$.
2. **Cardinality ceiling.** The element-level packing of this section is defined for $k \le 8$, that is $K \le K_{\max} = 64$, so that the element-support mask of §9.2 is a single 64-bit `QF_BV` bitvector. A request for element-level `QF_BV` packing on a space exceeding $K_{\max}$ SHALL be rejected with `CCS8554` (`StaticBasisCardinalityExceeded`). The host representation of the mask remains an implementation concern under §3.3.2.
3. **Regime 2 excluded.** Large or runtime-extent $N \times N$ matrices, and tensors indexed by non-`frame` axes, are explicitly outside the core compiler. CCS and Baker SHALL NOT infer element-level symmetry or sparsity for them; such matrices use standard-library structured container types (`SymmetricMatrix`, `TriangularView`, `CsrMatrix`) with BAREWire descriptors.

### 9.2 The two-part coeffect $(\beta, \sim)$

CCS/Baker tracks a two-part `QF_BV` coeffect on every static-basis rank-2 tensor node of the Program Hypergraph:

1. **Element-support mask** $\beta \subseteq \{0..k-1\}^2$, of width $k^2$ bits. It is a sound over-approximation of the entries that may be non-zero; an entry outside $\beta$ is identically zero by construction.
2. **Symmetry quotient** $\sim$, a tag drawn from the finite bounded lattice below.

| Symmetry class | Equivalence invariant | Packed slots ($k \times k$) | $3\times 3$ / $6\times 6$ |
|---|---|---|---|
| `Zero` | $T_{ij} = 0$ | $0$ | 0 / 0 |
| `Diagonal` | $T_{ij} = 0$ for $i \neq j$ | $k$ | 3 / 6 |
| `UpperTriangular` | $T_{ij} = 0$ for $i > j$ | $k(k+1)/2$ | 6 / 21 |
| `LowerTriangular` | $T_{ij} = 0$ for $i < j$ | $k(k+1)/2$ | 6 / 21 |
| `Symmetric` | $(i, j) \sim +(j, i)$ | $k(k+1)/2$ | 6 / 21 |
| `Antisymmetric` | $(i, j) \sim -(j, i)$, $T_{ii} = 0$ | $k(k-1)/2$ | 3 / 15 |
| `Dense` | none | $k^2$ | 9 / 36 |

**Canonical packed slot count.** A static-basis tensor lowers to exactly $\lvert \beta / {\sim} \rvert$ independent slots: the equivalence classes of $\sim$ restricted to $\beta$, each represented by its canonical upper-triangle or diagonal member $(i \le j)$. It does not lower to a dense $k^2$ array. A $3\times 3$ `Symmetric` tensor packs to 6 slots and a $3\times 3$ `Diagonal` tensor to 3; a $6\times 6$ `Symmetric` covariance packs to 21, and to fewer where $\beta$ proves off-block entries zero. The canonical ordering is row-major over the upper triangle for `Symmetric` and `UpperTriangular`, and the diagonal vector for `Diagonal`; BAREWire descriptors use the same ordering.

### 9.3 Algebraic propagation

Baker propagates $(\beta, \sim)$ strictly inside `QF_BV`:

| Operation | Support and symmetry rule |
|---|---|
| `A + B` | $\beta_{\text{out}} = \beta_A \cup \beta_B$; $\sim_{\text{out}} = \operatorname{join}(\sim_A, \sim_B)$ |
| `s * A` (scalar) | $\beta_{\text{out}} = \beta_A$; $\sim_{\text{out}} = \sim_A$ |
| `Matrix.transpose A` | bit permutation $(i, j) \mapsto (j, i)$; identity on `Symmetric` (zero operations, zero copy); sign flip on `Antisymmetric`; exchanges `UpperTriangular` and `LowerTriangular` |
| `A + Matrix.transpose A` | $\sim_{\text{out}}$ tightens to `Symmetric` |
| `A - Matrix.transpose A` | $\sim_{\text{out}}$ tightens to `Antisymmetric`; diagonal bits cleared in $\beta_{\text{out}}$ |
| `Matrix.congruence F P` ($F P F^\top$, `P` `Symmetric`) | result `Symmetric`; Baker elaborates only the $i \le j$ contractions |
| `Matrix.gram A` ($A^\top A$) | result `Symmetric`; Baker elaborates only the $i \le j$ contractions |
| `Matrix.doubleContract S W` (`Symmetric : Antisymmetric`) | $\beta_{\text{out}} = \emptyset$; the result is the exact constant `0` with zero runtime instructions |
| `Frame.reorient<'To> T` (§8.4) | signed permutation $P T P^\top$ of packed slots; preserves `Symmetric`, `Diagonal`, `Antisymmetric` |

**Exact symmetry by construction.** Because each equivalence class is one slot evaluated exactly once, the $(i, j)$ and $(j, i)$ entries of a `Symmetric` result are the same value and cannot differ by any rounding. `Frame.reorient` and `Matrix.transpose` on a `Symmetric` tensor are zero-FLOP, zero-ULP slot permutations ([Rounding](rounding.md)).

### 9.4 Coeffect discipline and surface requirements

$(\beta, \sim)$ follows §3.6: it is a PHG coeffect outside Hindley–Milner generalization. A function generic over `Matrix<'F, 'F, 'U>` is annotated with the join of its call-site coeffects without introducing distinct Tier-1 types. Public APIs, BAREWire contracts, and domain signatures MAY state structural requirements through the standard-library contract types `Symmetric<'F, 'U>`, `Diagonal<'F, 'U>`, `UpperTriangular<'F, 'U>`, `LowerTriangular<'F, 'U>`, and `Antisymmetric<'F, 'U>`.

$(\beta, \sim)$ is a Tier-2 PHG coeffect retained through saturation and lowering. It is inherited without widening or erasure by every specialized arm and SHALL NOT be branched on as a `match 'T with` discriminant (`CCS8503`, [Closed-Set Type Constraints](closed-set-type-constraints.md)).

### 9.5 Immutable-first semantics

Packed `Symmetric`, `Antisymmetric`, and `Diagonal` static-basis tensors are immutable values built by pure constructors and contractions (`Matrix.congruence`, `Matrix.gram`, `Symmetric.ofUpper`, `Diagonal.ofVector`). A single-cell write that would break the equivalence invariant (for example `S[i, j] <- v` with $i \neq j$) on such a packed representation SHALL be rejected with `CCS8553` (`AsymmetricPackedMutationDisallowed`). Packing therefore introduces no aliasing between the $(i, j)$ and $(j, i)$ views, consistent with the narrowing-only `AccessLattice` of [Access Kinds](access-kinds.md).

### 9.6 Fail-closed settlement

Settlement follows §3.7 and §5.4:

1. **Requirement not established.** Where a declared symmetry or sparsity requirement is not established by the inferred $(\beta, \sim)$ at elaboration, CCS SHALL report `CCS8550` (`SymmetryRequirementNotEstablished`).
2. **Unresolvable support.** Where the support mask of a static-basis tensor cannot be bounded statically, CCS SHALL report `CCS8551` (`UnresolvableTensorSupport`). The compiler SHALL NOT fall back silently to a dense $k^2$ layout.
3. **Tighter derived support.** Where analysis derives a support or symmetry strictly tighter than declared (for example `Diagonal` where `Symmetric` was declared), Baker SHALL pack to the derived coeffect and CCS emits the advisory `CCS8552` (`TighterTensorSupportDerived`, Info), mirroring `CLEF9625`.

### 9.7 Heterogeneous-basis dimensions and solver separation

Where a static-basis frame carries heterogeneous axis dimensions (§8.2; for example a 6-state basis with three `Length` and three `Speed` axes), slot $(i, j)$ carries the effective dimension $\dim(b_i) \cdot \dim(b_j)$. Per-slot dimensions are checked in an independent `QF_LIA` query once $\beta / {\sim}$ is settled in `QF_BV`; a per-slot mismatch in a contraction or addition is `CCS8555` (`IncompatibleBasisTensorDimensions`). Identity (`QF_UF`), support and symmetry (`QF_BV`), and per-slot dimension (`QF_LIA`) SHALL be discharged as separate queries under §4.1.

### 9.8 Stage and pathway separation

1. **Baker packs and elaborates.** CCS/Baker settles $(\beta, \sim)$, computes the canonical $\lvert \beta / {\sim} \rvert$ slot layout, selects the width and representation of each slot independently from its analyzed range ([Numeric Selection](numeric-selection.md), [Width Inference](width-inference.md)), and elaborates the sparse $i \le j$ contractions and their quire premises ([Numeric Selection §10.2](numeric-selection.md#102-the-quire-pass)) onto the PHG before publication.
2. **`Fidelity.PHG` publishes.** The published graph exposes the settled slot layout and elaborated contraction nodes as immutable data ([Program Hypergraph](program-hypergraph.md)).
3. **Alex passively witnesses.** Alex witnesses the $\lvert \beta / {\sim} \rvert$ settled values, packed carriers, and quire operations in admitted portable MLIR. It reads no $(\beta, \sim)$ mask and computes no layout, width, or contraction. $(\beta, \sim)$ is absent from emitted MLIR (§3.3.1).
4. **Composer backends realize.** Composer's target-committing backends realize per-slot widths mechanically under §5.5: native sizes on LLVM, exact $w$-bit flip-flops per slot on CIRCT, packed tile lanes on MLIR-AIE, and binary64 or documented wide-integer forms with capability-gated quires on JSIR. The slot count $\lvert \beta / {\sim} \rvert$ is pathway-invariant.

### 9.9 Normative requirements

1. **Optionality.** A compilation unit declaring no static-basis structured tensor SHALL be unaffected by §9.
2. **Scope.** Element-level `QF_BV` packing SHALL apply only to static-basis rank-2 tensors with $k \le 8$ ($K \le 64$); requests above the ceiling are `CCS8554`. Regime 2 matrices SHALL NOT participate.
3. **Soundness.** An inferred $\beta$ SHALL contain every entry that may be non-zero, and an inferred $\sim$ SHALL hold of every value the node may take.
4. **Slot count.** A static-basis tensor SHALL lower to exactly $\lvert \beta / {\sim} \rvert$ slots, each equivalence class evaluated exactly once.
5. **Immutability.** Single-cell writes breaking a packed equivalence invariant SHALL be rejected (`CCS8553`).
6. **No silent default.** Unestablished requirements (`CCS8550`) and unresolvable support (`CCS8551`) SHALL be errors; the compiler SHALL NOT fall back to dense layout.
7. **Per-slot dimension.** Heterogeneous-basis slot dimensions SHALL be checked in `QF_LIA` after `QF_BV` settlement (`CCS8555`).
8. **Coeffect carriage.** $(\beta, \sim)$ SHALL be carried on the PHG through saturation and lowering without recomputation, SHALL NOT appear in emitted MLIR, and SHALL NOT be a `match 'T with` discriminant (`CCS8503`).

## References

- Kennedy, A. (2009). *Types for Units-of-Measure: Theory and Practice.* CEFP.
- Katsumata, S. (2014). Parametric effect monads and semantics of effect systems. *POPL*.
- Petricek, T., Orchard, D., and Mycroft, A. (2014). Coeffects: a calculus of context-dependent computation. *ICFP*.
- Dorst, L., and De Keninck, S. (2022). A guided tour to the plane-based geometric algebra PGA.
