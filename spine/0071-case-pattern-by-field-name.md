---
key: spine-0071
title: Spine 71: a case pattern by field name
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** Clef has the case pattern by field name. Asked whether it has it or not, the project owner said "Yes, it has it". That is the set as drafted. The rest of the set was not asked about and is treated as accepted.

The forty-third set of the expression layer. Set 53 says a field of a case can have a name, as in `Rectangle of width: float * height: float`, and nothing in the sets uses that name. This set enters the one thing that does.

```
pattern
└─ union case pattern              Point      C (p1, …, pn)      one pattern for each field, by place   (set 53)
   └─ case pattern by field name   C (f1 = p1; …; fk = pk)       a pattern for each field named
```

Where each entry comes from: set 53; `patterns.md`, "Union Case Patterns"; `type-definitions.md`, "Union Type Definitions".

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What does `C (f1 = p1; …; fk = pk)` match? | A value of the case `C` in which the element for each field named matches the pattern written for it | `rule.pattern.union-case.by-field-name.matches` |
| Must every field be named? | No | `rule.pattern.union-case.by-field-name.may-omit` |
| May a field be named that the case does not have? | No | `rule.pattern.union-case.by-field-name.field-exists` |
| May a field be named twice? | No | `rule.pattern.union-case.by-field-name.field-once` |

**In a program.** With `type Shape = Circle of radius: float | Rectangle of width: float * height: float | Point`:

| Pattern | Matches |
|---|---|
| `Rectangle (width = w; height = h)` | any `Rectangle`; `w` and `h` name its two elements |
| `Rectangle (height = h)` | any `Rectangle`; `h` names the second element |
| `Rectangle (height = h; width = w)` | any `Rectangle`: the order written need not be the order of the fields |
| `Circle (radius = 0.0)` | a `Circle` whose element is `0.0` |
| `Rectangle (depth = d)` | refused: `Rectangle` has no field `depth` |
| `Rectangle (width = a; width = b)` | refused: `width` is named twice |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| An element whose field is not named is not demanded | `rule.pattern.union-case.by-field-name.matches`: only the elements for the fields named are matched |
| The value matched must be of the union type of the case | set 53: `rule.pattern.union-case.type`, since this is a union case pattern |
| A case whose fields have no names cannot be matched this way | there is no name to write |
| The names bound are values, and are not assigned | set 61 |

**Five calls I made.**

1. **Clef has this pattern.** This is the question of the set.
2. **The fields are separated by `;`,** as the chapters write them and as a record pattern does. With `,` the pattern would read as one by place.
3. **A field may be left out.** That is what the form is for: a case with five fields is matched on one of them.
4. **Not entered: a pattern that mixes the two forms,** `Prism (w, height = h)`, and an expression that gives the fields by name.
5. **Two refusals have names and no codes.**

**Left to later sets.**

- A case written with its type before it, `Shape.Circle`.
- Whether two fields of one case may have the same name.

**Found in the chapters, not resolved.**

- **Both passages are in inherited sections.** `patterns.md`, "Union Case Patterns": "When a union case has named fields, these names may be referenced in a union case pattem", with `Rectangle (width = w; height = h)`. `type-definitions.md` gives `Prism(width=w; height=h)` for a case `Prism of width: float * float * height: float`, which leaves the field with no name out.
- **No text written for Clef uses the form.** I searched every chapter for a case followed by `(name =`. Only the two lines of the example in `patterns.md` match.
- No chapter writes a case expression with fields given by name.

:::add{key=term.pattern.union-case.by-field-name kind=term parent=term.pattern.union-case forms="case pattern by field name,case patterns by field name"}
# case pattern by field name
A [union case pattern][term.pattern.union-case] that gives a pattern for each [field][term.field] it names, and not for each field by place: `C (f1 = p1; …; fk = pk)`.
:::

:::add{key=diag.union.no-such-field kind=diagnostic parent=sec.expressions.unions code=CLEF4057}
# no such field in the case
A case pattern names a field that the case does not have.
:::

:::add{key=diag.union.field-twice kind=diagnostic parent=sec.expressions.unions code=CLEF4056}
# field of a case named twice
A case pattern names one field twice.
:::

:::add{key=rule.pattern.union-case.by-field-name.matches kind=rule parent=sec.expressions.unions keyword=SHALL binds=term.party.implementation
       subject=term.pattern.union-case.by-field-name}
To match against the [case pattern by field name][term.pattern.union-case.by-field-name] `C (f1 = p1; …; fk = pk)`, the implementation SHALL [demand][term.demand] which [case][term.type.definition.union.case] the [value][term.value] is of, take the value not to match where its case is not `C`, and otherwise match the element for each [field][term.field] named against the pattern written for it, in the order written, stop at the first that does not match, and take the value to match where every one does.
:::

:::add{key=rule.pattern.union-case.by-field-name.may-omit kind=rule parent=sec.expressions.unions keyword=MAY binds=term.party.program
       subject=term.pattern.union-case.by-field-name}
A program MAY write a [case pattern by field name][term.pattern.union-case.by-field-name] that names fewer [fields][term.field] than the [case][term.type.definition.union.case] has.
:::

:::relate{from=rule.pattern.union-case.by-field-name.may-omit kind=exception_to to=rule.union-case.argument-count}
:::

:::add{key=rule.pattern.union-case.by-field-name.field-exists kind=rule parent=sec.expressions.unions keyword="SHALL NOT" binds=term.party.program
       subject=term.pattern.union-case.by-field-name raises=diag.union.no-such-field}
A program SHALL NOT name, in a [case pattern by field name][term.pattern.union-case.by-field-name], a [field][term.field] that the [case][term.type.definition.union.case] does not have.
:::

:::add{key=rule.pattern.union-case.by-field-name.field-once kind=rule parent=sec.expressions.unions keyword="SHALL NOT" binds=term.party.program
       subject=term.pattern.union-case.by-field-name raises=diag.union.field-twice}
A program SHALL NOT name one [field][term.field] twice in a [case pattern by field name][term.pattern.union-case.by-field-name].
:::
