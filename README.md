# Clef Language Specification

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

The normative specification of the Clef programming language.

Clef is a concurrent, natively compiled language in the ML family. This document specifies its lexical structure, grammar, type system, semantics, the representation of its constructs on a target, and the diagnostics a conforming implementation reports. The rendered specification is published at [clef-lang.com/spec/](https://clef-lang.com/spec/).

## Repository layout

| Path | Content |
|---|---|
| `spec/` | The specification. These files are the authoritative text and are edited directly. |
| `registry/diagnostics.json` | Every `CLEF` diagnostic code: active codes with the rules that raise them, and retired codes, which are never reassigned. |
| `registry/revisions.json` | The numbered revisions of this document, and for each requirement the revision that added it, the revisions that changed it, and a hash of its current text. |
| `scripts/check-spec.fsx` | The consistency check run before every change. |

Implementations cite a requirement by its anchor and the revision they conform to, for example `@spec-rule: rule.region.lifetime-containment@0167`. A requirement whose text changed after the cited revision is reported as stale by the implementation's own trace check.

## Checking a change

The specification consistency checker is an F# script. The .NET SDK is needed for this repository check. The self-hosted Clef compiler has its own native build.

```sh
dotnet fsi --nologo --exec scripts/check-spec.fsx
```

The check reports duplicate anchors, links that do not resolve, verbal forms written in capitals, provisions in notes or examples, terms defined outside Clause 3, requirements without a verbal form, grammar productions that use an undefined nonterminal, disagreement between Annex A and `registry/diagnostics.json`, and requirement text that changed without a recorded revision. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Lineage

Clef's principal syntax descends from F#, and this document builds on the [F# Language Specification](https://github.com/fsharp/fslang-spec) by Don Syme and contributors. See the [Front Matter](spec/front-matter.md).

## License

© 2024-2026 SpeakEZ Technologies. Made available under the [MIT License](LICENSE).
