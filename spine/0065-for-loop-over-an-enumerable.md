---
key: spine-0065
title: Spine 65: the for loop over an enumerable
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-13:** yes. The tail of `e1 :: e2` is evaluated when the list is made, so every list has an end. The alternative considered left the tail waiting like any other element. The rest of the set was not asked about and is treated as accepted.

The thirty-seventh set of the expression layer. Set 41 entered the for loop over a range, and left the loop over a collection to the sets that enter collections. Sets 59 and 60 entered the list, the array and the view, and one word for the three: enumerable. This set enters the loop over one. It also has to say whether a list always has an end.

```
expression
└─ loop                                                             (set 41)
   └─ for loop
      ├─ over a range          for i in 1 .. 10 do body             (set 41)
      └─ over an enumerable    for p in xs do body      xs a list, an array or a view
```

Where each entry comes from: `expressions.md`, "Sequence Iteration Expressions"; `list-operations-representation.md` §3.1; sets 41, 59, 60 and 61.

**The loop is written out with the cons pattern.** `for p in xs do body`, where `xs` is an enumerable, is

```
match xs with
| h :: t ->
    (match h with
     | p -> body
     | _ -> ());
    for p in t do body
| _ -> ()
```

where `h` and `t` are names the program cannot write. So everything about the loop follows from what sets 59 to 61 say of `h :: t`.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| What is `for p in xs do body` over an enumerable? | The match written above | `rule.for.enumerable.is-match` |
| When is the tail of `e1 :: e2` evaluated? | When the cons expression is | `rule.cons.tail-evaluated` |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| The elements are visited in order, first to last | set 60 and set 59: `h` is the first element |
| The loop has the unit type | set 41: `rule.for.type-is-unit` |
| A name in `p` is a value. Over a mutable array it is what the element held when the loop reached it | set 61 |
| `for x in a do x <- 0` is refused, `CCS8020` | set 61: a name from a pattern is not mutable storage |
| An assignment in `body` to an element not yet reached is seen when the loop reaches it | set 61: the element is read when the pattern is matched |
| An element that does not match `p` is skipped | the arm `_ -> ()` above |
| Over an array or a view, no element is copied and no new array is made | set 60: `t` is a view |
| Every list has an end, and so a for loop over an enumerable ends where each evaluation of `body` does | `rule.cons.tail-evaluated`: a list with no end would never finish being made |
| The first element of `e1 :: e2` still waits, where `e1` is pure and reads none | sets 45, 63 and 64 |

**In a program.**

```
let a = mutable [1; 2; 3]

for x in a do
    a.[2] <- 0          // seen when the loop reaches place 2
    print x             // prints 1, 2, 0

for Some v in [ Some 1; None; Some 3 ] do
    print v             // prints 1, 3: the None is skipped
```

**Five calls I made.**

1. **The tail of a cons is evaluated when the cons is made.** This is the question of the set. Without it a list need not have an end.
2. **The loop is defined by the cons pattern.** One rule, and no separate account of visiting an array and visiting a list. The chapter defines it by an enumerator with `MoveNext` and `Current`, which are members; members are not entered.
3. **An element that does not match the pattern is skipped.** The chapter says so: its rewriting has the arm `| _ -> ()`. The other choice is to treat the loop as partial, as a match that is not exhaustive is.
4. **A loop over an enumerable ends by its form,** as a loop over a range does. That follows from call 1.
5. **Not entered:** a loop over a string or a seq, with those; `invariant` and `decreases` on this loop, which set 41 gives for a range and a while loop only.

**Left to later sets.**

- A for loop over a string and over a seq.
- `invariant` on a for loop over an enumerable: what is true before each element.
- A type that a program defines and a for loop goes over.

**Found in the chapters, not resolved.**

- **By the sets as they stood, a list could have no end.** Set 45 says an expression is not evaluated for being made an element. The tail of `x :: rest` is an element. So `let rec from n = n :: from (n + 1)` made a list with no last element, of which only what a program asked for was ever made. Nothing in sets 59 to 64 changes that: `from (n + 1)` is pure and reads nothing.
- **The chapters treat a list as having an end.** `list-operations-representation.md` §3.1 places a new node "in the arena hosting the tail argument", which needs the tail to exist. `List.length` and `List.rev` are folds over the whole list. `seq-representation.md` is where elements are made on demand.
- "Default Demand and Sharing" says a case test demands "a union's tag without thereby demanding every payload", with no exception for the tail of a list.
- The chapter's list of what a for loop goes over is "`array<'T>`, `list<'T>`, `seq<'T>`, `string`", and anything with a `GetEnumerator` member. It does not name a view.

:::add{key=rule.cons.tail-evaluated kind=rule parent=sec.expressions.lists keyword=SHALL binds=term.party.implementation
       subject=term.expression.union-case.cons}
Where the [value][term.value] of the [cons expression][term.expression.union-case.cons] `e1 :: e2` is [demanded][term.demand], the implementation SHALL demand `e2` before it gives the list.
:::

:::relate{from=rule.cons.tail-evaluated kind=exception_to to=rule.demand.not-evaluated-for-being-an-element}
:::

:::add{key=rule.for.enumerable.is-match kind=rule parent=sec.expressions.loops keyword=SHALL binds=term.party.implementation
       subject=term.expression.loop.for cond=term.enumerable}
Where `xs` is an [enumerable][term.enumerable], the implementation SHALL treat the [for loop][term.expression.loop.for] `for p in xs do body` as `match xs with | h :: t -> (match h with | p -> body | _ -> ()); for p in t do body | _ -> ()`, where `h :: t` is a [cons pattern][term.pattern.cons] and `h` and `t` are names the program cannot write.
:::
