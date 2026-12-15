---
key: spine-0172
title: Spine 172: FFI boundaries and BAREWire interchange
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-14:** for uncounted NUL-terminated C string parameters, program-lifetime static string literals are borrowed zero-copy while dynamic strings or slices are automatically staged in a call-scoped `len + 1` buffer with a trailing `0x00` byte (still rejecting interior `0x00` via `CCS8424`). The project owner's words: "1". The alternative considered was forbidding implicit compiler staging and requiring explicit staging in the binding layer. The other calls in this set are proposals in their wording.

The second set of the representation and regions layer. Earlier sets excluded `null`, raw pointer types (`nativeptr`, `voidptr`, `Ptr<T>`), and runtime type tags from interior Clef (sets 23, 27, 47, 60, 145, 167). `ffi-boundary.md` and `barewire-representation.md` specify how Clef crosses to external C libraries and binary interchange formats without leaking `NULL`, raw pointers, or C strings into the interior language: Farscape generates standard `.clef` binding files paired with checked **BAREWire** descriptors (zero proprietary `.fbnd` formats, zero P/Invoke), foreign `NULL` is confined strictly to `Option<CHandle<'T>>` / `Option<FnPtr<'F>>` conversions at the boundary, `CHandle<'T>` is opaque and non-dereferenceable (even when a BAREWire layout matches), zero-copy `(ptr, count)` buffer crossings discharge four boundary proof obligations (`CCS8424`–`CCS8427`), uncounted NUL-terminated C parameters borrow static literals zero-copy and auto-stage dynamic strings in a call-scoped `len + 1` buffer, and BAREWire codecs emit untagged binary payloads with sticky `Cursor.Fault` propagation.

```
foreign boundaries & BAREWire interchange (zero interior NULL; zero raw pointers; zero .fbnd)
├─ opaque foreign handles        CHandle<'T> (non-null, non-arithmetic, non-dereferenceable), FnPtr<'F> (non-null function)
├─ NULL confined to boundary     Option<CHandle<'T>> / Option<FnPtr<'F>> <-> C NULL strictly at crossing; unannotated C defaults to Option
├─ zero-copy (ptr, count)        copies = 0; discharges extent/NUL (CCS8424), retention (CCS8425), access (CCS8426), absence (CCS8427)
├─ BAREWire interchange          zero compiler/schema tags in payloads; ULEB128/ZigZag; sticky Cursor.Fault; layout alone != access proof
├─ bodyless extern val           val name (p: T) : R with [<FidelityExtern(...)>]; no body, no let/mutable/inline
└─ dynamic string passed to uncounted NUL-terminated C parameter (e.g. open / fopen / sqlite3_open_v2)
   ├─ static literals borrowed zero-copy; dynamic strings auto-staged in call-scoped len+1 buffer (ffi-boundary.md §2.4)  (decided)
   └─ zero implicit compiler staging: only static literals zero-copy; dynamic strings staged explicitly by binding        (not chosen)
```

Where each entry comes from: `ffi-boundary.md` §§1–5; `barewire-representation.md` §§1–3; `platform-bindings.md`; sets 60, 145, and 167.

**What the set says.**

| Question | Answer | Rule |
|---|---|---|
| Where may foreign `NULL` appear? | Strictly in boundary conversions between C `NULL` and Clef `Option<CHandle<'T>>` / `Option<FnPtr<'F>>`; interior values are never null | `term.ffi-boundary`, `rule.ffi.null-confined-to-boundary` |
| May Clef code dereference, add to, or cast a `CHandle<'T>` (even with a matching BAREWire `StructDescriptor`)? | No: `CHandle<'T>` is opaque; sharing memory requires an admitted boundary projection | `term.ffi-boundary.c-handle`, `rule.ffi.handle-opaque` |
| What types may instantiate `FnPtr<'F>`? | Function types only; capturing closures require an admitted callback environment adapter (not bare `FnPtr.ofFunction`) | `term.ffi-boundary.fn-ptr`, `rule.ffi.fn-ptr-requires-function` |
| What four proof obligations govern FFI buffer crossings? | Extent & no interior `0x00` (`CCS8424`), lifetime/retention & invalidation frontiers (`CCS8425`), access exclusivity (`CCS8426`), and explicit absence contract for `None` (`CCS8427`) | `rule.ffi.buffer-extent`, `rule.ffi.buffer-retention`, `rule.ffi.buffer-access`, `rule.ffi.buffer-absence` |
| How does an uncounted NUL-terminated C parameter receive a dynamic Clef `string`? | Static literals borrow zero-copy; dynamic strings or slices stage a call-scoped `len + 1` buffer with trailing `0x00` (and reject interior `0x00` via `CCS8424`). The question of the set | `rule.ffi.uncounted-string-staging` |
| What invariants govern BAREWire payloads and cursors? | Untagged binary payloads (no compiler/type/schema tags) and sticky `Cursor.Fault` propagation with zero out-of-bounds memory access | `term.barewire`, `rule.barewire.untagged-and-sticky` |

**In a program.**

```clef
[<FidelityExtern("libc", "write")>]
val cWrite (fd: int) ([<CountedBy("n")>] buf: ReadOnlyView<byte>) (n: int) : int

[<FidelityExtern("libc", "open")>]
val cOpen ([<NullTerminated>] path: string) (flags: int) : int
```

| Written | Outcome |
|---|---|
| `cWrite fd view view.Length` | accepted: zero-copy `(ptr, count)` crossing (`copies = 0`) |
| `cWrite fd view (view.Length + 1)` | refused (`CCS8424`): count exceeds backing extent |
| `cOpen "/etc/hosts" 0` | accepted: static literal borrowed zero-copy (trailing `0x00` in static pool) |
| `cOpen dynamicPath 0` | accepted under Option 1: call-scoped `len + 1` staging with trailing `0x00` (`CCS8424` if interior `0x00` unexcluded) |
| `let h : CHandle<Sqlite3> = ... in h + 1` or casting `h` to `View<byte>` | refused: `CHandle<'T>` is opaque and non-dereferenceable |
| `FnPtr<int>` | refused: type argument to `FnPtr` must be a function type |
| passing `None` to an optional foreign buffer without a `BufferAbsenceContract` | refused (`CCS8427`) |
| retaining a stack buffer across a call via `SQLITE_STATIC` past stack exit | refused (`CCS8425`): backing storage does not dominate retention interval |

**What follows, with no rule here.**

| Fact | From |
|---|---|
| `.fbnd` sidecar files, `DllImport`, `nativeptr`, `voidptr`, `CString`, and `FnPtr.fromSymbol` are not in Clef and get no entries | Invariant 8 (`ffi-boundary.md` §§1, 3.2, 5.3) |
| Unannotated C pointer parameters and return types default conservatively to `Option<CHandle<'T>>` / `Option<FnPtr<'F>>` in Farscape | `ffi-boundary.md` §5.2 |
| Foreign-extern declarations in module implementations use bodyless `val` with `[<FidelityExtern(...)>]`, never `let` with a placeholder body | `ffi-boundary.md` §5.3 |
| BAREWire sub-slicing never widens bounds or access permissions (`ReadOnly` sub-slices still refuse writes with `CCS8020`) | `barewire-representation.md` §3 item 3 and set 145 |

**Four calls I made.**

1. **Auto-stage dynamic strings in a call-scoped `len + 1` buffer for uncounted NUL-terminated C parameters while borrowing static literals zero-copy.** This is the question of the set, matching `ffi-boundary.md` §2.4 item 5 verbatim. It keeps calls like `cOpen path flags` ergonomic and safe without introducing a `CString` type into Clef, while still failing closed on interior `0x00` (`CCS8424`) and keeping zero-copy for all `(ptr, count)` APIs and static string literals.
2. **Enter `CCS8424`–`CCS8427`** directly from `ffi-boundary.md` §5.6 for the four buffer crossing obligations (extent/NUL, retention, access, absence).
3. **Enter one unnamed diagnostic (`diag.ffi.handle-misuse`)** for invalid `CHandle` / `FnPtr` operations, leaving native callback table diagnostics (`CCS8418`–`CCS8423`) and `FnPtr.ofExtern` / `FnPtr.ofFunction` details to follow-up sets.
4. **Combine FFI boundary and BAREWire core invariants in one section (`sec.representation.boundaries`)** so the rule "layout facts are not access or ownership proofs" sits directly next to both `CHandle` opacity and BAREWire descriptors.

**The alternative.** Forbid implicit compiler stack staging for uncounted NUL-terminated C parameters: allow zero-copy borrowing for static literals proven NUL-free, and require dynamic strings to be staged explicitly by the binding layer (so the compiler never silently allocates a `len + 1` stack copy at an FFI call site).

**Left to later sets.**

- Native callback tables (`REC-TABLE`, `CCS8418`–`CCS8423`) and callback environment adapters (`void*` userdata + destroy hook).
- JavaScript boundary semantics (`javascript-boundary.md`: 3-state absence `null`/`undefined`/present and host promise rejections).
- BAREWire framing envelopes (`Hello`, correlation IDs) and axis-stride reconciliation (`CCS8565`, `CCS8567`).
- Non-function `[<FidelityExtern>]` value-form externs (allowed on JS host singletons, currently rejected fail-closed on C FFI).

**Found in the chapters, not resolved.**

- **`ffi-boundary.md` §5.3 rejects non-function C data-symbol externs fail-closed** while permitting value-form `val name : Type` for JS host singletons.
- **`ffi-boundary.md` §2.4 item 5 specifies automatic call-scoped `len + 1` staging for dynamic strings** crossing uncounted NUL-terminated C parameters, matching Option 1.

:::add{key=sec.representation.boundaries kind=section parent=ch.representation after=sec.representation.regions}
# Foreign boundaries and BAREWire interchange
Opaque foreign handles, boundary null confinement, zero-copy buffer proof obligations, and untagged binary interchange.
:::

:::add{key=term.ffi-boundary kind=term parent=sec.representation.boundaries forms="FFI boundary,FFI boundaries,foreign boundary"}
# FFI boundary
The interface between interior Clef code and an external C runtime or library, expressed through standard `.clef` extern declarations and checked boundary contracts.
:::

:::add{key=term.ffi-boundary.c-handle kind=term parent=term.ffi-boundary forms="C handle,C handles,CHandle"}
# C handle
An opaque, non-null, non-arithmetic, non-dereferenceable handle `CHandle<'T>` carrying a foreign pointer across an [FFI boundary][term.ffi-boundary].
:::

:::add{key=term.ffi-boundary.fn-ptr kind=term parent=term.ffi-boundary after=term.ffi-boundary.c-handle forms="function pointer,function pointers,FnPtr"}
# function pointer
A non-null typed native callable entry `FnPtr<'F>` admitted across an [FFI boundary][term.ffi-boundary] under a declared calling convention and lifetime contract.
:::

:::add{key=term.barewire kind=term parent=sec.representation.boundaries after=term.ffi-boundary forms="BAREWire,BAREWire descriptor,BAREWire descriptors"}
# BAREWire
Clef's zero-tag binary representation, framing, schema, bounded memory-view, and platform-descriptor interchange contract.
:::

:::add{key=diag.CCS8424 kind=diagnostic parent=sec.representation.boundaries code=CLEF7004}
# CCS8424
An FFI buffer crossing fails its extent bound (`0 <= count <= extent`), target integer-width exactness, or exclusion of interior `0x00` bytes on an uncounted NUL-terminated string.
:::

:::add{key=diag.CCS8425 kind=diagnostic parent=sec.representation.boundaries after=diag.CCS8424 code=CLEF7005}
# CCS8425
A zero-copy FFI buffer's backing storage does not dominate a declared foreign retention interval, or a borrowed foreign view is used past its owner invalidation frontier.
:::

:::add{key=diag.CCS8426 kind=diagnostic parent=sec.representation.boundaries after=diag.CCS8425 code=CLEF7006}
# CCS8426
Concurrent or aliased mutation conflicts with the declared `ReadOnly` or `ReadWrite` access discipline of an FFI buffer crossing.
:::

:::add{key=diag.CCS8427 kind=diagnostic parent=sec.representation.boundaries after=diag.CCS8426 code=CLEF7007}
# CCS8427
`None` is passed to an optional foreign buffer parameter without an admitted absence contract.
:::

:::add{key=diag.ffi.handle-misuse kind=diagnostic parent=sec.representation.boundaries after=diag.CCS8427 code=CLEF7008}
# invalid foreign handle or function pointer use
A program attempts arithmetic, dereferencing, or unchecked conversion on `CHandle<'T>`, or instantiates or forms `FnPtr<'F>` illegally.
:::

:::add{key=rule.ffi.null-confined-to-boundary kind=rule parent=sec.representation.boundaries keyword="SHALL NOT" binds=term.party.implementation
       subject=term.ffi-boundary}
The implementation SHALL NOT admit a null state inside interior Clef values (`CHandle<'T>`, `FnPtr<'F>`, `string`, `array<'T>`, or [views][term.view]); foreign `NULL` converts to and from `Option` strictly at the [FFI boundary][term.ffi-boundary].
:::

:::add{key=rule.ffi.handle-opaque kind=rule parent=sec.representation.boundaries keyword="SHALL NOT" binds=term.party.program
       subject=term.ffi-boundary.c-handle raises=diag.ffi.handle-misuse}
A program SHALL NOT perform pointer arithmetic on, dereference, or convert a [C handle][term.ffi-boundary.c-handle] to an integer or [view][term.view] without an admitted boundary projection, even where a matching [BAREWire descriptor][term.barewire] exists.
:::

:::add{key=rule.ffi.fn-ptr-requires-function kind=rule parent=sec.representation.boundaries keyword="SHALL NOT" binds=term.party.program
       subject=term.ffi-boundary.fn-ptr raises=diag.ffi.handle-misuse}
A program SHALL NOT instantiate a [function pointer][term.ffi-boundary.fn-ptr] `FnPtr<'F>` with a [static type][term.type.static] that is not a [function type][term.type.static.function], or form one from a capturing closure without an admitted callback environment adapter.
:::

:::add{key=rule.ffi.buffer-extent kind=rule parent=sec.representation.boundaries keyword="SHALL NOT" binds=term.party.program
       subject=term.ffi-boundary raises=diag.CCS8424}
A program SHALL NOT cross an [FFI boundary][term.ffi-boundary] with a buffer whose count exceeds its backing extent or whose uncounted NUL-terminated string contains an interior `0x00` byte.
:::

:::add{key=rule.ffi.buffer-retention kind=rule parent=sec.representation.boundaries keyword="SHALL NOT" binds=term.party.program
       subject=term.ffi-boundary raises=diag.CCS8425}
A program SHALL NOT allow a foreign call to retain a zero-copy buffer past the lifetime of its backing [memory region][term.region] or use a borrowed foreign [view][term.view] past its owner invalidation frontier.
:::

:::add{key=rule.ffi.buffer-access kind=rule parent=sec.representation.boundaries keyword="SHALL NOT" binds=term.party.program
       subject=term.ffi-boundary raises=diag.CCS8426}
A program SHALL NOT cross an [FFI boundary][term.ffi-boundary] with conflicting concurrent or aliased mutation violating the buffer's [access kind][term.access-kind].
:::

:::add{key=rule.ffi.buffer-absence kind=rule parent=sec.representation.boundaries keyword="SHALL NOT" binds=term.party.program
       subject=term.ffi-boundary raises=diag.CCS8427}
A program SHALL NOT pass `None` to an optional foreign buffer parameter at an [FFI boundary][term.ffi-boundary] without an admitted absence contract.
:::

:::add{key=rule.ffi.uncounted-string-staging kind=rule parent=sec.representation.boundaries keyword=SHALL binds=term.party.implementation
       subject=term.ffi-boundary}
Where a `string` crosses an [FFI boundary][term.ffi-boundary] to an uncounted NUL-terminated C parameter, the implementation SHALL borrow a program-lifetime static literal zero-copy and stage a dynamic string or slice in a call-scoped `len + 1` buffer with a trailing `0x00` byte.
:::

:::add{key=rule.barewire.untagged-and-sticky kind=rule parent=sec.representation.boundaries keyword=SHALL binds=term.party.implementation
       subject=term.barewire}
The implementation SHALL encode [BAREWire][term.barewire] payloads without compiler type or schema tags and propagate any out-of-bounds cursor fault monotonically without reading or writing out-of-bounds memory.
:::
