---
key: spine-0151
title: Spine 151: operators of the language on a program's own types
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** on `a op b` with `a : A` and `b : B`, look up `static member (op)` on either operand's type (`A` or `B`), refusing if both define a matching member. The project owner's words: "1". Sets 100 and 146 are updated to mark operator members settled the same day. The alternatives considered were looking up on the left operand only and requiring same-type operands only. The other calls in this set are proposals in their wording.

**Changed 2026-12-14 with set 152, by decision:** `static member (=)` is permitted exclusively on a record or union carrying the `customEquality` trait (`rule.custom-equality.defines-eq`, recorded as an exception to `rule.operator-member.excluded`).

The hundred-and-twenty-second set of the expression layer. Set 100 refused `let (+) a b = ...` (a program cannot redefine an operator of the language) and left "`+` and the other operators of the language on a type that a program defines, such as a vector. The chapters do this with members, `static member (+)`". Set 146 entered members and decided every member on one type has a distinct name (no overloading; operators can use static dispatch). This set enters operator static members (`static member (+)`, `static member (~-)`, etc.) on records, unions, and enumerations, and settles where the implementation looks for `static member (op)` on a binary expression `a op b` when `a` and `b` have different types.

```
operator static member       static member (+) (a: Vec2, b: Vec2) = ...
                             static member (~-) (a: Vec2) = ...
├─ binary operators          +  -  *  /  %  **  &&&  |||  ^^^  <<<  >>>
├─ unary prefix operators    ~-  ~+  ~~~   (called as -v, +v, ~~~v)
├─ excluded                  =  <>  <  <=  >  >=  (governed by structural/custom equality & comparison)
│                            &&  ||  ::  |>  <|  >>  <<  (short-circuit / union case / fixed combinators)
├─ one per operator per type (follows from set 146: no member overloading)
└─ lookup for a op b where a : A and b : B (with A <> B)
   ├─ check either A or B for static member (op); refuse if both define a matching member   (decided)
   ├─ or check left operand A only                                                          (not chosen)
   └─ or require same-type operands (A = B) on operator members                             (not chosen)
```

Where each entry comes from: the decision; `types-and-type-constraints.md`, "Member Constraints" (lines 335–343); `basic-grammar-elements.md`, "Operator Names"; sets 44, 100, 123, and 146.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How does a type definition support `+`, `-`, `*`, `/`, `%`, `**`, bitwise operators, or unary `-`/`+`/`~~~`? | By defining a static member named `(+)`, `(-)`, `(*)`, etc. (`(~-)`, `(~+)`, `(~~~)` for unary) | `rule.operator-member.binary`, `rule.operator-member.unary` |
| May a type define `static member (=)`, `(<)`, `(&&)`, `(\|\|)`, `(::)`, or `(\|>)`? | No: comparisons use equality/comparison traits; short-circuit and pipe operators are fixed | `rule.operator-member.excluded` |
| On `a op b` where `a : A` and `b : B` (not a built-in combination), where does the implementation look for `static member (op)`? | On `A` or `B`; if both define `static member (op)` matching `(A, B)`, it is refused as ambiguous (decided) | `rule.operator-member.lookup`, `rule.operator-member.unambiguous` |
| Does `let inline double x = x + x` (set 123) work on a user type with `static member (+)`? | Yes: `double v` resolves to `Vec2.(+) (v, v)` at compile time | `rule.inline.operand-generic` (set 123) and `rule.operator-member.binary` |

**In a program.**

```clef
type Vec2 : struct =
    { X: float; Y: float }
    static member (+) (a: Vec2, b: Vec2) = { X = a.X + b.X; Y = a.Y + b.Y }
    static member (*) (a: Vec2, s: float) = { X = a.X * s; Y = a.Y * s }
    static member (~-) (a: Vec2) = { X = -a.X; Y = -a.Y }
```

| Written | Gives |
|---|---|
| `v1 + v2` | `{ X = v1.X + v2.X; Y = v1.Y + v2.Y }` |
| `v1 * 2.0` | `{ X = v1.X * 2.0; Y = v1.Y * 2.0 }` |
| `-v1` | `{ X = -v1.X; Y = -v1.Y }` |
| `let inline double x = x + x in double v1` | `{ X = v1.X + v1.X; Y = v1.Y + v1.Y }` |
| `type T = { X: int } with static member (=) (a: T, b: T) = a.X = b.X` | refused: `=` cannot be defined as an operator member |
| `a + b` where both `A` and `B` define `static member (+) (a: A, b: B)` | refused: ambiguous operator member |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| A type can define at most one `static member (+)` (no overloading) | set 146, `rule.member.names-differ` |
| Built-in operations (`int + int`, `float + float`, `string + string`) cannot be overridden or shadowed by a user type | built-in types are not user type definitions, and set 100 forbids redefining `let (+)` |
| Because unary `-` is named `(~-)`, one type can define both binary `(-)` and unary `(~-)` without clashing under set 146 | `(-)` and `(~-)` are distinct member names |
| Precedence and associativity of `+`, `*`, unary `-`, etc. are unchanged on user types | sets 44 and 99 fix precedence by operator token |

**Five calls I made.**

1. **Look up `static member (op)` on either operand's type (`A` or `B`), refusing if both match.** This was the question of the set, and it is decided so. It matches `types-and-type-constraints.md` line 337 (`when (^a or ^b) : (static member (+) : ^a * ^b -> ^c)`). With set 146's no-overloading rule, a type like `Mat2` can define `static member (*) (m: Mat2, v: Vec2)` without needing to edit `Vec2` — and if `Vec2` wants `2.0 * v` via a static member, `Vec2` can define `static member (*) (s: float, v: Vec2)` (or use static dispatch over a closed-set parameter) without being blocked by `float` appearing on the left.
2. **Use `(~-)`, `(~+)` and `(~~~)` for unary operator members,** matching `basic-grammar-elements.md` and avoiding any name clash with binary `(-)` and `(+)` under set 146.
3. **Exclude comparisons (`=`, `<>`, `<`, `<=`, `>`, `>=`), short-circuit Boolean operators (`&&`, `||`), `::`, pipes (`|>`, `<|`), and composition (`>>`, `<<`).** Comparisons belong to `customEquality` and `customComparison` so `=`, `<`, and `compare` stay consistent; `&&`/`||` are short-circuiting; `::` is a union case.
4. **Custom operator symbols (`+++`, `<+>`) are not excluded or required to be members:** a program already defines them with `let (+++) a b = ...` (set 100).
5. **Two diagnostics with names and no codes,** for defining an excluded language operator as a member and for an ambiguous binary operator member defined on both operand types.

**The alternatives, not chosen.**
- **Look up `static member (op)` on the left operand's type `A` only.** Simpler and never ambiguous (no two-sided lookup), at the cost that `2.0 * v` cannot resolve to a member on `Vec2` when `float` is on the left.
- **Require same-type operands (`T * T -> R`) on operator static members.** Every operator member is homogeneous (`Vec2 + Vec2`, `Vec2 * Vec2`); mixed operations like scalar multiplication are written as named functions (`Vec2.scale 2.0 v`) or custom operators (`2.0 .* v`).

**Left to later sets.**

- Operator members on a type using closed-set static dispatch (e.g. `static member (*)<'S when 'S : (float | Vec2)> ...`).
- Custom prefix unary operator definitions (`let (~!!) x = ...`, left from set 100).

**Found in the chapters, not resolved.**

- **`types-and-type-constraints.md` line 337 uses two-sided lookup** (`when (^a or ^b) : (static member (+) : ^a * ^b -> ^c)`), matching Option 1.
- **`expressions.md` lines 1547–1550 also allow arbitrary custom operators as static members** (`static member (<--)`, `static member (-->)`), in an inherited F# section.

:::add{key=diag.operator-member.excluded kind=diagnostic parent=sec.expressions.operators after=diag.operator-definition.language-operator code=CLEF4038}
# excluded operator defined as a member
A type definition declares a static member for a language operator that cannot be defined as an operator member.
:::

:::add{key=diag.operator-member.ambiguous kind=diagnostic parent=sec.expressions.operators after=diag.operator-member.excluded code=CLEF4037}
# ambiguous operator member
Both operand types of a binary operator define a matching static member for that operator.
:::

:::add{key=rule.operator-member.binary kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.member.static}
Where a [type definition][term.type.definition] declares a [static member][term.member.static] named `(op)` for one of `+`, `-`, `*`, `/`, `%`, `**`, `&&&`, `|||`, `^^^`, `<<<`, or `>>>`, taking a pair of operands, the implementation SHALL allow `a op b` to resolve to that static member when `a` and `b` match its parameter types.
:::

:::add{key=rule.operator-member.unary kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.member.static}
Where a [type definition][term.type.definition] declares a [static member][term.member.static] named `(~-)`, `(~+)`, or `(~~~)` taking a single operand of that type, the implementation SHALL allow prefix `-a`, `+a`, or `~~~a` respectively to resolve to that static member.
:::

:::add{key=rule.operator-member.excluded kind=rule parent=sec.expressions.operators keyword="SHALL NOT" binds=term.party.program
       subject=term.member.static raises=diag.operator-member.excluded}
A program SHALL NOT declare a [static member][term.member.static] named `(=)`, `(<>)`, `(<)`, `(<=)`, `(>)`, `(>=)`, `(&&)`, `(||)`, `(::)`, `(|>)`, `(<|)`, `(>>)`, or `(<<)` on a [type definition][term.type.definition].
:::

:::add{key=rule.operator-member.lookup kind=rule parent=sec.expressions.operators keyword=SHALL binds=term.party.implementation
       subject=term.member.static}
Where `a op b` is not a built-in operation on the [static types][term.type.static] `A` of `a` and `B` of `b`, the implementation SHALL look for a matching [static member][term.member.static] `(op)` on the [type definition][term.type.definition] of `A` or `B`.
:::

:::add{key=rule.operator-member.unambiguous kind=rule parent=sec.expressions.operators keyword="SHALL NOT" binds=term.party.program
       subject=term.member.static raises=diag.operator-member.ambiguous}
A program SHALL NOT write `a op b` where the distinct [type definitions][term.type.definition] of `a` and `b` both declare a matching [static member][term.member.static] `(op)`.
:::
