---
key: spine-0068
title: Spine 68: a string as an array of characters
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** a string is treated as an array of characters that cannot be changed. The project owner's words: "Since strings are in effect an array of chars, that are immutable, we will treat it the same". The set was drafted with a string that is matched with `::` and looped over but not indexed or sliced, and whose rest is a string. It is rewritten: one rule now says a string is treated as an array, and the rules of sets 60, 62, 65 and 67 then apply to it. The rest of the set was not asked about and is treated as accepted.

**Decided 2026-12-13:** a part of a string is a string. Asked whether `s.[1..]` and the `rest` in `c :: rest` are a `string` or a `View<char>`, the project owner said "String". The set was rewritten with a `View<char>`, which is what treating a string as an array gives; three rules are added that make the part a string, each an exception to the rule for an array.

The fortieth set of the expression layer. Sets 60, 62, 65 and 67 say how an array is matched, indexed, looped over and sliced, and each left the string for later.

```
enumerable                   a value that h :: t separates into a first element and the rest   (set 60)
├─ list                      h is the first element    t is a list                              (set 59)
├─ array, view               h is the first element    t is a view                              (set 60)
└─ string                    treated as an array of its characters, not a mutable array         (this set)

on a string, as on an array:
   s.[i]                     a character                                                        (set 62)
   s.[lo..hi]                a string: the characters at those places                           (set 67, and this set)
   c :: rest                 the first character, and the string of the others                  (set 60, and this set)
   [ a; b; c ]               a string of exactly three characters                               (set 60)
   for c in s do body        once for each character                                            (set 65)
```

Where each entry comes from: set 25 for the string type and the character type; sets 60, 62, 65 and 67 for what is done to an array; `native-type-universe.md`, "char" and "string", for what the chapters write.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Is a string an enumerable? | Yes | `term.enumerable`, changed in set 60 |
| How is a string indexed, sliced and matched? | As an array of the type `array<char>` that is not a mutable array, whose elements are the scalar values of the string, in their order | `rule.string.treated-as-array` |
| May a string be indexed and sliced? | Yes | `rule.index.operand-types` and `rule.slice.operand-types`, changed in sets 62 and 67 |
| What type has a slice of a string? | `string` | `rule.string.slice-type` |
| What does a slice of a string give? | The string of the characters at the places `lo` to `hi` | `rule.string.slice-gives-string` |
| What is the rest in `c :: rest` on a string? | The string of the other characters | `rule.pattern.cons.on-string` |

**In a program.** With `let s = "世界!"`:

| Written | Gives |
|---|---|
| `s.[0]` | `'世'`, of type `char` |
| `s.[1..]` | `"界!"`, of type `string` |
| `s.[2..1]` | `""` |
| `s.[5]`, `s.[1..5]` | refused or stopped: place 5 is outside the string |
| `match s with \| c :: rest -> …` | `c` is `'世'`; `rest` is `"界!"` |
| `match s with \| [ a; b; c ] -> …` | matches: the string has three characters |
| `for c in s do …` | `'世'`, `'界'`, `'!'` |
| `s.[0] <- 'x'` | refused with `CCS8020` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `s.[i]` has the type `char` | set 62: the type of the elements of `array<char>` |
| `s.[i]` is partial, and its obligation is a required proof | set 62 |
| An empty slice of a string is the empty string, and a slice past its end is refused | set 67, as decided for an array |
| `let rec f (s: string) = match s with \| c :: rest -> f rest \| _ -> …` is accepted | `rest` is a string |
| A part of a string is compared, ordered and matched as any string is | set 48 |
| A string is not assigned to | set 62: an element is assigned only in a mutable array |
| Places count characters, and not bytes. `"é".[0]` is `'é'` | the elements are scalar values (set 25) |
| The for loop ends | a string has a last character |

**Five calls I made.**

1. **A part of a string is a `View<char>`.** This was the question of the set, and the answer was a string. It is the one place where a string is not treated as an array.
2. **`string` and `array<char>` stay two types.** A string is treated as an array in the four constructs the rule names. `"ab" = [ 'a'; 'b' ]` is refused, as a comparison of two types.
3. **Two strings are still ordered as set 48 has it,** by the first place where they differ. Two arrays are ordered by length first (set 66). So `"b" < "aa"` is `false`, and `[ 'b' ] < [ 'a'; 'a' ]` is `true`. I did not change set 48.
4. **A place is a character, and not a byte.** Set 25 says a string is a sequence of scalar values.
5. **Nothing is said on what `s.[i]` costs.** Set 25 says a string is held as UTF-8, where the character at place `i` is found by going through the ones before it. That is for the representation layer.

**Left to later sets.**

- A string made from an array of characters, and the other functions of a string. *Settled 2026-12-15 by set 219 (`String.ofChars`, `String.byteLength`, `String.charLength`, and `String.*` operations; no unqualified `String.length`).*
- `+` on strings, and a string with holes, `$"…"`.

**Found in the chapters, not resolved.**

- **In the chapters a part of a string is a string.** The decision agrees with them. `native-type-universe.md`, "string": `String.slice i len s` gives `option<string>`, and "A substring is a `memref.subview` of the same buffer".
- **The chapters loop over a string through a function.** The same chapter writes `for c in String.chars s do`, twice, and never `for c in s do`. I searched every chapter for `for c in` and `for ch in`. The type of `String.chars s` is not given.
- `expressions.md` lists `string` among what a for loop goes over (recorded in set 65).
- **No chapter indexes a string with `.[ ]`.** I searched for `s.[`, `str.[`, `name.[` and `text.[`. A note on one compilation pathway says "indexing SHALL be by codepoint", which no syntax in the chapters does.
- **A character by position has two names.** "char" writes `String.charAt 7 s`, giving `Some '世'`. "string" writes `String.tryItem i s`, giving `option<char>`. Both give an option, where an index expression is partial.

:::add{key=rule.string.treated-as-array kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.type.static.string outcome=term.array}
In an [index expression][term.expression.index], a [slice expression][term.expression.slice], a [cons pattern][term.pattern.cons] and an [array pattern][term.pattern.array], the implementation SHALL treat a value of the [string type][term.type.static.string] as an [array][term.array] of the [static type][term.type.static] `array<char>` that is not a [mutable array][term.array.mutable], whose elements are the scalar values of the string, in their order.
:::

:::add{key=rule.string.slice-type kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.slice cond=term.type.static.string outcome=term.type.static}
The implementation SHALL give the [slice expression][term.expression.slice] `e.[lo..hi]` the [static type][term.type.static] `string`, where the static type of `e` is `string`.
:::

:::relate{from=rule.string.slice-type kind=exception_to to=rule.slice.type}
:::

:::add{key=rule.string.slice-gives-string kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.expression.slice cond=term.type.static.string}
Where the [value][term.value] of the [slice expression][term.expression.slice] `e.[lo..hi]` is [demanded][term.demand] and the [static type][term.type.static] of `e` is `string`, the implementation SHALL demand `e`, then `lo`, then `hi`, and give the string of the scalar values of `e` at the places from the value of `lo` to the value of `hi`, both included and in their order, which is the empty string where `hi` is less than `lo`.
:::

:::relate{from=rule.string.slice-gives-string kind=exception_to to=rule.slice.demand}
:::

:::add{key=rule.pattern.cons.on-string kind=rule parent=sec.expressions.arrays keyword=SHALL binds=term.party.implementation
       subject=term.pattern.cons cond=term.type.static.string}
Where the [static type][term.type.static] of the value matched is `string`, the implementation SHALL treat the [cons pattern][term.pattern.cons] `p1 :: p2` as matched by a string that has at least one scalar value, whose first scalar value, as a value of the [character type][term.type.static.character], matches `p1`, and for which the string of its other scalar values, in their order, matches `p2`.
:::

:::relate{from=rule.pattern.cons.on-string kind=exception_to to=rule.pattern.cons.on-array}
:::
