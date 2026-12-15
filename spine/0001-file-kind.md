---
key: spine-0001
title: Spine 1: kinds of file
track: rfc
status: draft
---

## Summary

A draft outside `clef-lang-spec`; nothing here is normative.

**Decided 2026-12-12:** the tree below: source and metadata at the top, cache under metadata.

A tree, following the project owner's sketch (`file_kind.source.source`, `file_kind.meta_data.project`, `file_kind.meta_data.cache.…`), written in the key form already agreed: `term.file-kind.source.source`. Every level is a term with its own definition, so a rule can be about one kind, about every cache file, or about every metadata file.

Where each entry comes from:

- Source, script and project files: `program-structure-and-execution.md`, `interactive-development.md`. The chapters say "implementation file"; this draft says "source file", because Clef has no signature files for an implementation file to be the counterpart of (`namespace-and-module-signatures.md`).
- Binding files and interchange descriptors: `ffi-boundary.md` §5.3.
- Cache files: observed in `.clef/cache/v1/` beside project files in the `clef` repository. `.fphg` is named in `source-documentation.md` as holding per-symbol documentation attributes; that it is the persisted program graph is inferred from its name. `.fnproof` is described in compiler source comments as a proof cache. Three more extensions appear there (`.cac`, `.tok`, `.bin`) and are not identified, so they have no entry.

:::add{key=ch.program-structure kind=chapter category=Structure catalog_slot=MainBody}
# Program Structure
What a project is made of, and what each of its files supplies.
:::

:::add{key=sec.structure.file-kinds kind=section parent=ch.program-structure}
# Kinds of file
The files of a project, grouped by what they hold.
:::

:::add{key=term.file-kind kind=term parent=sec.structure.file-kinds forms="file kind,file kinds"}
# file kind
What a file is for in a project. Two files with the same extension can be of different kinds.
:::

:::add{key=term.file-kind.source kind=term parent=term.file-kind forms="Clef source"}
# source
A file of Clef source text.
:::

:::add{key=term.file-kind.source.source kind=term parent=term.file-kind.source
       forms="source file,source files,implementation file,implementation files"}
# source file
A file of Clef source text, written by hand, that is part of a project. Its extension is `.clef`.
:::

:::add{key=term.file-kind.source.script kind=term parent=term.file-kind.source forms="script file,script files,.clefx"}
# script file
A file of Clef source text that is run on its own in interactive development. Its extension is `.clefx`.
:::

:::add{key=term.file-kind.source.binding kind=term parent=term.file-kind.source forms="binding file,binding files"}
# binding file
A file of Clef source text that a binding generator produces from a foreign description. Its extension is `.clef`.
:::

:::add{key=term.file-kind.metadata kind=term parent=term.file-kind forms="metadata file,metadata files"}
# metadata
A file that describes a project, or records what an implementation derived from it. It is not Clef source text.
:::

:::add{key=term.file-kind.metadata.project kind=term parent=term.file-kind.metadata
       forms="project file,project files,.fidproj"}
# project file
The file that identifies a project and declares its sources, its target platform, its dependencies and its other settings. Its extension is `.fidproj` and its format is TOML.
:::

:::add{key=term.file-kind.metadata.interchange-descriptor kind=term parent=term.file-kind.metadata
       forms="interchange descriptor,interchange descriptors"}
# interchange descriptor
A BAREWire description of the layouts a [binding file][term.file-kind.source.binding] relies on, produced with it.
:::

:::add{key=term.file-kind.metadata.cache kind=term parent=term.file-kind.metadata forms="cache file,cache files"}
# cache
A file the implementation writes so that it need not repeat work. Cache files are kept under `.clef/cache/` beside the [project file][term.file-kind.metadata.project].
:::

:::add{key=term.file-kind.metadata.cache.graph kind=term parent=term.file-kind.metadata.cache forms=".fphg"}
# graph cache
The stored program graph of a unit, with the documentation attributes of its symbols. Its extension is `.fphg`.
:::

:::add{key=term.file-kind.metadata.cache.proof kind=term parent=term.file-kind.metadata.cache forms=".fnproof"}
# proof cache
Stored results of proving, kept so that they need not be established again. Its extension is `.fnproof`.
:::
