# Clef Implementation & Change-Set Traceability Matrix

> Generated automatically by `scripts/trace-impl.fsx --write-matrix` against spine Set **0238** (252 files scanned).

## Coverage Summary

| Metric | Count |
|---|---:|
| Normative rules in spine | 1057 |
| Rules linked to compiler implementations | 13 |
| Rules linked to conformance tests | 0 |
| Active `CLEF` diagnostics in registry | 209 |
| Diagnostics linked to compiler emitters | 4 |
| Total verified source annotations | 18 |
| **Stale / impacted annotations (`pin < latest`)** | **3** |

## Stale / Impacted Functions (Action Required)

| File | Symbol | Target | Pinned | Latest | Impacting Change Sets |
|---|---|---|---:|---:|---|
| `clef/src/Clef.Compiler.Service/Diagnostics/Analysis.clef:49` | `accCanConvert` | `CLEF4031` | 0145 | 0180 | Set 0180 (raised by rule.js-boundary.no-widening (added Set 0180)) |
| `clef/src/Clef.Compiler.Service/Diagnostics/Analysis.clef:743` | `checkAccessAndLinearExpr` | `CLEF4031` | 0145 | 0180 | Set 0180 (raised by rule.js-boundary.no-widening (added Set 0180)) |
| `clef/src/Clef.Compiler.Service/Diagnostics/Analysis.clef:1227` | `selectNtuWidth` | `rule.width-inference.no-silent-overflow` | 0170 | 0234 | Set 0234 (exception_to from rule.atomic.fetch-add-sub-modular) |

## Linked Compiler Functions & Tests

| Target | Kind | Pinned Set | Latest Set | Status | Location | Symbol |
|---|---|---:|---:|---|---|---|
| `CLEF4030` | `ImplDiag` | 0145 | 0145 | current | `clef/src/Clef.Compiler.Service/Diagnostics/Analysis.clef:743` | `checkAccessAndLinearExpr` |
| `CLEF4031` | `ImplDiag` | 0145 | 0180 | **STALE** | `clef/src/Clef.Compiler.Service/Diagnostics/Analysis.clef:49` | `accCanConvert` |
| `CLEF4031` | `ImplDiag` | 0145 | 0180 | **STALE** | `clef/src/Clef.Compiler.Service/Diagnostics/Analysis.clef:743` | `checkAccessAndLinearExpr` |
| `CLEF7015` | `ImplDiag` | 0180 | 0180 | current | `Composer/src/BackEnd/JSIR/JsirEmitter.clef:26` | `jsir_interior_skips_erased_and_unreachable` |
| `CLEF7016` | `ImplDiag` | 0214 | 0214 | current | `clef/src/Clef.Compiler.Service/Diagnostics/Analysis.clef:743` | `checkAccessAndLinearExpr` |
| `rule.access-kind.narrowing-only` | `ImplRule` | 0145 | 0145 | current | `clef/src/Clef.Compiler.Service/Diagnostics/Analysis.clef:48` | `accCanConvert` |
| `rule.access-kind.read-permitted` | `ImplRule` | 0145 | 0145 | current | `clef/src/Clef.Compiler.Service/Diagnostics/Analysis.clef:742` | `checkAccessAndLinearExpr` |
| `rule.access-kind.transitive-projection` | `ImplRule` | 0145 | 0145 | current | `clef/src/Clef.Compiler.Service/Diagnostics/Analysis.clef:61` | `accProjectPerm` |
| `rule.access-kind.write-permitted` | `ImplRule` | 0145 | 0145 | current | `clef/src/Clef.Compiler.Service/Diagnostics/Analysis.clef:742` | `checkAccessAndLinearExpr` |
| `rule.doc-comment.attachment` | `ImplRule` | 0212 | 0212 | current | `clef/src/Clef.Compiler.Service/Diagnostics/SourceDocs.clef:209` | `docFindAttachedTargetOff` |
| `rule.doc-comment.markdown-only` | `ImplRule` | 0212 | 0212 | current | `clef/src/Clef.Compiler.Service/Diagnostics/SourceDocs.clef:307` | `docScanFileDocs` |
| `rule.doc-comment.parse-only-invariance` | `ImplRule` | 0212 | 0212 | current | `clef/src/Clef.Compiler.Service/Diagnostics/SourceDocs.clef:307` | `docScanFileDocs` |
| `rule.js-boundary.absence-mapping` | `ImplRule` | 0180 | 0180 | current | `Composer/src/BackEnd/JSIR/JsirEmitter.clef:18` | `jsir_nested_opt_null_bijection` |
| `rule.js-boundary.grade-isolation` | `ImplRule` | 0180 | 0180 | current | `Composer/src/BackEnd/JSIR/JsirEmitter.clef:25` | `jsir_interior_skips_erased_and_unreachable` |
| `rule.js-boundary.no-interior-null-or-undefined` | `ImplRule` | 0180 | 0180 | current | `Composer/src/BackEnd/JSIR/JsirEmitter.clef:18` | `jsir_nested_opt_null_bijection` |
| `rule.negative-fractional.strict-linearity` | `ImplRule` | 0214 | 0214 | current | `clef/src/Clef.Compiler.Service/Diagnostics/Analysis.clef:742` | `checkAccessAndLinearExpr` |
| `rule.width-inference.from-range` | `ImplRule` | 0170 | 0170 | current | `clef/src/Clef.Compiler.Service/Diagnostics/Analysis.clef:1227` | `selectNtuWidth` |
| `rule.width-inference.no-silent-overflow` | `ImplRule` | 0170 | 0234 | **STALE** | `clef/src/Clef.Compiler.Service/Diagnostics/Analysis.clef:1227` | `selectNtuWidth` |
