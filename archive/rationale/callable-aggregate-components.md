# Callable components in interior aggregates

October 3, 2026.

The callable-component contract brings records and discriminated-union payloads
under one representation. A function's implementation identity alone does not
identify the environment formed for it, and a field whose value can change
cannot assume a single implementation. The aggregate therefore retains an
exact finite selector where needed and the selected environment, while code
remains a portable function value. Native entries keep their separate boundary
contracts and code-lifetime premises.

This clarifies [Closure Representation §2.4](../spec/closure-representation.md#24-callable-components-in-aggregates),
[DU §9.1](../spec/discriminated-union-representation.md#91-callable-payloads) and
[FFI §3.6](../spec/ffi-boundary.md#36-interior-records-and-callable-components).
It preserves ordinary function-field and callable-payload source programs.
It does not grant C layout to interior records, expose raw addresses, or make
native optional-entry conversion a prerequisite for interior `Option<FnPtr>`.
Programs requiring an unsupported boundary representation retain a located
commitment diagnostic.

Implementation proceeds through Baker recipes and owning nanopass folds,
typed public PSG rows with integrity and complete dependency accounting,
then passive Alex consumption. The
[Phase B design](https://forge.spkez.dev/FidelityFramework/Bozzetto/src/branch/main/docs/FFI_Correction_Callable_Aggregates_Design_2026-10-03.md)
owns the schema batch and its paired positive/negative tests. Its dependency
tests change formation, environment or tag support while retaining the same
observable result and require rejection of earlier proof receipts.

This is a spec-first change. The allocation of CCS8410–CCS8415 and the normative
protocol are not claims of compiler or native execution acceptance. Compiler
and consumer gates follow implementation; C-boundary absence conversion and native
table realization retain their separate admission work.
