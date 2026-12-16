---
key: spine-0201
title: Spine 201: platform bindings, Layer 1 Sys intrinsics, and owned nullable C returns
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-15:** for an owned nullable C handle acquired under a `ResourceDescriptor` (`Some h`), source code must explicitly invoke the declared release binding on every admitted exit path (`diag.resource.unpaired-exit` if missed); the descriptor inserts zero automatic cleanup (matching `platform-bindings.md` lines 231–233; libraries may still wrap in `use`). The project owner's words: "1". The alternative considered was having the compiler automatically insert the declared release call on lexical scope exit. The other calls in this set are proposals in their wording.

Enters the three-layer platform binding architecture and owned nullable C return contract from `platform-bindings.md` (left open by sets 172 and 176):
- **Three-layer platform binding architecture:** Layer 1 **CCS Intrinsics** (`Sys.write : int -> ReadOnlyView<int> -> int -> int`, `Sys.read : int -> View<int> -> int -> int`, and `Sys.exit : int -> 'T`, operating strictly over bounded views of octet `[0..255]` elements with `0 <= count <= buf.Length` — zero denotable `nativeptr`, `voidptr`, or `NativePtr.*`, leaving file opening, closing, and path-based OS services to Layer 2), Layer 2 **Binding Libraries** (Farscape-generated `.clef` source with compile-time `<@ ... @>` metadata quotations, zero `.fbnd`), and Layer 3 **User Code**.
- **Target availability (`CCS8030`):** Layer 1 `Sys` intrinsics have no realization on `--target jsir` (no file descriptors, syscalls, or process exit); reaching a `Sys` intrinsic on JSIR is diagnosed with **`CCS8030`**.
- **Backend independence:** Generated binding source and the middle end describe boundary semantics independently of any backend dialect — never embedding LLVM dialect types or operations into bindings or middle-end contracts (MMIO and FFI contracts never force LLVM selection).
- **Owned nullable return contracts (`ResourceDescriptor`):** A C extern returning a nullable owned handle may be paired with a sibling `<name>ResourceDescriptor : Expr<ResourceDescriptor>` specifying its exact qualified Clef release declaration. Native null converts to `None` (no resource acquired); non-null converts to `Some (CHandle<'T>)`.

That brings forward one crisp ownership-ergonomics question from `platform-bindings.md` lines 231–233: once a program acquires a non-null `Some h` under a `ResourceDescriptor`, should **source code be required to explicitly call the declared release binding on every admitted exit path (the descriptor inserts no automatic cleanup)**, OR should **the compiler automatically insert the declared release call on scope exit** (like `use`, set 144)?

```
platform bindings (platform-bindings.md)
├─ Layer 1: CCS Intrinsics        Sys.write, Sys.read, Sys.exit (bounded ReadOnlyView/View buffers; zero nativeptr)
│  └─ on --target jsir            refused: CCS8030 (no syscalls / FDs in JS isolate)
├─ Layer 2: Binding Libraries     Farscape .clef + compile-time <@ ... @> descriptors; backend-independent
└─ Owned Nullable C Returns       sibling <name>ResourceDescriptor : Expr<ResourceDescriptor>
   ├─ native null -> None; non-null -> Some (CHandle<'T>)
   └─ cleanup / retirement of an acquired handle:
      ├─ explicit release call required on every admitted exit; descriptor inserts NO cleanup  (decided)
      └─ or compiler auto-inserts the declared release call on lexical scope exit (use-like)   (not chosen)
```

Where each entry comes from: `platform-bindings.md` lines 8–244; sets 6, 144, 167, 172, and 176.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| How do Layer 1 `Sys` intrinsics pass buffers without raw pointers? | Through bounded `ReadOnlyView<int>` (`Sys.write`) and `View<int>` (`Sys.read`) buffers with octet `[0..255]` elements (`0 <= count <= buf.Length`), opaque `CHandle<'T>`, and width-typed `Mmio` handles — never `nativeptr` or `voidptr`; file open/close and path-based OS APIs live in Layer 2 binding libraries | `term.platform-intrinsic`, `rule.platform-bindings.bounded-surfaces` |
| What happens if a program compiled for `--target jsir` reaches a `Sys` intrinsic? | Refused with `CCS8030` (platform intrinsic not available for target) | `rule.platform-bindings.sys-unavailable-on-jsir` |
| May generated binding source or middle-end contracts embed LLVM dialect types or ops? | No: boundary contracts and descriptors remain backend-independent; only the selected backend realizes them | `rule.platform-bindings.backend-independent` |
| How does an extern paired with a `ResourceDescriptor` map nullable C handles? | Native null converts to `None` (no resource); non-null converts to `Some (CHandle<'T>)` | `term.resource-descriptor`, `rule.platform-bindings.owned-nullable-conversion` |
| Does a `ResourceDescriptor` insert automatic cleanup on scope exit? | No: source code must explicitly call the declared release binding on every admitted exit path, retiring the handle and all aliases (`diag.resource.unpaired-exit` if missed) (decided) | `rule.platform-bindings.explicit-release-required` |

**In a program.** `Storage.mallocFirst` has sibling `mallocFirstResourceDescriptor` naming `Storage.freeFirst` as its release binding.

| Written | Outcome (Option 1: explicit release) | Outcome (Option 2: auto-inserted release) |
|---|---|---|
| `match Storage.mallocFirst () with \| None -> () \| Some h -> useBuf h; Storage.freeFirst h` | accepted: handle retired on every exit | accepted |
| `match Storage.mallocFirst () with \| None -> () \| Some h -> useBuf h` (forgets `freeFirst`) | refused (`diag.resource.unpaired-exit`): missing release | accepted (compiler inserts `Storage.freeFirst h` at arm exit) |
| `Storage.freeFirst h; Storage.freeFirst h` (double release) | refused: first release retired `h` and all aliases | refused |
| `Sys.write 1 buf n` under `--target jsir` | refused (`CCS8030`) | refused (`CCS8030`) |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `nativeptr<'T>`, `voidptr`, `nativeint`-as-pointer, and `NativePtr.*` are not in Clef and get no entry | Invariant 8 and `platform-bindings.md` line 61 |
| Under Option 1, there are zero hidden/implicit foreign calls on branch or early-return exits — every FFI release call is visible in source, and libraries can still offer a `use`-compatible wrapper (set 144) when lexical auto-release is desired | `rule.platform-bindings.explicit-release-required` and set 144 |
| Fallible close operations (such as `sqlite3_close` returning `SQLITE_BUSY`) require dependent child handles to be retired first or preserve ownership on error rather than silently discarding an unclosed handle | `platform-bindings.md` lines 217–223 |

**Four calls I made.**

1. **Keep Option 1 — explicit release pairing required on every admitted exit, with the descriptor inserting zero automatic cleanup (`platform-bindings.md` lines 231–233).** This was the question of the set, and it is decided so. Making every foreign release explicit guarantees zero hidden FFI side effects on early returns and aligns naturally with fallible close functions (`sqlite3_close`), while still allowing library authors to expose higher-level `use` wrappers (set 144) on top.
2. **Enter `CCS8030` directly from `platform-bindings.md` line 136** for unavailable Layer 1 `Sys` intrinsics on JSIR.
3. **Enter one unnamed diagnostic (`diag.resource.unpaired-exit`)** for missing release pairing (`platform-bindings.md` lines 239–240 requires refusal at commitment without naming a numeric `CCS` code).
4. **Keep `PlatformDescriptor` package/board-layering metadata schemas for a follow-up build/package set** so this set stays focused on the language-level platform-binding contract.

**The alternative, not chosen.** Have the compiler automatically insert the `ResourceDescriptor`'s declared release call whenever an acquired `Some h` leaves its lexical scope (treating every `ResourceDescriptor` return like a `use`-bound resource per set 144), eliminating manual release calls on straightforward single-scope handles at the cost of hidden FFI calls on scope exits and special handling for fallible close status codes.

**Left to later sets.**

- `PlatformDescriptor` package ownership and board/MCU layering schemas.
- Assigning a permanent diagnostic code to `diag.resource.unpaired-exit` (settled: `CLEF7021`).

**Found in the chapters, not resolved.**

- **`platform-bindings.md` line 240 requires refusal at commitment for missing cleanup or unresolved resource obligations** without assigning a numeric `CCS` code.
- **`platform-bindings.md` lines 36–55 write `fsharp`-fenced declarations using `array<int, 'n, Stack>`** (length-and-region-indexed bounded array surface) while line 249 still says *"Farscape parses C/C++ headers and generates F# binding libraries"* (legacy wording for Clef binding libraries).

:::add{key=sec.representation.platform-bindings kind=section parent=ch.representation after=sec.representation.platform-predicates}
# Platform bindings and system intrinsics
Layer 1 `Sys` intrinsics, backend-independent binding libraries, and owned nullable foreign return contracts.
:::

:::add{key=term.platform-intrinsic kind=term parent=sec.representation.platform-bindings forms="platform intrinsic,platform intrinsics"}
# platform intrinsic
A Layer 1 compiler-recognized system primitive (such as `Sys.write`, `Sys.read`, or `Sys.exit`) realized directly by the selected target backend without external binding declarations or raw pointers.
:::

:::add{key=term.resource-descriptor kind=term parent=sec.representation.platform-bindings after=term.platform-intrinsic forms="resource descriptor,resource descriptors"}
# resource descriptor
A sibling compile-time [quotation][term.expression.quotation] (`Expr<ResourceDescriptor>`) beside a foreign extern declaration that associates an owned nullable foreign return with its exact qualified Clef release declaration.
:::

:::add{key=diag.CCS8030 kind=diagnostic parent=sec.representation.platform-bindings code=CLEF7020}
# CCS8030
A platform intrinsic is reached when compiling for a target that does not provide it (such as `Sys.*` on the JSIR pathway).
:::

:::add{key=diag.resource.unpaired-exit kind=diagnostic parent=sec.representation.platform-bindings after=diag.CCS8030 code=CLEF7021}
# unpaired owned foreign resource
An owned foreign handle acquired under a resource descriptor leaves an admitted exit path without an explicit invocation of its declared release binding, or is used after release.
:::

:::add{key=rule.platform-bindings.bounded-surfaces kind=rule parent=sec.representation.platform-bindings keyword=SHALL binds=term.party.implementation
       subject=term.platform-intrinsic}
The implementation SHALL expose Layer 1 [platform intrinsics][term.platform-intrinsic] (`Sys.write : int -> ReadOnlyView<int> -> int -> int`, `Sys.read : int -> View<int> -> int -> int`, and `Sys.exit : int -> 'T`, with octet `[0..255]` buffer elements and `0 <= count <= buf.Length`) exclusively through bounded [views][term.view], opaque [C handles][term.ffi-boundary.c-handle], and width-typed MMIO handles, without introducing denotable raw-pointer types or raw-pointer arithmetic (leaving file opening, closing, and path-based OS services to Layer 2 binding libraries).
:::

:::add{key=rule.platform-bindings.sys-unavailable-on-jsir kind=rule parent=sec.representation.platform-bindings keyword="SHALL NOT" binds=term.party.program
       subject=term.platform-intrinsic cond=term.setting.compilation.target.jsir raises=diag.CCS8030}
A program compiled for the [JSIR compilation target][term.setting.compilation.target.jsir] SHALL NOT reach a Layer 1 `Sys` [platform intrinsic][term.platform-intrinsic].
:::

:::add{key=rule.platform-bindings.backend-independent kind=rule parent=sec.representation.platform-bindings keyword="SHALL NOT" binds=term.party.implementation
       subject=term.resource-descriptor}
The implementation SHALL NOT embed backend-specific dialect types, operations, or expansion plans in generated binding source, [resource descriptors][term.resource-descriptor], or middle-end boundary contracts.
:::

:::add{key=rule.platform-bindings.owned-nullable-conversion kind=rule parent=sec.representation.platform-bindings keyword=SHALL binds=term.party.implementation
       subject=term.resource-descriptor outcome=term.ffi-boundary.c-handle}
For a foreign extern paired with a [resource descriptor][term.resource-descriptor], the implementation SHALL convert a native null return to `None` (creating no owned resource) and a non-null return to `Some` of a non-null opaque [C handle][term.ffi-boundary.c-handle].
:::

:::add{key=rule.platform-bindings.explicit-release-required kind=rule parent=sec.representation.platform-bindings keyword="SHALL NOT" binds=term.party.program
       subject=term.resource-descriptor raises=diag.resource.unpaired-exit}
After a non-null acquisition governed by a [resource descriptor][term.resource-descriptor], a program SHALL NOT leave an admitted exit path without explicitly invoking the declared release binding (which retires the handle and all affected aliases, with the descriptor inserting no automatic cleanup), nor use the handle after release.
:::
