---
title: "Program Structure and Execution"
weight: 500
category: Semantics
status: normative
---

> **Clef Note**: Clef programs do not use CLI assemblies. The native AOT pathway compiles source to native binaries, with dependencies resolved at compile time from source packages or pre-compiled native libraries. Native interactive execution follows the same semantic and lowering contracts before LLVM JIT invocation; see [Interactive Development](interactive-development.md).

A Clef project comprises implementation files (`.clef`) and library dependencies specified in the project file (`.fidproj`). Implementation files MAY be presented to the compiler in any order; CCS computes the compilation order from a syntactic dependency analysis (see [§](program-structure.md#compilation-pipeline)). There are no separate signature files, including F# `.fsi` files; module signatures, when present, are declared inline (see [§](namespace-and-module-signatures.md)).

```fsgrammar
implementation-file :=
    namespace-decl-group ... namespace-decl-group
    named-module
    anonymous-module

named-module :=
    module long-ident module-elems

anonymous-module :=
    module-elems
```

Module signatures may appear inline using the form:

```fsgrammar
signature-decl :=
    signature long-ident? = module-signature-body
    -- inline module signature (placed before the module it describes)
```

The set of implementation files is checked as follows.

1. **Initial environment**. Form an initial environment `env0` by adding all library dependencies in the order specified in the project file. For each dependency, add the top-level types, modules, and namespaces to the environment.

   > **NORMATIVE**: Library imports SHALL be additive only. Clef rejects `[<AutoOpen>]` rather than using it to inject names. A library module's accessible contents become available by unqualified name through an explicit `open` declaration in the consuming lexical scope; they can also be referenced by a qualified path without an `open`.

   > **Clef Note**: The native standard library is automatically included and provides the core types (`string`, `option`, `int`, etc.) with native semantics. See [Native Type Mappings](native-type-mappings.md).

2. **Dependency analysis**. CCS computes the topological order of all implementation files by syntactic dependency analysis (see [§](program-structure.md#compilation-pipeline)). The result is a sequence of compilation units, where each compilation unit is either a single file or a strongly-connected component (a set of files with mutually-recursive references, processed as a single dependency group).

3. **Type checking**. For each compilation unit, in topological order:
    - Check the unit against the current environment `env_{i-1}`, including any inline signatures, to produce the elaborated namespace declaration groups `Impl_unit` and inferred signature `Sig_unit`.
    - If the unit declares an inline `signature ... end` block for a module, check the implementation against the signature ([§](namespace-and-module-signatures.md#signature-conformance)).
    - Add `Impl_unit` (constrained by `Sig_unit` if present) to `env_{i-1}` to produce `env_i`, which becomes the environment for the next compilation unit.

> **NORMATIVE**: There is no concept of "compilation order" that the developer SHALL declare. CCS computes the order from the syntactic dependency graph. Mutually-recursive groups are processed as a single unit; CCS exposes the strongly-connected component structure for inspection and policy enforcement.

### Differential Interface Cutoff

An implementation-body edit to a module constrained by its immediately preceding
inline `signature ... end` block SHALL cut off downstream module and `.fidproj`
package re-elaboration when the signature surface and the `CallableInterfaceDigest`
of each exposed declaration remain unchanged, subject to the complete dependency
and specialization requirements of [Program Hypergraph §5.1](program-hypergraph.md#51-scoped-re-evaluation-and-witness-authorization).
The digest includes `ValueRepresentation`, `PassBy`, alignment, escape and arena
boundaries, and exported contract premises. No separate interface file or on-disk
intermediate build artifact SHALL be required for this cutoff.

An [abstract type signature](namespace-and-module-signatures.md#abstract-type-signatures)
such as `type Handle` without `=` SHALL conceal source constructors and fields.
Its lowered `ValueRepresentation`, `PassBy`, and alignment SHALL nevertheless
be included in `CallableInterfaceDigest`; physical changes SHALL propagate to
native ABI and layout consumers without exposing source-level implementation
details, and SHALL satisfy `PremiseBreak = 0` under [Program Hypergraph §5.1](program-hypergraph.md#51-scoped-re-evaluation-and-witness-authorization).

## Implementation Files

Implementation files consist of one or more namespace declaration groups. For example:

```fsharp
namespace MyCompany.MyOtherLibrary

    type MyType() =
        let x = 1
        member v.P = x + 2

    module MyInnerModule =
        let myValue = 1

namespace MyCompany. MyOtherLibrary.Collections

    type MyCollection(x : int) =
        member v.P = x
```

An implementation file that begins with a `module` declaration defines a single namespace declaration
group with one module. For example:

```fsharp
module MyCompany.MyLibrary.MyModule

let x = 1
```

is equivalent to:

```fsharp
namespace MyCompany.MyLibrary

module MyModule =
    let x = 1
```

The final identifier in the `long-ident` that follows the `module` keyword is interpreted as the module
name, and the preceding identifiers are interpreted as the namespace.

_Anonymous implementation files_ do not have either a leading `module` or `namespace` declaration.
Within an implementation group for an executable image, only the last file may
be anonymous. An anonymous implementation file contains module definitions that are implicitly
placed in a module. The name of the module is generated from the name of the source file by
capitalizing the first letter and removing the filename extension. If the filename contains characters
that are not valid in a Clef identifier, the resulting module name is unusable and a warning occurs.

Given an initial environment `env0`, an implementation file is checked as follows:

- Create a new constraint solving context.
- Check the namespace declaration groups in the file against the existing environment `envi-1` and
    incrementally add them to the environment ([§](namespaces-and-modules.md#namespace-declaration-groups)) to create a new environment `envi`.
- Apply default solutions to any remaining type inference variables that include `default`
    constraints. The defaults are applied in the order that the type variables appear in the type-
    annotated text of the checked namespace declaration groups.
- Check the inferred signature of the implementation file against any required signature by using
    _Signature Conformance_ ([§](namespace-and-module-signatures.md#signature-conformance)). The resulting signature of an implementation file is the required
    signature, if it is present; otherwise it is the inferred signature.
- Report a “value restriction” error if the resulting signature of any item that is not a member,
    constructor, function, or type function contains any free inference type variables.
- Choose solutions for any remaining type inference variables in the elaborated form of an
    expression. Process any remaining type variables in the elaborated form from left-to-right to
    find a minimal type solution that is consistent with constraints on the type variable. If no unique
    minimal solution exists for a type variable, report an error.

The result of checking an implementation file is a set of elaborated namespace declaration groups.

## Inline Module Signatures

Clef has no separate signature files (see [§](namespace-and-module-signatures.md)). A module's public
surface, when constrained, is given by an inline `signature ... end` block placed immediately before
the `module` declaration it describes. The block belongs to the same implementation file and is
checked together with that file; its grammar is given in
[§](namespace-and-module-signatures.md#signature-elements).

When a compilation unit contains an inline signature for a module, the implementation is checked
against it by _Signature Conformance_
([§](namespace-and-module-signatures.md#signature-conformance)): the resulting signature of the module
is the declared signature when one is present, and otherwise the signature inferred from the
implementation. A type exposed by name only in the signature is abstract to other modules; a type
exposed with its representation reveals that representation (see
[§](namespace-and-module-signatures.md#abstract-type-signatures)).

## Script Files

Clef script files use the `.clefx` extension and are processed by `clefx`, as
specified in [Interactive Development](interactive-development.md#script-files).

The Composer compiler defines the `FIDELITY` compilation symbol for native compilation. The `COMPILED` symbol is also defined for compatibility.

## Compiler Directives

_Compiler directives_ are declarations in non-nested modules or namespace declaration groups in the following form:

```fsgrammar
# id string ... string
```

The lexical preprocessor directives `#if`, `#else`, `#endif` are similar to compiler directives. For details, see [§](lexical-analysis.md#conditional-compilation).

The following directive applies to implementation files:

| Directive | Example | Short Description |
| --- | --- | --- |
| `#nowarn` | `#nowarn "54"` | Turns off the specified warning within this lexical scope. |

> **Clef Note**: The F# `#r` directive references assemblies and is not a Clef dependency mechanism. Project dependencies are specified in `.fidproj`.

## Program Execution

> **Clef Note**: The native AOT pathway executes Clef as a standalone native binary. Native interactive execution uses LLVM JIT code through the same semantic and lowering contracts; neither pathway executes Clef as CLI assemblies or gives its values CLR garbage-collection semantics. The compiler host may itself run on .NET. Memory management is deterministic and controlled by the compiler: each value's storage is chosen at compile time by its lifetime class under the four-point lifetime lattice (scope-bounded to the stack, region-bounded to a region, program-lifetime to static storage, genuinely-dynamic to the heap), specified in [Closure Representation §3.3](closure-representation.md) and given its region-storage form in [Memory Regions](memory-regions.md). On a target without a heap, only the scope-bounded and program-lifetime classes have a home, and a value that classifies as dynamic is a compile-time lifetime error rather than a silent allocation.
>
> On the JSIR pathway ([Backend Lowering Architecture](backend-lowering-architecture.md)), the artifact is a JavaScript module executed by a host runtime that supplies JIT compilation and garbage collection. The lifetime lattice still classifies every value at design time; the host collector realizes reclamation. The clauses of this chapter that presume a native binary are scoped to the native pathways; the JSIR-pathway entry contract is the module-export mode below.

Execution begins through the entry selected by the target's startup contract,
whether the target uses an operating-system loader or freestanding bring-up.
The program uses the functions and values admitted in its semantic graph.

### Module-Level Bindings and Execution of Static Initializers

Ordinary module-level value bindings obey Clef's [Default Demand and Sharing](expressions.md#default-demand-and-sharing) rule: they are **lazy by default with call-by-need sharing**, not evaluated eagerly at program startup.

- An ordinary module-level `let x = expr` binding SHALL NOT be forced at program startup or module load. If `x` is never demanded, `expr` SHALL NOT execute.
- On the first demand of `x`, `expr` is evaluated once and its result is memoized; every subsequent demand of `x` returns the cached result without replaying `expr`.
- Pure initialization constant expressions (defined below) have no observable initialization and MAY be constant-folded inline with zero runtime memoization storage.

Each implementation file may also contain a _static initializer_ consisting **only** of explicit eager startup frontiers:

- Module-level bindings whose top-level initializer is an explicit [eager expression](expressions.md#eager-expressions) `let x = eager expr` (including transparent parentheses, `begin`/`end`, or type annotations around `eager expr`). The startup initializer demands `expr` once in compilation order and stores its shared result so later demands of `x` reuse that result without replaying `expr`.
- Explicit top-level sequential `do expr` declarations in an active implementation unit.

In Clef, static initialization of explicit eager frontiers is deterministic and occurs at program startup:

- For executables with an explicit entry point function, the static initializers (explicit `let x = eager expr` and top-level `do` frontiers) of all active implementation units execute in compilation order before the entry point function is called.
- For executables with an implicit entry point, the static initializer for the last file is the body of the implicit entry point function.

> **Clef Note**: Module-level bindings are **call-by-need by default** and do not run at startup unless explicitly marked `eager` (or written as top-level `do`). Explicit startup frontiers remain deterministic and run in compilation order before the entry point, preserving predictable startup behavior for embedded and real-time systems without forcing unused or deferred module values.

At startup, the static initializer evaluates, in compilation order, only the explicit eager startup frontiers in each active file (including those in nested modules). Ordinary module-level `let x = expr` bindings without `eager` are deferred until first demand and memoized on first demand.

The executable's own implementation files are active units. Importing library
declarations into the checking environment does not alone activate their runtime
initializers. An executable demand for a dependency's module-level value or
function activates that implementation unit, including its explicit eager
startup initializers. Their dependencies can activate further units; Baker settles this
closure before startup. Type references and platform descriptor inspection alone
do not establish executable demand. A dependency unit's unknown explicit startup
effects cannot be discarded once that unit is active.

The PHG retains the compilation-unit roots, activation dependencies, ordered
explicit startup initializer occurrences, call-by-need module value bindings, and
the call to the source entry. These are available to design-time tooling,
including when native prerequisites remain pending.
Alex witnesses the settled startup body and per-binding call-by-need memoization.
Storage authority, layout, capacity and residence remain separate obligations; an
initialization-order proof does not supply any of them.

Each invocation of a callable is bounded below by the phase of the callable's
construction and by the phase of the call through which that invocation is
reached. A callable may be reached through several calls; an
initialization-order proof SHALL account for every path separately, each under
its own bound, and SHALL NOT let one path's bound stand for another. A callable
constructed in the entry's body, or in code reached only through the entry
call, is not invoked during startup. Code reached both from a static
initializer and from the entry is bounded path by path: the invocations reached
through the initializer are bounded by that initializer's phase, and only those
reached through the entry by the entry's. Where the invoking code is a declared
boundary whose source body contains no invocation, the boundary's declared
activation is contract evidence with identified provenance
([Conformance §6.1](conformance.md)); an initialization-order proof MAY rely on
it as a recorded premise and SHALL NOT report it as established activation,
residence or lifetime.

The following definitions in modules never require runtime memoization or startup initialization (they are pure compile-time / constant definitions):

- Function definitions
- Type function definitions
- Literal definitions
- Value definitions that are generalized to have one or more type variables
- Non-mutable values that are bound to an _initialization constant expression_, which is an expression whose elaborated form is one of the following:
  - A simple constant expression.
  - A compile-time layout observation whose required type and platform facts have settled.
  - A let expression where the constituent expressions are initialization constant expressions.
  - A match expression where the input is an initialization constant expression, each case is a test against a constant, and each target is an initialization constant expression.
  - A use of one of the unary or binary operators `=`, `<>`, `<`, `>`, `<=`, `>=`, `+`, `-`, `*`, `<<<`, `>>>`, `|||`, `&&&`, `^^^`, `~~~`, `enum<_>`, `not`, `compare`, prefix `-`, and prefix `+` on one or two arguments, respectively. The arguments themselves must be initialization constant expressions, but cannot be operations on decimals or strings.
  - A use of a `let literal` value.
  - A use of a case from an enumeration type.
  - A `ReadOnly` scalar integer-backed array literal `[ c1; ...; cn ]` whose elements are initialization constant integer/bool/char/enum expressions, empty `[]`, or the built-in `list<'T>` `Empty` sentinel (`Flash`, zero call-by-need memo cell; dynamic `[ ... ]`, `mutable [ ... ]`, and non-scalar module-level arrays use call-by-need by default unless marked `eager`).
  - A use of a value that is defined in the same compilation unit and does not have observable initialization.

The startup activation evaluates each explicit eager startup frontier once before
calling the source entry. Ordinary non-constant module-level bindings evaluate
lazily on first demand with call-by-need memoization (once per process on Native
AOT; once per module instantiation on JSIR). Worker launch or hardware access
during startup or first-demand initialization requires its own ordering,
capability and lifetime obligations.

> **Clef Note (JSIR pathway)**: On the JSIR pathway, explicit eager static initializers (`let x = eager expr` / top-level `do`) and `[<JsExportDefault>]` values evaluate at module evaluation, once per host instantiation of the module. Ordinary module-level `let x = expr` bindings are emitted as call-by-need memoized thunks whose cache is scoped to that host instantiation. An isolate host MAY instantiate the module many times over a deployment's life and MAY restrict what module-evaluation code is permitted to do. "Once at program startup" and "once per process" therefore read as "once per instantiation" on this pathway, in compilation order as on every other pathway, and a program SHALL NOT rely on an initializer executing exactly once per logical deployment.

For example, in this module:

```fsharp
module LibraryModule
let eagerBanner = eager (printfn "startup"; 1)
let deferredData = (printfn "demanded"; 42)
```

If an active executable references `LibraryModule`, `eagerBanner` runs during startup before the entry point and prints `"startup"` once; `deferredData` does **not** run until first demanded, prints `"demanded"` on its first access, and returns the cached `42` on subsequent accesses without printing again.

All of the following represent definitions that do not require runtime memoization because they are initialization constant expressions:

```fsharp
let x = DayOfWeek.Friday
let x = 1.0
let x = "two"
let x = enum<DayOfWeek>(0)
let x = 1 + 1
let x : int list = Empty
let ys : int array = [ 1; 2; 3 ]
let x : int option = None
let x = compare 1 1
let x = match true with true -> 1 | false -> 2
let x = true && true
let x = 42 >>> 2
let x = Unchecked.defaultof<int>
let x = Unchecked.defaultof<string>
let x = sizeof<int>
```

### Explicit Entry Point

The last file that is specified in the compilation order for an executable file may contain an explicit entry point. The entry point is indicated by annotating a function in a module with `EntryPoint` attribute:

- The `EntryPoint` attribute applies only to a "let"-bound function in a module. The function cannot be a member.
- This attribute can apply to only one function, and the function must be the last declaration in the last file processed. The function may be in a nested module.
- The function is asserted to have type `array<string> -> int` before type checking. If the assertion fails, an error occurs.
- At startup, the entry point is passed one argument: an array that contains the command-line arguments passed to the program (excluding the program name).

The function becomes the entry point to the program. At startup, Clef executes all explicit eager static initializers in compilation order, then evaluates the body of the entry point function.

> **Clef Note**: The entry point function's return value becomes the process exit code. A return value of 0 indicates success; non-zero values indicate errors. For freestanding (no-OS) targets, the return value may be ignored or handled by the runtime stub.

#### Entry Point Modes

Clef supports multiple entry point modes, specified via `output_kind` in the project file. The entry convention is target-specific: the symbol the platform hands control to, and the way the program terminates, are fixed by the target's ABI, not by a single universal freestanding form.

| Mode | Entry Symbol | libc Required | Description |
|------|-------------|---------------|-------------|
| **Console** | `main` | Yes | Standard mode; libc provides `_start` which calls user's `main` |
| **Freestanding (hosted ELF)** | `_start` | No | Hosted OS (Linux/ELF) without libc; compiler generates a `_start` wrapper that terminates via the exit syscall |
| **Freestanding (bare-metal)** | reset vector | No | Bare metal (for example a thumbv8m/M33 target); the platform enters at the reset-vector entry, there is no `_start` and no exit syscall, and termination is a halt |
| **Module export (JSIR pathway)** | exported bindings | No | The artifact is a JavaScript module; the host invokes exported handler functions and instantiates exported classes; there is no process entry and no exit code |
| **Library** | None | Optional | Shared library with exported symbols |

#### Freestanding Entry Point Generation

Freestanding builds (`output_kind = "freestanding"`) run without libc, so the compiler supplies the entry itself. What that entry looks like is fixed by the target: a hosted OS that loads an ELF image and services syscalls hands control to a `_start` symbol and expects an exit syscall to terminate; a bare-metal target has neither. The two cases below are the ends of that range.

**Hosted ELF (Linux/ELF freestanding).** On a hosted OS that loads an ELF image without libc, the compiler generates a `_start` wrapper function that:

1. Creates an empty `string array`
2. Calls the user's `main` function with this argument
3. Calls `Sys.exit` with the return value

The generated `_start` has F# type `unit -> unit`:
- Takes no parameters (startup context comes from the platform)
- Returns unit (because `Sys.exit` never returns; the syscall terminates the process)

```
_start : unit -> unit
    argv ← Sys.emptyStringArray()     // Empty string array
    result ← main(argv)               // Call F# main
    Sys.exit(result)                  // Terminate with exit code (never returns)
 
```

> **Implementation Note**: `Sys.exit` has type `int -> unit`. Although the syscall never returns, the binding honors the type contract by emitting an unreachable unit return value. This maintains type consistency throughout the compilation pipeline.

**Bare-metal (reset-vector entry).** On a bare-metal target such as a thumbv8m/M33 there is no loader, no `_start`, and no exit syscall. The processor enters the image at the reset-vector entry recorded in the vector table, which the compiler emits together with the initial stack pointer. There is no argc/argv and no command line, so no empty `string array` is constructed. When the entry function returns, there is no process to terminate and no exit code to report to; termination is a halt (an idle loop, a `wfi`-class wait, or a target-defined reset), not a syscall.

```
reset : unit -> unit                  // reset-vector entry; address recorded in the vector table
    result ← main()                   // Call F# main (no argv on bare metal)
    halt(result)                      // No exit syscall: park the core (idle/wfi) or reset
 
```

> **Implementation Note**: `main`'s return value is the process exit code only where the platform has a process to exit. On a bare-metal target the return value has no OS recipient; a target descriptor MAY map it to a status register, an indicator, or nothing, and the entry does not return to any caller.

#### Module-Export Entry (JSIR Pathway)

> This subsection binds implementations claiming the **JavaScript Substrate** profile ([Conformance §7](conformance.md)).

The JSIR pathway's artifact is a module, and its entry contract is the export convention of the host environment named by the managed-substrate descriptor ([Platform Bindings](platform-bindings.md)). The pathway SHALL emit the export glue, the analog of `_start` on this pathway: exported handler functions and exported classes derived from the program's declared entry surface. Control arrives when the host invokes an export, and each invocation is an entry; there is no single entry function, no `argc`/`argv`, and no exit code, since termination belongs to the host.

The `EntryPoint` attribute's `array<string> -> int` shape does not apply on this pathway. A program compiled for this pathway declares its entry surface through the platform bindings of its host environment ([JavaScript Boundary Semantics §7](javascript-boundary.md)); values crossing inward at an entry invocation are foreign and are narrowed as at any boundary.

#### Library Source Exports (Native Pathways)

For `output_kind = "library"`, the compiler SHALL retain the named module-level let-bound function and value definitions in the library's own checked public surface as library-export roots, excluding inline, extern and `let literal` definitions. Eligibility SHALL follow the resulting checked signature and the accessibility of every enclosing declaration. A binding in a non-public container is not exposed merely because the binding itself is public. Imported implementations SHALL NOT become this library's export roots. Dependencies required by retained declarations SHALL themselves be retained under the ordinary demand rules; such retention SHALL NOT establish executable demand or activate those implementation units.

A library-export root SHALL retain its source binding and checked type as exposed by the resulting signature, including its exposed generic constraints and value mutability where present. This retention identifies an exposed source declaration; it does not establish a concrete native symbol, foreign calling convention, address, storage realization or lifetime. Public types, literals and inline definitions remain part of their applicable source/interface surface; their presence does not create a callable native entry. This subsection defines no library-export roots for type members; their native exposure requires a separately specified contract. A generic or noncallable binding SHALL NOT be replaced by the ABI of an observed internal specialization or by an invented callable accessor.

A library has no process entry. A binding named `main` SHALL follow the same export eligibility as other bindings and SHALL NOT be invoked because of its name. An explicit executable `EntryPoint` request in library mode SHALL be rejected as a located output-mode conflict. Retaining or checking a library export SHALL NOT establish invocation, activate an implementation unit, execute its initializers, or synthesize a process-startup call.

Analysis used to commit an exported callable to a concrete native boundary SHALL account for the boundary's admitted external inputs as well as internal callers. Internal call sites alone SHALL NOT close that input domain. For exported mutable storage, admitted external writes SHALL likewise be included; internal writes alone SHALL NOT close its domain. Retention without a declared storage contract SHALL NOT permit concrete storage exposure. Missing range or platform facts remain pending during source checking and SHALL be diagnosed at representation commitment under [Width Inference §6](width-inference.md#6-unobservable-ranges); no target word size or machine-word default is implied by library output.

Concrete native exposure SHALL satisfy the applicable declared boundary, representation, activation, loading and lifetime obligations. A missing required obligation SHALL NOT be supplied by export retention. At concrete exposure, any missing required obligation SHALL be reported as a located error, and the export SHALL NOT be silently omitted. This subsection defines no loader protocol, library-instance initialization schedule, first-access initialization mechanism, or C/C++ ABI realization.

#### Console Mode (libc)

For console builds (`output_kind = "console"`), the platform's libc provides `_start`, which:
1. Initializes the C runtime
2. Converts argc/argv from the stack
3. Calls the user's `main` symbol

The compiler generates `main` with a signature compatible with the platform's C ABI. The F# type `array<string> -> int` maps to the platform-appropriate C signature.

See [Platform Bindings](platform-bindings.md) for platform descriptor conventions.
