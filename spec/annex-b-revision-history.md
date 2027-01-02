---
title: "Annex B: Revision History"
weight: 910
category: Process
status: informative
---

This annex is generated deterministically from `registry/revisions.json`.
Do not edit it by hand; record changes with `dotnet fsi --nologo --exec scripts/check-spec.fsx -- --record-revision "<subject>"` or refresh with `--sync-annexes`.

Latest recorded revision: **0242** (241 entries).

| Revision | Date | Subject |
|---|---|---|
| 0001 | 2026-12-12 | Kinds of file |
| 0002 | 2026-12-12 | What a rule binds |
| 0003 | 2026-12-12 | Profiles |
| 0004 | 2026-12-12 | Diagnostics and their severity |
| 0005 | 2026-12-12 | Classes of behavior |
| 0006 | 2026-12-12 | Settings a project file declares |
| 0007 | 2026-12-12 | How an executable is entered |
| 0008 | 2026-12-12 | Phases |
| 0009 | 2026-12-12 | The standing of an obligation |
| 0010 | 2026-12-12 | Disposition of an obligation, and the fate of its guard |
| 0011 | 2026-12-12 | The context a construct appears in |
| 0012 | 2026-12-12 | The position a construct is written in |
| 0013 | 2026-12-13 | Enforcement, and the disposition table |
| 0014 | 2026-12-12 | Lexical elements |
| 0015 | 2026-12-12 | Identifiers |
| 0016 | 2026-12-13 | Keywords |
| 0017 | 2026-12-12 | Numeric literals |
| 0018 | 2026-12-12 | Whitespace and comments |
| 0019 | 2026-12-12 | Character and string literals |
| 0020 | 2026-12-17 | Operators |
| 0021 | 2026-12-12 | Directives |
| 0022 | 2026-12-12 | The offside rule, mechanism only |
| 0023 | 2026-12-12 | What "type" means |
| 0024 | 2026-12-12 | Numeric kinds, and when two numeric types are the same |
| 0025 | 2026-12-12 | The Boolean, character, string and unit types |
| 0026 | 2026-12-12 | The forms of a type, and what is written in angle brackets |
| 0027 | 2026-12-12 | Generic parameters and constraints |
| 0028 | 2026-12-12 | The kinds of type definition, and which make a new type |
| 0029 | 2026-12-12 | Expression, value and demand |
| 0030 | 2026-12-12 | Expressions that choose: match, pattern guard and conditional |
| 0031 | 2026-12-12 | Effect, pure, and the sequential expression |
| 0032 | 2026-12-12 | Total and partial |
| 0033 | 2026-12-12 | Premises, and what an arm makes known |
| 0034 | 2026-12-12 | The check expression |
| 0035 | 2026-12-12 | The definition expression |
| 0036 | 2026-12-12 | The function expression and application |
| 0037 | 2026-12-12 | Defining a function, recursive functions, rec and and |
| 0038 | 2026-12-12 | Require, ensure and decreases at the head of a function |
| 0039 | 2026-12-12 | Prove, lemmas, and named predicates |
| 0040 | 2026-12-12 | Mutable storage and assignment |
| 0041 | 2026-12-12 | Loops, with invariant and decreases |
| 0042 | 2026-12-12 | The kinds of pattern, and irrefutable |
| 0043 | 2026-12-12 | The exhaustive match, and function with arms |
| 0044 | 2026-12-13 | Operators, integer arithmetic and comparison |
| 0045 | 2026-12-13 | The tuple expression, and what making a value evaluates |
| 0046 | 2026-12-13 | Scope and shadowing |
| 0047 | 2026-12-13 | Arithmetic on the real kind |
| 0048 | 2026-12-13 | Equality and ordering |
| 0049 | 2026-12-13 | Conversion between the numeric kinds |
| 0050 | 2026-12-13 | Bitwise operations and shifts |
| 0051 | 2026-12-13 | Records: fields, making one, reading one, and matching one |
| 0052 | 2026-12-13 | Anonymous records |
| 0053 | 2026-12-13 | Unions: cases, making a value of one, and matching one |
| 0054 | 2026-12-13 | Equality and ordering of records and unions |
| 0055 | 2026-12-13 | Mutable fields |
| 0056 | 2026-12-13 | The copy expression |
| 0057 | 2026-12-13 | Enumerations |
| 0058 | 2026-12-13 | Option and result |
| 0059 | 2026-12-13 | Lists |
| 0060 | 2026-12-13 | Arrays, views and the cons pattern on an array |
| 0061 | 2026-12-13 | Mutable arrays |
| 0062 | 2026-12-13 | Indexing |
| 0063 | 2026-12-13 | An expression that reads mutable storage |
| 0064 | 2026-12-13 | An expression with an effect |
| 0065 | 2026-12-13 | The for loop over an enumerable |
| 0066 | 2026-12-13 | Equality and ordering of arrays and views |
| 0067 | 2026-12-13 | Slices |
| 0068 | 2026-12-13 | A string as an array of characters |
| 0069 | 2026-12-13 | An array made by a loop |
| 0070 | 2026-12-13 | A union case used as a function |
| 0071 | 2026-12-13 | A case pattern by field name |
| 0072 | 2026-12-13 | From a value of an enumeration to its integer |
| 0073 | 2026-12-13 | A case written with its type before it |
| 0074 | 2026-12-13 | Type traits, and the one that requires a qualified name |
| 0075 | 2026-12-13 | The traits that take equality and ordering away |
| 0076 | 2026-12-13 | Bitwise operations on an enumeration |
| 0077 | 2026-12-13 | The header function of an enumeration |
| 0078 | 2026-12-13 | Joining two strings |
| 0079 | 2026-12-13 | A string with holes |
| 0080 | 2026-12-13 | Not |
| 0081 | 2026-12-13 | A character and its integer |
| 0082 | 2026-12-13 | Min, max and clamp |
| 0083 | 2026-12-13 | The square root |
| 0084 | 2026-12-13 | The type of an octet literal |
| 0085 | 2026-12-13 | The range of an octet literal |
| 0086 | 2026-12-13 | The remainder of two reals |
| 0087 | 2026-12-13 | Literal definitions |
| 0088 | 2026-12-13 | A literal definition named in an enumeration |
| 0089 | 2026-12-13 | The absolute value |
| 0090 | 2026-12-13 | Sequence expressions |
| 0091 | 2026-12-13 | An array written with yield, and the implicit yield |
| 0092 | 2026-12-13 | The arrow in a sequence expression |
| 0093 | 2026-12-13 | A sequence is not compared |
| 0094 | 2026-12-13 | Compare, and the Comparison union |
| 0095 | 2026-12-13 | Zero has no sign |
| 0096 | 2026-12-13 | Lazy values |
| 0097 | 2026-12-13 | A lazy value is not compared |
| 0098 | 2026-12-13 | The power operator |
| 0099 | 2026-12-13 | The precedence of the operators |
| 0100 | 2026-12-13 | Operators that a program defines |
| 0101 | 2026-12-13 | The pipes |
| 0102 | 2026-12-13 | A minus sign before its operand |
| 0103 | 2026-12-13 | Ignore, and a value that is dropped |
| 0104 | 2026-12-13 | The elementary functions |
| 0105 | 2026-12-13 | A name for π |
| 0106 | 2026-12-13 | SinPi, cosPi and tanPi |
| 0107 | 2026-12-13 | Real constant expressions |
| 0108 | 2026-12-13 | Fma |
| 0109 | 2026-12-13 | Function composition |
| 0110 | 2026-12-13 | Generalization and instantiation |
| 0111 | 2026-12-13 | A number of no known kind is an integer |
| 0112 | 2026-12-13 | Generalization of a value |
| 0113 | 2026-12-13 | The equality and comparison constraints |
| 0114 | 2026-12-13 | Generalization of a measure |
| 0115 | 2026-12-13 | Unification |
| 0116 | 2026-12-13 | A field access on a type not yet known |
| 0117 | 2026-12-13 | A type that nothing fixes |
| 0118 | 2026-12-13 | A type written on an expression |
| 0119 | 2026-12-13 | A type variable a program names |
| 0120 | 2026-12-13 | Generic parameters a program lists |
| 0121 | 2026-12-13 | A recursive function used at another type in its own body |
| 0122 | 2026-12-13 | Type arguments written at a use |
| 0123 | 2026-12-13 | Arithmetic in an inline definition |
| 0124 | 2026-12-13 | The other operations on a type that nothing fixes |
| 0125 | 2026-12-13 | When two measures are the same |
| 0126 | 2026-12-13 | A power with a constant real exponent on a number with a measure |
| 0127 | 2026-12-13 | The definition of a measure |
| 0128 | 2026-12-13 | The dimension of a measure |
| 0129 | 2026-12-13 | A measure defined with a scale, and conversion |
| 0130 | 2026-12-13 | A conversion where a measure is a generic parameter |
| 0131 | 2026-12-13 | How a measure definition is written, and its scale |
| 0132 | 2026-12-13 | A parameter that stands for a dimension |
| 0133 | 2026-12-13 | A conversion with two or more unbound measure variables |
| 0134 | 2026-12-13 | A constant expression that has no value |
| 0135 | 2026-12-13 | A list of generic parameters on a value with no parameters |
| 0136 | 2026-12-13 | Growth of a type, measure or dimension across recursive calls |
| 0137 | 2026-12-13 | Inline on a recursive definition |
| 0138 | 2026-12-13 | Qualified field names and requireQualifiedAccess on a record |
| 0139 | 2026-12-13 | What the struct trait requires, and a struct record with mutable fields |
| 0140 | 2026-12-13 | The Bits functions |
| 0141 | 2026-12-14 | Active patterns |
| 0142 | 2026-12-14 | The noCopy trait |
| 0143 | 2026-12-14 | AsinPi, acosPi, atanPi and atan2Pi |
| 0144 | 2026-12-14 | The use binding |
| 0145 | 2026-12-14 | Access kinds and passing types |
| 0146 | 2026-12-14 | Members on a type definition |
| 0147 | 2026-12-14 | While! in a computation expression |
| 0148 | 2026-12-14 | How a measure is written out |
| 0149 | 2026-12-14 | Incremental<'T> (and no Cold<'T>) |
| 0150 | 2026-12-14 | Static type matching (match 'T with) |
| 0151 | 2026-12-14 | Operators of the language on a program's own types |
| 0152 | 2026-12-14 | CustomEquality and customComparison |
| 0153 | 2026-12-14 | Written member constraints (and no ^a) |
| 0154 | 2026-12-14 | The structOfArrays trait and View.disjoint |
| 0155 | 2026-12-14 | Field modifiers (volatile and offset, no defaultValue) |
| 0156 | 2026-12-14 | Exact sum of products rounded once (dot) |
| 0157 | 2026-12-14 | Sequence operations (Seq.*) |
| 0158 | 2026-12-14 | Prefix operators that a program defines |
| 0159 | 2026-12-14 | Type-attached invariants on records and unions |
| 0160 | 2026-12-14 | Modules, strict file order, and open |
| 0161 | 2026-12-14 | Access modifiers (public, internal, private) |
| 0162 | 2026-12-14 | Module signatures and abstract types |
| 0163 | 2026-12-14 | Module-level generalization, left-over type variables, and do |
| 0164 | 2026-12-14 | Computation expressions |
| 0165 | 2026-12-14 | Cyclic dimension abbreviations and infinite-type diagnostic |
| 0166 | 2026-12-14 | Carried laws on closed sets and static when guards on type match |
| 0167 | 2026-12-14 | Memory regions and Arena allocation |
| 0168 | 2026-12-14 | Borrowing references (&x, byref, inref, outref) |
| 0169 | 2026-12-14 | Type extensions |
| 0170 | 2026-12-14 | Integer width inference and range enclosure |
| 0171 | 2026-12-14 | Real representation selection and rounding discipline |
| 0172 | 2026-12-14 | FFI boundaries and BAREWire interchange |
| 0173 | 2026-12-14 | Actors, synchronous RPC wait classification, and the Ariel scheduler contract |
| 0174 | 2026-12-14 | Geometric algebra, basis, frame, and grade discipline |
| 0175 | 2026-12-14 | Fractional permissions and execution lanes |
| 0176 | 2026-12-14 | Platform predicates, typed quotations, and static MMIO access |
| 0177 | 2026-12-14 | Atomic operations and memory ordering |
| 0178 | 2026-12-14 | Named axes, Dsp.Signal, and named tensors |
| 0179 | 2026-12-14 | Observable<'T> |
| 0180 | 2026-12-14 | JavaScript Substrate profile and JSIR host boundaries |
| 0181 | 2026-12-14 | Result operations and no failwith |
| 0182 | 2026-12-14 | Interpolated string tokens, triple-quoted form, and interpolatedHandler |
| 0183 | 2026-12-14 | Range expressions inside seq { ... } |
| 0184 | 2026-12-14 | Comparison case qualification |
| 0185 | 2026-12-14 | Tan totality, constant poles, and sqrt at zero |
| 0187 | 2026-12-14 | Option operations and Option.get |
| 0188 | 2026-12-14 | Reactive module (Reactive.Signal, Memo, Effect, Batch, Store) |
| 0189 | 2026-12-14 | Formal pattern grammar and pattern attributes |
| 0190 | 2026-12-14 | Signature as a word keyword and symbolic-keyword cleanup |
| 0191 | 2026-12-14 | Multi-field record inference on an unknown type |
| 0192 | 2026-12-14 | Irrational measure conversion ratios |
| 0193 | 2026-12-14 | Explicit generic parameter lists on local let bindings |
| 0194 | 2026-12-14 | Dimension declarations on cyclic scaled measures |
| 0195 | 2026-12-14 | Scientific-notation exponent bounds for real text formatting |
| 0196 | 2026-12-14 | Formal expression grammar and begin ... end blocks |
| 0197 | 2026-12-15 | Cleanup of the five dead legacy symbolic tokens (keeping :=) |
| 0198 | 2026-12-15 | Stepped ranges in for loops |
| 0199 | 2026-12-15 | Copy-and-update inference on an unknown record type |
| 0200 | 2026-12-15 | Zero to the power zero |
| 0201 | 2026-12-15 | Platform bindings, Layer 1 Sys intrinsics, and owned nullable C returns |
| 0202 | 2026-12-15 | Module and declaration grammar, and open type |
| 0203 | 2026-12-15 | Control-plane observability and last-words reset region |
| 0204 | 2026-12-15 | Transform groupoid and static-basis rank-2 tensor symmetry |
| 0205 | 2026-12-15 | Persistent Map and Set collections and Map.find |
| 0206 | 2026-12-15 | Program entry points, startup initializers, and anonymous files |
| 0207 | 2026-12-15 | Ref cells, := assignment, and ! dereference |
| 0208 | 2026-12-15 | List operations and List.tail on Empty |
| 0209 | 2026-12-15 | Interactive development (clefx) and the Proof-View protocol |
| 0210 | 2026-12-15 | Formal grammar for basis/frame/algebra/axis and match 'T with |
| 0211 | 2026-12-15 | Retained attributes, removed-attribute cutover, and inline callback parameters |
| 0212 | 2026-12-15 | Source documentation comments and @-tag lifecycle diagnostics |
| 0213 | 2026-12-15 | No raw bit-cast and Cryptography intrinsic module scope |
| 0214 | 2026-12-15 | Optional negative and fractional types (Neg<'A>, Frac<'A>) |
| 0215 | 2026-12-15 | Freestanding durability coeffect, Modular Blob Storage, and Namespace Storage |
| 0216 | 2026-12-15 | Array and View module operations and Array.zeroCreate |
| 0217 | 2026-12-15 | Mutable capture in closures and closure escape lattice |
| 0218 | 2026-12-15 | Member arguments and member-level generic parameters |
| 0219 | 2026-12-15 | String module operations and UTF-8 byte vs scalar length |
| 0220 | 2026-12-15 | Anonymous record copy-and-update inference on an unknown source |
| 0221 | 2026-12-15 | Conditional compilation symbols, .fidproj defines, and directive balance |
| 0222 | 2026-12-15 | Native memory instantiation, reclamation, and dynamic heap policy |
| 0223 | 2026-12-15 | Arena aligned allocation, floor sentinels, capacity proofs, and reset invalidation |
| 0224 | 2026-12-15 | Use / Dispose member contract, noCopy compatibility, borrow coupling, and use! |
| 0225 | 2026-12-15 | General four-point value placement, inline caller-frame lifting, and implicit scoped arenas |
| 0226 | 2026-12-16 | Quire, exact fixed-point superaccumulators, and posit precision taper |
| 0227 | 2026-12-16 | Prospero supervision, Olivier actor lifecycle, and PlatformAsync quiescence |
| 0228 | 2026-12-16 | Delimited continuations (DCont), linear reply tokens, and dependent RPC contracts |
| 0229 | 2026-12-16 | Dynamic actor spawn, standalone async timers, and count-bounded Pat mailbox protocols |
| 0230 | 2026-12-16 | Incremental prelude combinators and deterministic single-latency-domain reactors |
| 0231 | 2026-12-16 | Split32Seqlock telemetry, deterministic replay capture, View 5-column predicates, and runtime confinement |
| 0232 | 2026-12-16 | NTU multi-dimensional substrate, WidthDimension, alignment, and coeffect preservation |
| 0233 | 2026-12-16 | Heterogeneous target sections and cross-target transfer fidelity |
| 0234 | 2026-12-16 | Atomic loads on inref and modular overflow semantics for atomic counters |
| 0235 | 2026-12-16 | Disjoint field borrows and ref-returning functions |
| 0236 | 2026-12-16 | Source-location literals and #nowarn warning suppression |
| 0237 | 2026-12-16 | Numeric formatting and parsing, ParseError, and remaining collection combinators |
| 0238 | 2026-12-16 | Surface grammar closure (type-match, domain declarations, := precedence, and inline function types) |
| 0239 | 2026-12-18 | Information saturation on the program hypergraph |
| 0240 | 2026-12-19 | Provably positive supervised RPC timeouts and timer delays |
| 0241 | 2026-12-29 | Fractional discharge linearity (Result<unit, Frac<'A>>), Never-only CCS8477, CLEF7055 on Frac.alloc, and nested fractional join restoration |
| 0242 | 2027-01-02 | Packaging, .fidproj manifest, workspaces, clef.lock, .clefx script binding, CPAK1 archive, and Clef.Core discovery |
