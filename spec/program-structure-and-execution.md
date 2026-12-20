---
title: "Program Structure and Execution"
weight: 500
category: Semantics
status: normative
---

The [compilation pipeline](program-structure.md#compilation-pipeline) applies
to the implementation files (`.clef`) and dependencies of a project (`.fidproj`).
[Module signatures](namespace-and-module-signatures.md) occur within
implementation files.

```fsgrammar
implementation-file :=
    named-module
    anonymous-module

named-module :=
    module long-ident module-elems

anonymous-module :=
    module-elems
```

The compiler shall include the native standard library, which supplies
the [native types](native-type-mappings.md), and form an initial environment
`env0` by adding the top-level types and modules of dependencies in project
order. Imports shall be additive. A library module's accessible contents are
available by qualified name or, after an explicit `open` declaration, by
unqualified name in the consuming scope. The compiler shall reject `[<AutoOpen>]`.

For each implementation file `i` in project `sources` order, the compiler
shall check declarations from top to bottom against `env_{i-1}`. The result
is a set of elaborated declarations `Impl_i` and an inferred signature
`Sig_i`. The compiler shall check any declared signature for
[conformance](namespace-and-module-signatures.md#signature-conformance)
and add `Impl_i`, constrained by its resulting signature, to `env_{i-1}`.
The resulting `env_i` is the environment for the next file.
[Namespaces and Modules](namespaces-and-modules.md) specifies recursive
declaration groups.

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

Implementation files define top-level modules using dotted or simple module paths (Clef has no `namespace` keyword; see [Namespaces and Modules](namespaces-and-modules.md)). For example:

```clef
module MyCompany.MyLibrary.MyModule

let x = 1

module MyInnerModule =
    let myValue = 1
```

_Anonymous implementation files_ omit a leading `module` declaration.
Within an implementation group for an executable image, only the last file may
be anonymous. An anonymous implementation file contains module definitions that are implicitly
placed in a module whose name is generated from the name of the source file by
capitalizing the first letter and removing the filename extension. If the filename contains characters
that are not valid in a Clef identifier, the resulting module name is unusable and a warning occurs.

The implementation shall create a new constraint-solving context for
each file. After checking its declarations it shall apply permitted
default solutions to local type and measure variables and check signature
conformance. It shall reject a non-generalizable module-level `let`
binding that leaves an unfixed type or measure variable after checking the
enclosing module. Such a binding requires an explicit type annotation.

Remaining unconstrained local type variables shall default to `unit` and
remaining unconstrained local measure variables to `1`.

## Inline Module Signatures

A module may have an immediately preceding `signature ... end` or refer to
a named signature in its header, as specified in
[Signature Placement and Module Traits](namespace-and-module-signatures.md#signature-placement-and-module-traits).
Its public signature is the declared signature, if present, and otherwise
the inferred signature. A type exposed by name alone is
[abstract](namespace-and-module-signatures.md#abstract-type-signatures)
to other modules.

## Script Files

Clef script files use the `.clefx` extension and are processed by `clefx`, as
specified in [Interactive Development](interactive-development.md#script-files).

[Conditional compilation](lexical-analysis.md#conditional-compilation)
defines the values of `FIDELITY` and `COMPILED` for project files and scripts.

## Compiler Directives

A compiler directive is a top-level module declaration. A directive with
string arguments has the following form.

```fsgrammar
# id string ... string
```

[Lexical Analysis](lexical-analysis.md#nowarn) defines the syntax of
`#nowarn`, including quoted and unquoted arguments. The directives
`#if`, `#else` and `#endif` are processed during
[conditional compilation](lexical-analysis.md#conditional-compilation).

| Directive | Example | Short Description |
| --- | --- | --- |
| `#nowarn` | `#nowarn 2003` | Suppresses the specified active warning from this point to the end of the file. See [Warning suppression](lexical-analysis.md#nowarn). |

Project dependencies shall be specified in `.fidproj`. The directive `#r`
does not declare a dependency.

## Program Execution

Ahead-of-time compilation produces a standalone native binary.
[Native interactive execution](interactive-development.md) uses LLVM JIT
code with the same semantic and lowering requirements. Neither mode uses
CLI assemblies or managed garbage collection for Clef values. The compiler
host may run on .NET.

The compiler shall determine storage at compile time by
[lifetime class](closure-representation.md#33-escape-analysis).
Scope-bounded values use the stack. Program-lifetime values use static storage.
A [region](memory-regions.md#arena) may retain a value beyond its defining scope
within the region's lifetime. On a heap-free target the implementation shall
back regions with stack or static storage. If the target provides neither a
heap nor a region mechanism, only scope-bounded and program-lifetime placements
are available. A genuinely dynamic lifetime requires a heap. On a target
without a heap, the compiler shall diagnose such a lifetime at compile time.

On the [JSIR pathway](backend-lowering-architecture.md), a host runtime
executes a JavaScript module and supplies JIT compilation and garbage
collection. The same design-time lifetime classification applies and the
host collector reclaims storage. Clauses that require a native binary
apply only to native pathways. JSIR uses the
[module-export entry contract](#module-export-entry-jsir-pathway).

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

The startup order includes explicit initializers in nested modules of active files.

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
  - A use of one of the unary or binary operators `=`, `<>`, `<`, `>`, `<=`, `>=`, `+`, `-`, `*`, `<<<`, `>>>`, `|||`, `&&&`, `^^^`, `~~~`, `enum<_>`, `not`, `compare`, prefix `-`, and prefix `+` on one or two arguments, respectively. The arguments shall be initialization constant expressions and shall not be operations on decimals or strings.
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

On the JSIR pathway, module evaluation shall execute explicit eager initializers
and evaluate `[<JsExportDefault>]` values in compilation order, once per host
instantiation. Each instantiation has its own cache for ordinary module-level
bindings. An isolate host may instantiate a module repeatedly and restrict its
module-evaluation code. A program shall not rely on an initializer executing
exactly once per deployment.

For example, in this module:

```fsharp
module LibraryModule
let eagerBanner = eager (printfn "startup"; 1)
let deferredData = (printfn "demanded"; 42)
```

In an active executable referencing `LibraryModule`, `eagerBanner` prints `"startup"` once before entry. The first demand for `deferredData` prints `"demanded"` and returns `42`. Later demands return the cached value without printing.

**EXAMPLE** The following definitions illustrate initialization constant expressions. Each `let` binding illustrates a separate case.

```clef
type DayOfWeek = Friday = 0 | Saturday = 1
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
let x = sizeof<int>
```

### Explicit Entry Point

The last file that is specified in the compilation order for an executable file may contain an explicit entry point. The entry point is indicated by annotating a function in a module with `EntryPoint` attribute:

- `EntryPoint` shall apply only to a `let`-bound function in a module. The function shall not be a member.
- At most one function may carry the attribute. The function shall be the last declaration in the last file processed. It may belong to a nested module.
- Before type checking, the compiler shall constrain the function to type `array<string> -> int` and shall report an error if it does not have that type.
- At startup, the implementation shall pass the function an array of command-line arguments excluding the program name.

The function becomes the entry point to the program. At startup, Clef executes all explicit eager static initializers in compilation order, then evaluates the body of the entry point function.

The return value supplies the process exit code. Zero indicates success and a non-zero value indicates an error. On a freestanding target, the runtime stub may ignore or handle the return value.

#### Entry Point Modes

The platform description determines the entry symbol and termination
convention. The `output_kind` setting identifies the output mode. It does not supply the entry symbol.
The table also includes libraries, which have no entry symbol.

| Mode | Entry Symbol | libc Required | Description |
|------|-------------|---------------|-------------|
| **Console** | `main` | Yes | Standard mode; libc provides `_start` which calls user's `main` |
| **Freestanding (hosted ELF)** | `_start` | No | Hosted OS (Linux/ELF) without libc; compiler generates a `_start` wrapper that terminates via the exit syscall |
| **Freestanding (bare-metal)** | reset vector | No | Bare metal (for example a thumbv8m/M33 target); the platform enters at the reset-vector entry, there is no `_start` and no exit syscall, and termination is a halt |
| **Module export (JSIR pathway)** | exported bindings | No | The artifact is a JavaScript module; the host invokes exported handler functions and instantiates exported classes; there is no process entry and no exit code |
| **Library** | None | Optional | Shared library with exported symbols |

#### Freestanding Entry Point Generation

Freestanding targets run without libc. The compiler shall generate
the entry required by the target's platform description.

**Hosted ELF (Linux/ELF freestanding).** For an ELF image loaded without
libc, the compiler shall generate an entry function `_start` of type
`unit -> unit`. The function shall call `main` with an empty `string array`
and pass its result to `Sys.exit`.

```
_start : unit -> unit
    argv ← Sys.emptyStringArray()
    result ← main(argv)
    Sys.exit(result)
```

The [platform intrinsic](platform-bindings.md#the-sys-module)
`Sys.exit : int -> 'T` terminates the process. Its result type in this
call is `unit`. Control does not return to `_start`.

**Bare-metal (reset-vector entry).** On a bare-metal target such as a thumbv8m/M33 there is no loader, no `_start`, and no exit syscall. The processor enters the image at the reset-vector entry recorded in the vector table, which the compiler emits together with the initial stack pointer. There is no argc/argv and no command line, so no empty `string array` is constructed. When the entry function returns, there is no process to terminate and no exit code to report to; termination is a halt (an idle loop, a `wfi`-class wait, or a target-defined reset), not a syscall.

```
reset : unit -> unit                  // reset-vector entry; address recorded in the vector table
    result ← main()                   // No argv on bare metal
    halt(result)                      // No exit syscall: park the core (idle/wfi) or reset
 
```

A target descriptor may map the result on bare metal to a status register
or indicator or discard it. The entry does not return to a caller.

#### Module-Export Entry (JSIR Pathway)

This subsection applies to implementations claiming the **JavaScript Substrate** profile ([Conformance §7](conformance.md)).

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

The compiler shall map `array<string> -> int` to a `main` signature
compatible with the platform's C ABI.

See [Platform Bindings](platform-bindings.md) for platform descriptor conventions.
