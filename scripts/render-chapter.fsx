#load "SpineLib.fsx"

open System
open System.Collections.Generic
open System.IO
open System.Text
open System.Text.Json
open System.Text.RegularExpressions
open SpineLib

type OutputFormat = Both | SpecOnly | MatrixOnly

type ChapterRender = {
    ChapterKey: string
    ChapterNum: int
    Slug: string
    Title: string
    FileName: string
    EntryCount: int
    TermCount: int
    GrammarCount: int
    RuleCount: int
    DiagCount: int
    SpecMarkdown: string
    MatrixMarkdown: string
}

let categoryByChapter =
    Map.ofList [
        "ch.program-structure", "Language"
        "ch.conformance", "Process"
        "ch.operation-placement", "Compiler"
        "ch.erasable-contracts", "Semantics"
        "ch.lexical-structure", "Language"
        "ch.types", "Semantics"
        "ch.expressions", "Semantics"
        "ch.modules", "Language"
        "ch.representation", "Representation"
    ]

let legacyAliasesByChapter =
    Map.ofList [
        "ch.program-structure", [
            "/spec/draft/program-structure/"
            "/spec/draft/program-structure-and-execution/"
            "/spec/draft/interactive-development/"
            "/spec/draft/backend-lowering-architecture/"
            "/spec/draft/program-hypergraph/"
            "/spec/draft/program-semantic-graph/"
        ]
        "ch.conformance", [
            "/spec/draft/conformance/"
            "/spec/draft/behavior-classification/"
        ]
        "ch.operation-placement", [
            "/spec/draft/obligation-elision-and-bootstrap/"
        ]
        "ch.erasable-contracts", [
            "/spec/draft/erasable-contracts/"
        ]
        "ch.lexical-structure", [
            "/spec/draft/lexical-analysis/"
            "/spec/draft/lexical-filtering/"
            "/spec/draft/basic-grammar-elements/"
            "/spec/draft/source-documentation/"
        ]
        "ch.types", [
            "/spec/draft/types-and-type-constraints/"
            "/spec/draft/type-definitions/"
            "/spec/draft/closed-set-type-constraints/"
            "/spec/draft/units-of-measure/"
            "/spec/draft/width-inference/"
            "/spec/draft/numeric-selection/"
            "/spec/draft/rounding/"
            "/spec/draft/grade-discipline/"
            "/spec/draft/native-type-mappings/"
            "/spec/draft/native-type-universe/"
            "/spec/draft/type-representation-architecture/"
            "/spec/draft/inference-procedures/"
            "/spec/draft/inference-constraint-solving/"
            "/spec/draft/inference-application-resolution/"
            "/spec/draft/inference-name-resolution/"
            "/spec/draft/inference-supplementary/"
        ]
        "ch.expressions", [
            "/spec/draft/expressions/"
            "/spec/draft/patterns/"
            "/spec/draft/scope/"
            "/spec/draft/clef-expr/"
            "/spec/draft/access-kinds/"
            "/spec/draft/error-handling/"
            "/spec/draft/option-operations-representation/"
            "/spec/draft/list-operations-representation/"
            "/spec/draft/seq-representation/"
            "/spec/draft/seq-operations-representation/"
            "/spec/draft/map-representation/"
            "/spec/draft/set-representation/"
            "/spec/draft/discriminated-union-representation/"
            "/spec/draft/lazy-representation/"
            "/spec/draft/incremental-computation/"
            "/spec/draft/observable-computation/"
            "/spec/draft/reactive-signals/"
            "/spec/draft/computation-expressions/"
            "/spec/draft/intrinsics-cryptography-bits/"
        ]
        "ch.modules", [
            "/spec/draft/namespaces-and-modules/"
            "/spec/draft/namespace-and-module-signatures/"
            "/spec/draft/special-attributes-and-types/"
        ]
        "ch.representation", [
            "/spec/draft/memory-regions/"
            "/spec/draft/scheduler-contract/"
            "/spec/draft/prospero-supervision/"
            "/spec/draft/dcont-representation/"
            "/spec/draft/synchronous-rpc-liveness/"
            "/spec/draft/ffi-boundary/"
            "/spec/draft/barewire-representation/"
            "/spec/draft/javascript-boundary/"
            "/spec/draft/atomic-operations/"
            "/spec/draft/platform-predicates/"
            "/spec/draft/platform-bindings/"
            "/spec/draft/modular-blob-storage/"
            "/spec/draft/namespace-storage/"
            "/spec/draft/credential-authority/"
            "/spec/draft/closure-representation/"
            "/spec/draft/ntu-types/"
            "/spec/draft/ntu-dimensional-architecture/"
            "/spec/draft/fractional-permissions/"
            "/spec/draft/negative-and-fractional-types/"
        ]
    ]

let referencesByChapter =
    Map.ofList [
        "ch.program-structure", [
            "Haynes, H. (2026). [*The Program Hypergraph*](https://arxiv.org/abs/2603.17627) — multi-participant graph structure and lowering transport."
            "Haynes, H. (2026). [*Decidable By Construction*](https://arxiv.org/abs/2603.25414) — compilation targets, verification modes, and proof composition."
            "Haynes, H. (2026). [*Coexponential Exploration in the Clef Programming Language*](https://arxiv.org/abs/2610.12911) — contextual refinement and differential reuse across native targets."
        ]
        "ch.conformance", [
            "Haynes, H. (2026). [*Decidable By Construction*](https://arxiv.org/abs/2603.25414), §§5–6 — automatic obligation dispatch and conditional composition of evidence across reasoning modes and lowering."
        ]
        "ch.operation-placement", [
            "Haynes, H. (2026). [*Decidable By Construction*](https://arxiv.org/abs/2603.25414) — obligation standing, disposition, and zero-overhead static discharge."
            "Haynes, H. (2026). [*The Program Hypergraph*](https://arxiv.org/abs/2603.17627) — participant relations and joint obligation placement."
        ]
        "ch.erasable-contracts", [
            "Haynes, H. (2026). [*Decidable By Construction*](https://arxiv.org/abs/2603.25414) — erasable contract discharge and checked theorem reuse."
            "Haynes, H. (2026). [*Fixed-Point Scaffolding*](https://arxiv.org/abs/2606.02854) — preserving contract and coeffect facts across lowering passes."
        ]
        "ch.lexical-structure", [
            "The Unicode Standard — character classification, scalar values, and UTF-8 lexical structure."
        ]
        "ch.types", [
            "Haynes, H. (2026). [*Dimensional Type System and Deterministic Memory Management*](https://arxiv.org/abs/2603.16437) — Abelian-group dimensional algebra, width inference, and range-driven numeric selection."
            "Haynes, H. (2026). [*The Program Hypergraph*](https://arxiv.org/abs/2603.17627) — geometric algebra blade-support coeffects and multi-way constraints."
            "Haynes, H. (2026). [*Adaptive Domain Models*](https://arxiv.org/abs/2603.18104) — dimensional domain models and exact posit accumulation."
            "Haynes, H. (2026). [*Decidable By Construction*](https://arxiv.org/abs/2603.25414), §2 — principal dimensional inference beneath range and capability analyses."
            "Haynes, H. (2026). [*Fixed-Point Scaffolding*](https://arxiv.org/abs/2606.02854) — codata/coeffect transport of settled type representations."
            "Haynes, H. (2026). [*Negative and Fractional Types*](https://arxiv.org/abs/2606.04352) — structural reversal vs. numerical rounding fidelity."
            "Jonnalagadda, A. A., Thotli, R., & Gustafson, J. L. (2026). [*Closing the Gap Between Float and Posit Hardware Efficiency*](https://arxiv.org/abs/2603.01615) — bounded-regime b-posit and fixed 800-bit universal quire."
            "Rein, H., & Tamayo, D. (2017). [*JANUS*](https://arxiv.org/abs/1704.07715) — integer-state reversible integration contrast for numerical rounding."
            "IEEE 754-2019, IEEE 1788-2015, and the Standard for Posit Arithmetic (2022)."
        ]
        "ch.expressions", [
            "Haynes, H. (2026). [*Coexponential Exploration in the Clef Programming Language*](https://arxiv.org/abs/2610.12911), §4.4 — lazy, incremental, observable, and reactive demand semantics."
            "Haynes, H. (2026). [*Decidable By Construction*](https://arxiv.org/abs/2603.25414) — partial-operation obligation discharge and branch premises."
            "FIPS 180-4 (SHA-1) and RFC 4648 (Base64) for `Cryptography` intrinsics."
        ]
        "ch.modules", [
            "Haynes, H. (2026). [*The Program Hypergraph*](https://arxiv.org/abs/2603.17627) — module boundaries and cross-module constraint transport."
            "Haynes, H. (2026). [*Decidable By Construction*](https://arxiv.org/abs/2603.25414) — signature proof laws and verified interface contracts."
        ]
        "ch.representation", [
            "Haynes, H. (2026). [*Dimensional Type System and Deterministic Memory Management*](https://arxiv.org/abs/2603.16437) — Native Type Universe (NTU) dimensions and deterministic memory regions."
            "Haynes, H. (2026). [*The Program Hypergraph*](https://arxiv.org/abs/2603.17627) — flat closures, continuation frames, and lowering transport."
            "Haynes, H. (2026). [*Decidable By Construction*](https://arxiv.org/abs/2603.25414), §6.4 — FFI boundary evidence chains and static MMIO/region proofs."
            "Haynes, H. (2026). [*Fixed-Point Scaffolding*](https://arxiv.org/abs/2606.02854) — Huet zipper witnessing and coeffect preservation through lowering."
            "Haynes, H. (2026). [*Negative and Fractional Types*](https://arxiv.org/abs/2606.04352) — compact-closed `Neg<'A>` / `Frac<'A>` linear duals and fractional ownership."
            "Haynes, H. (2026). [*Coexponential Exploration in the Clef Programming Language*](https://arxiv.org/abs/2610.12911) — delimited continuations, Prospero supervision, synchronous RPC wait-cycle exclusion, and scheduler contracts."
        ]
    ]

let args = parseCliArgs (fsi.CommandLineArgs |> Array.skip 1)
let scriptDir = __SOURCE_DIRECTORY__
let repoRoot = repoRootFromScript scriptDir

let renderAll = hasFlag "all" args
let targetChapter = tryGetArg "chapter" args
if not renderAll && targetChapter.IsNone then
    failwith "Specify either --all or --chapter <ch.key> (for example: --chapter ch.modules)."

let format =
    match tryGetArg "format" args |> Option.map (fun s -> s.ToLowerInvariant()) with
    | None | Some "both" -> Both
    | Some "spec" -> SpecOnly
    | Some "matrix" -> MatrixOnly
    | Some other -> failwithf "Unknown --format '%s'. Expected both, spec, or matrix." other

let spineDir = args |> tryGetArg "spine" |> Option.defaultValue (Path.Combine(repoRoot, "spine")) |> Path.GetFullPath
let specDir = args |> tryGetArg "spec-dir" |> Option.defaultValue (Path.Combine(repoRoot, "spec")) |> Path.GetFullPath
let matrixDir = args |> tryGetArg "matrix-dir" |> Option.defaultValue (Path.Combine(repoRoot, "matrix")) |> Path.GetFullPath
let outFile = tryGetArg "out" args
let duckDb = resolveDuckDb (tryGetArg "duckdb" args)

let allRows = loadAllSpineEntries duckDb spineDir
if allRows.IsEmpty then failwithf "No spine entries found in %s." spineDir

let byKey = allRows |> List.map (fun r -> r.Key, r) |> Map.ofList

let childrenOf =
    allRows
    |> List.groupBy (fun r -> r.Parent)
    |> Map.ofList

let children (parentKey: string) (kind: string) : SpineEntry list =
    childrenOf
    |> Map.tryFind parentKey
    |> Option.defaultValue []
    |> List.filter (fun r -> r.Kind = kind)
    |> orderSiblings (fun r -> r.Key) (fun r -> r.AfterKey)

let raisersOfDiag =
    allRows
    |> List.filter (fun r -> not (String.IsNullOrEmpty r.Raises))
    |> List.groupBy (fun r -> r.Raises)
    |> Map.ofList

let chapters =
    allRows
    |> List.filter (fun r -> r.Kind = "chapter")
    |> orderSiblings (fun r -> r.Key) (fun r -> r.AfterKey)

let chapterMeta =
    chapters
    |> List.mapi (fun i ch ->
        let num = i + 1
        let bare = Regex.Replace(ch.Key, @"^ch\.", "")
        let slug = sprintf "%02d-%s" num bare
        ch.Key, (num, slug, slug + ".md"))
    |> Map.ofList

let keyToFile =
    allRows
    |> List.map (fun r ->
        let _, _, fileName = chapterMeta.[r.ChapterKey]
        r.Key, fileName)
    |> Map.ofList

let convertLinks (currentFile: string) (text: string) : string =
    Regex.Replace(
        text,
        @"\[([^\]]+)\]\[([\w.\-]+)\]",
        MatchEvaluator(fun m ->
            let label = m.Groups.[1].Value
            let target = m.Groups.[2].Value
            match keyToFile.TryFind target with
            | Some tf when tf = currentFile -> $"[{label}](#{target})"
            | Some tf -> $"[{label}]({tf}#{target})"
            | None -> $"[{label}](#{target})")
    )

let rec collectTerms (parentKey: string) (level: int) : (SpineEntry * int) list =
    children parentKey "term"
    |> List.collect (fun t -> (t, level) :: collectTerms t.Key (level + 1))

let formatRuleMeta (currentFile: string) (r: SpineEntry) : string =
    let parts = ResizeArray<string>()
    if not (String.IsNullOrEmpty r.Cond) then
        let cTitle =
            match byKey.TryFind r.Cond with
            | Some e -> fst (splitTitleBody e.Body)
            | None -> r.Cond
        let cLink = convertLinks currentFile $"[{cTitle}][{r.Cond}]"
        parts.Add($"when {cLink}")
    if not (String.IsNullOrEmpty r.ExceptionTo) then
        let exLinks =
            r.ExceptionTo.Split(',', StringSplitOptions.RemoveEmptyEntries)
            |> Array.map (fun s ->
                let ek = s.Trim()
                convertLinks currentFile $"[`{ek}`][{ek}]")
            |> String.concat ", "
        parts.Add($"exception to {exLinks}")
    parts.Add(sprintf "Set %04d" r.Seq)
    let joined = String.Join("; ", parts)
    $" *({joined})*"

let renderOneChapter (ch: SpineEntry) : ChapterRender =
    let chNum, chSlug, chFile = chapterMeta.[ch.Key]
    let chTitle, chBody = splitTitleBody ch.Body
    let chRows = allRows |> List.filter (fun r -> r.ChapterKey = ch.Key)
    let maxSeq = chRows |> List.map (fun r -> r.Seq) |> List.max
    let category = categoryByChapter |> Map.tryFind ch.Key |> Option.defaultValue "Language"

    let emittedSpec = HashSet<string>()
    let emittedMatrix = HashSet<string>()
    let anchorOf = Dictionary<string, string>()

    emittedSpec.Add(ch.Key) |> ignore
    emittedMatrix.Add(ch.Key) |> ignore
    anchorOf.[ch.Key] <- $"[{chNum}]"

    let sections = children ch.Key "section"
    let constructs = children ch.Key "construct"
    let chRules = children ch.Key "rule"
    let chDiags = children ch.Key "diagnostic"

    // ------------------------------------------------------------------
    // VIEW 1: SPEC (Pattern B concept-first prose + Pattern A anchors)
    // ------------------------------------------------------------------
    let sbS = StringBuilder()
    let lnS (s: string) = sbS.Append(s).Append('\n') |> ignore

    let yamlEscape (s: string) =
        Regex.Replace(s.Trim(), @"\s+", " ").Replace("\"", "\\\"")

    let chapterDesc =
        if String.IsNullOrWhiteSpace chBody then $"Normative Clause {chNum}: {chTitle}."
        else yamlEscape (Regex.Replace(chBody, @"\[([^\]]+)\]\[[^\]]+\]", "$1"))

    lnS "---"
    lnS $"title: \"Clause {chNum}: {chTitle}\""
    lnS $"weight: {chNum * 10}"
    lnS $"category: {category}"
    lnS "status: normative"
    lnS $"description: \"{chapterDesc}\""
    match legacyAliasesByChapter.TryFind ch.Key with
    | Some aliases when not aliases.IsEmpty ->
        lnS "aliases:"
        for a in aliases do
            lnS $"  - {a}"
    | _ -> ()
    lnS "---"
    lnS ""
    lnS $"<a id=\"{ch.Key}\"></a>"
    lnS $"# Clause {chNum}: {chTitle}"
    lnS ""
    lnS (sprintf "> Live specification rendered from `spine/` (%d entries, latest Set %04d) · [Compiler Contract Matrix](https://forge.spkez.dev/FidelityFramework/clef-lang-spec/src/branch/main/matrix/%s) · [Diagnostics Catalog](diagnostics-catalog.md)" chRows.Length maxSeq chFile)
    lnS ""
    if not (String.IsNullOrWhiteSpace chBody) then
        lnS (convertLinks chFile chBody)
        lnS ""

    lnS "**Contents**"
    lnS ""
    let mutable tocSec = 0
    for s in sections do
        tocSec <- tocSec + 1
        let sTitle, sBody = splitTitleBody s.Body
        lnS $"- [{chNum}.{tocSec} {sTitle}](#{s.Key}) — {escapeCell sBody}"
    if not chRules.IsEmpty then
        tocSec <- tocSec + 1
        lnS $"- [{chNum}.{tocSec} General rules](#{ch.Key}-general-rules)"
    if not constructs.IsEmpty then
        tocSec <- tocSec + 1
        lnS $"- [{chNum}.{tocSec} Constructs](#{ch.Key}-constructs)"
    if not chDiags.IsEmpty then
        tocSec <- tocSec + 1
        lnS $"- [{chNum}.{tocSec} Chapter diagnostics](#{ch.Key}-diagnostics)"
    lnS ""

    let emitRuleBlock (r: SpineEntry) (anchor: string) (localDiagMap: Map<string, SpineEntry>) (shownDiags: HashSet<string>) =
        emittedSpec.Add(r.Key) |> ignore
        anchorOf.[r.Key] <- anchor
        let _, rBody = splitTitleBody r.Body
        let bodyTxt = convertLinks chFile rBody
        let metaTxt = formatRuleMeta chFile r
        if r.Binds = "term.party.program" then
            let badge =
                if not (String.IsNullOrEmpty r.RaisesCode) then
                    $" [`{r.RaisesCode}`](diagnostics-catalog.md#{r.RaisesCode})"
                elif not (String.IsNullOrEmpty r.NoDiag) then
                    " *(no diagnostic)*"
                else ""
            lnS $"<a id=\"{r.Key}\"></a>"
            lnS $"> **{anchor}**{badge} {bodyTxt}{metaTxt}"
            match localDiagMap.TryFind r.Raises with
            | Some d ->
                shownDiags.Add(d.Key) |> ignore
                emittedSpec.Add(d.Key) |> ignore
                if not (anchorOf.ContainsKey d.Key) then anchorOf.[d.Key] <- anchor
                let _, dBody = splitTitleBody d.Body
                lnS $"> *Diagnostic `{d.DiagCode}` (`{d.Key}`):* {convertLinks chFile dBody}"
            | None -> ()
            lnS ""
        else
            lnS $"<a id=\"{r.Key}\"></a>"
            lnS $"**{anchor}** {bodyTxt}{metaTxt}"
            lnS ""

    let mutable secNum = 0
    for s in sections do
        secNum <- secNum + 1
        emittedSpec.Add(s.Key) |> ignore
        anchorOf.[s.Key] <- $"[{chNum}.{secNum}]"
        let sTitle, sBody = splitTitleBody s.Body
        lnS $"<a id=\"{s.Key}\"></a>"
        lnS $"## {chNum}.{secNum} {sTitle}"
        lnS ""
        if not (String.IsNullOrWhiteSpace sBody) then
            lnS (convertLinks chFile sBody)
            lnS ""

        let mutable subNum = 0
        let grams = children s.Key "grammar"
        if not grams.IsEmpty then
            subNum <- subNum + 1
            lnS $"### {chNum}.{secNum}.{subNum} Syntax"
            lnS ""
            let gAnchors = grams |> List.map (fun g -> $"<a id=\"{g.Key}\"></a>") |> String.concat ""
            lnS gAnchors
            lnS "```ebnf"
            grams |> List.iteri (fun i g ->
                emittedSpec.Add(g.Key) |> ignore
                anchorOf.[g.Key] <- $"[{chNum}.{secNum}.{subNum}/{i + 1}]"
                lnS (g.Body.Trim()))
            lnS "```"
            lnS ""

        let terms = collectTerms s.Key 0
        let rules = children s.Key "rule"
        let diags = children s.Key "diagnostic"
        let localDiagMap = diags |> List.map (fun d -> d.Key, d) |> Map.ofList
        let shownDiags = HashSet<string>()
        let usedRules = HashSet<string>()

        for t, level in terms do
            subNum <- subNum + 1
            emittedSpec.Add(t.Key) |> ignore
            let tTitle, tBody = splitTitleBody t.Body
            let mutable pNum = 1
            anchorOf.[t.Key] <- $"[{chNum}.{secNum}.{subNum}/{pNum}]"
            let parentHint =
                if level > 0 then
                    match byKey.TryFind t.Parent with
                    | Some p ->
                        let pTitle = fst (splitTitleBody p.Body)
                        $" *(kind of [{pTitle}](#{t.Parent}))*"
                    | None -> ""
                else ""
            lnS $"<a id=\"{t.Key}\"></a>"
            lnS $"### {chNum}.{secNum}.{subNum} {tTitle}"
            lnS ""
            lnS $"**[{chNum}.{secNum}.{subNum}/1]** {convertLinks chFile tBody}{parentHint}"
            lnS ""

            for r in rules |> List.filter (fun r -> r.Subject = t.Key) do
                usedRules.Add(r.Key) |> ignore
                pNum <- pNum + 1
                emitRuleBlock r $"[{chNum}.{secNum}.{subNum}/{pNum}]" localDiagMap shownDiags

        let remRules = rules |> List.filter (fun r -> not (usedRules.Contains r.Key))
        if not remRules.IsEmpty then
            subNum <- subNum + 1
            lnS $"### {chNum}.{secNum}.{subNum} Rules"
            lnS ""
            remRules |> List.iteri (fun i r ->
                emitRuleBlock r $"[{chNum}.{secNum}.{subNum}/{i + 1}]" localDiagMap shownDiags)

        let remDiags = diags |> List.filter (fun d -> not (shownDiags.Contains d.Key))
        if not remDiags.IsEmpty then
            subNum <- subNum + 1
            lnS $"### {chNum}.{secNum}.{subNum} Additional diagnostics"
            lnS ""
            remDiags |> List.iteri (fun i d ->
                emittedSpec.Add(d.Key) |> ignore
                let anchor = $"[{chNum}.{secNum}.{subNum}/{i + 1}]"
                anchorOf.[d.Key] <- anchor
                let _, dBody = splitTitleBody d.Body
                lnS $"<a id=\"{d.Key}\"></a>"
                lnS $"- **{anchor}** [`{d.DiagCode}`](diagnostics-catalog.md#{d.DiagCode}) (`{d.Key}`): {convertLinks chFile dBody}")
            lnS ""

    let chDiagMap = chDiags |> List.map (fun d -> d.Key, d) |> Map.ofList
    let shownChDiags = HashSet<string>()

    if not chRules.IsEmpty then
        secNum <- secNum + 1
        lnS $"<a id=\"{ch.Key}-general-rules\"></a>"
        lnS $"## {chNum}.{secNum} General rules"
        lnS ""
        chRules |> List.iteri (fun i r ->
            emitRuleBlock r $"[{chNum}.{secNum}/{i + 1}]" chDiagMap shownChDiags)

    if not constructs.IsEmpty then
        secNum <- secNum + 1
        lnS $"<a id=\"{ch.Key}-constructs\"></a>"
        lnS $"## {chNum}.{secNum} Constructs"
        lnS ""
        constructs |> List.iteri (fun idx c ->
            let cSub = idx + 1
            emittedSpec.Add(c.Key) |> ignore
            let cTitle, cBody = splitTitleBody c.Body
            let mutable pNum = 1
            anchorOf.[c.Key] <- $"[{chNum}.{secNum}.{cSub}/{pNum}]"
            lnS $"<a id=\"{c.Key}\"></a>"
            lnS $"### {chNum}.{secNum}.{cSub} `{cTitle}`"
            lnS ""
            if not (String.IsNullOrWhiteSpace cBody) then
                lnS $"**[{chNum}.{secNum}.{cSub}/1]** {convertLinks chFile cBody}"
                lnS ""
            for t, _ in collectTerms c.Key 0 do
                pNum <- pNum + 1
                emittedSpec.Add(t.Key) |> ignore
                anchorOf.[t.Key] <- $"[{chNum}.{secNum}.{cSub}/{pNum}]"
                let tTitle, tBody = splitTitleBody t.Body
                lnS $"<a id=\"{t.Key}\"></a>"
                lnS $"**[{chNum}.{secNum}.{cSub}/{pNum}]** *{tTitle}* — {convertLinks chFile tBody}"
                lnS ""
            for r in children c.Key "rule" do
                pNum <- pNum + 1
                emitRuleBlock r $"[{chNum}.{secNum}.{cSub}/{pNum}]" chDiagMap shownChDiags)

    let unshownChDiags = chDiags |> List.filter (fun d -> not (emittedSpec.Contains d.Key))
    if not unshownChDiags.IsEmpty then
        secNum <- secNum + 1
        lnS $"<a id=\"{ch.Key}-diagnostics\"></a>"
        lnS $"## {chNum}.{secNum} Chapter diagnostics"
        lnS ""
        unshownChDiags |> List.iteri (fun i d ->
            emittedSpec.Add(d.Key) |> ignore
            let anchor = $"[{chNum}.{secNum}/{i + 1}]"
            anchorOf.[d.Key] <- anchor
            let _, dBody = splitTitleBody d.Body
            lnS $"<a id=\"{d.Key}\"></a>"
            lnS $"- **{anchor}** [`{d.DiagCode}`](diagnostics-catalog.md#{d.DiagCode}) (`{d.Key}`): {convertLinks chFile dBody}")
        lnS ""

    match referencesByChapter.TryFind ch.Key with
    | Some refs when not refs.IsEmpty ->
        secNum <- secNum + 1
        lnS $"<a id=\"{ch.Key}-references\"></a>"
        lnS $"## {chNum}.{secNum} References (Informative)"
        lnS ""
        for r in refs do
            lnS $"- {r}"
        lnS ""
    | _ -> ()

    // ------------------------------------------------------------------
    // VIEW 2: MATRIX (Pattern C Compiler Contract Matrix)
    // ------------------------------------------------------------------
    let sbM = StringBuilder()
    let lnM (s: string) = sbM.Append(s).Append('\n') |> ignore

    let anchorLink (k: string) : string =
        let a = match anchorOf.TryGetValue k with true, v -> v | false, _ -> "—"
        $"[{a}](../spec/{chFile}#{k})"

    let emitRuleRows (rules: SpineEntry list) =
        lnM "| Anchor | Set | Rule | Party | Modality | Diagnostic | Requirement |"
        lnM "|---|---:|---|---|---|---|---|"
        for r in rules do
            emittedMatrix.Add(r.Key) |> ignore
            let _, rBody = splitTitleBody r.Body
            let party =
                if String.IsNullOrEmpty r.Binds then "—"
                else Regex.Replace(r.Binds, @"^term\.party\.", "")
            let diag =
                if String.IsNullOrEmpty r.RaisesCode then "—"
                else $"[`{r.RaisesCode}`](../spec/diagnostics-catalog.md#{r.RaisesCode})"
            let excNote =
                if String.IsNullOrEmpty r.ExceptionTo then ""
                else $" *(exception to `{r.ExceptionTo}`)*"
            let req = escapeCell rBody + excNote
            lnM (sprintf "| %s | %04d | `%s` | %s | **%s** | %s | %s |" (anchorLink r.Key) r.Seq r.Key party r.Keyword diag req)
        lnM ""

    let emitTermRows (terms: (SpineEntry * int) list) =
        lnM "| Anchor | Set | Term | Key | Definition |"
        lnM "|---|---:|---|---|---|"
        for t, _ in terms do
            emittedMatrix.Add(t.Key) |> ignore
            let tTitle, tBody = splitTitleBody t.Body
            lnM (sprintf "| %s | %04d | **%s** | `%s` | %s |" (anchorLink t.Key) t.Seq tTitle t.Key (escapeCell tBody))
        lnM ""

    let emitDiagRows (diags: SpineEntry list) =
        lnM "| Code | Set | Key | Raised By | Meaning |"
        lnM "|---|---:|---|---|---|"
        for d in diags do
            emittedMatrix.Add(d.Key) |> ignore
            let _, dBody = splitTitleBody d.Body
            let raisers =
                match raisersOfDiag.TryFind d.Key with
                | Some rs -> rs |> List.map (fun r -> $"`{r.Key}`") |> String.concat ", "
                | None -> "*(none)*"
            lnM (sprintf "| **[`%s`](../spec/diagnostics-catalog.md#%s)** | %04d | `%s` | %s | %s |" d.DiagCode d.DiagCode d.Seq d.Key raisers (escapeCell dBody))
        lnM ""

    lnM $"# Clause {chNum}: {chTitle} — Contract Matrix"
    lnM ""
    lnM (sprintf "> Live compiler contract matrix rendered from `spine/` (%d entries, latest Set %04d) · [Normative Spec](../spec/%s) · [Diagnostics Catalog](../spec/diagnostics-catalog.md)" chRows.Length maxSeq chFile)
    lnM ""
    if not (String.IsNullOrWhiteSpace chBody) then
        lnM (escapeCell chBody)
        lnM ""

    let mutable mSec = 0
    for s in sections do
        mSec <- mSec + 1
        emittedMatrix.Add(s.Key) |> ignore
        let sTitle, _ = splitTitleBody s.Body
        lnM $"## {chNum}.{mSec} {sTitle} (`{s.Key}`)"
        lnM ""

        let grams = children s.Key "grammar"
        if not grams.IsEmpty then
            lnM "### Grammar"
            lnM "```ebnf"
            for g in grams do
                emittedMatrix.Add(g.Key) |> ignore
                lnM (g.Body.Trim())
            lnM "```"
            lnM ""

        let terms = collectTerms s.Key 0
        if not terms.IsEmpty then
            lnM "### Vocabulary"
            lnM ""
            emitTermRows terms

        let rules = children s.Key "rule"
        if not rules.IsEmpty then
            lnM "### Conformance Matrix"
            lnM ""
            emitRuleRows rules

        let diags = children s.Key "diagnostic"
        if not diags.IsEmpty then
            lnM "### Diagnostics Index"
            lnM ""
            emitDiagRows diags

    if not chRules.IsEmpty then
        mSec <- mSec + 1
        lnM $"## {chNum}.{mSec} General rules"
        lnM ""
        emitRuleRows chRules

    if not constructs.IsEmpty then
        mSec <- mSec + 1
        lnM $"## {chNum}.{mSec} Constructs"
        lnM ""
        for c in constructs do
            emittedMatrix.Add(c.Key) |> ignore
            let cTitle, cBody = splitTitleBody c.Body
            lnM $"### `{cTitle}` (`{c.Key}`)"
            lnM ""
            if not (String.IsNullOrWhiteSpace cBody) then
                lnM (escapeCell cBody)
                lnM ""
            let cTerms = collectTerms c.Key 0
            if not cTerms.IsEmpty then emitTermRows cTerms
            let cRules = children c.Key "rule"
            if not cRules.IsEmpty then emitRuleRows cRules

    if not chDiags.IsEmpty then
        mSec <- mSec + 1
        lnM $"## {chNum}.{mSec} Chapter Diagnostics Index"
        lnM ""
        emitDiagRows chDiags

    // Strict 100% coverage invariant
    let missingSpec = chRows |> List.filter (fun r -> not (emittedSpec.Contains r.Key)) |> List.map (fun r -> r.Key)
    let missingMatrix = chRows |> List.filter (fun r -> not (emittedMatrix.Contains r.Key)) |> List.map (fun r -> r.Key)
    if not missingSpec.IsEmpty then
        failwithf "Spec render for %s missed %d entries: %s" ch.Key missingSpec.Length (String.concat ", " missingSpec)
    if not missingMatrix.IsEmpty then
        failwithf "Matrix render for %s missed %d entries: %s" ch.Key missingMatrix.Length (String.concat ", " missingMatrix)

    {
        ChapterKey = ch.Key
        ChapterNum = chNum
        Slug = chSlug
        Title = chTitle
        FileName = chFile
        EntryCount = chRows.Length
        TermCount = chRows |> List.filter (fun r -> r.Kind = "term") |> List.length
        GrammarCount = chRows |> List.filter (fun r -> r.Kind = "grammar") |> List.length
        RuleCount = chRows |> List.filter (fun r -> r.Kind = "rule") |> List.length
        DiagCount = chRows |> List.filter (fun r -> r.Kind = "diagnostic") |> List.length
        SpecMarkdown = sbS.ToString().TrimEnd() + "\n"
        MatrixMarkdown = sbM.ToString().TrimEnd() + "\n"
    }

let writeCatalogJson (path: string) (rendered: ChapterRender list) =
    use ms = new MemoryStream()
    let opts = JsonWriterOptions(Indented = true)
    use w = new Utf8JsonWriter(ms, opts)
    w.WriteStartObject()
    w.WriteString("ChangeProcessManagement", "00-change-set-specification")
    w.WriteStartArray("MainBody")
    for r in rendered do w.WriteStringValue(r.Slug)
    w.WriteEndArray()
    w.WriteString("DiagnosticsCatalog", "diagnostics-catalog")
    w.WriteEndObject()
    w.Flush()
    writeUtf8 path (Encoding.UTF8.GetString(ms.ToArray()) + "\n")

if renderAll then
    let results = chapters |> List.map renderOneChapter
    let totalRendered = results |> List.sumBy (fun r -> r.EntryCount)
    if totalRendered <> allRows.Length then
        failwithf "Completeness mismatch: rendered %d vs total %d" totalRendered allRows.Length

    let maxAllSeq = allRows |> List.map (fun r -> r.Seq) |> List.max

    if format = Both || format = SpecOnly then
        for r in results do
            writeUtf8 (Path.Combine(specDir, r.FileName)) r.SpecMarkdown
        let formatSrc = Path.Combine(spineDir, "FORMAT.md")
        if File.Exists formatSrc then
            File.Copy(formatSrc, Path.Combine(specDir, "00-change-set-specification.md"), true)
        writeCatalogJson (Path.Combine(specDir, "Catalog.json")) results

    if format = Both || format = MatrixOnly then
        for r in results do
            writeUtf8 (Path.Combine(matrixDir, r.FileName)) r.MatrixMarkdown
        let sb = StringBuilder()
        let ln (s: string) = sb.Append(s).Append('\n') |> ignore
        ln "# Clef Language Specification — Internal Compiler Contract Matrices"
        ln ""
        ln (sprintf "> Generated automatically from `spine/` (%d entries across %d chapters, latest Set %04d)." totalRendered results.Length maxAllSeq)
        ln "> Companion views: [Human Specification](../README.md) · [Diagnostics Catalog](../spec/diagnostics-catalog.md) · [Diagnostics JSON](diagnostics-table.json)"
        ln ""
        ln "| Clause | Matrix | Spec | Entries | Terms | Grammar | Rules | Diagnostics |"
        ln "|---:|---|---|---:|---:|---:|---:|---:|"
        for r in results do
            ln $"| {r.ChapterNum} | [{r.Title}]({r.FileName}) | [Clause {r.ChapterNum}](../spec/{r.FileName}) | {r.EntryCount} | {r.TermCount} | {r.GrammarCount} | {r.RuleCount} | {r.DiagCount} |"
        writeUtf8 (Path.Combine(matrixDir, "README.md")) (sb.ToString().TrimEnd() + "\n")

    printfn "Rendered %d chapters (%d/%d entries, 100%% coverage) [spec=%s, matrix=%s]" results.Length totalRendered allRows.Length specDir matrixDir
else
    let chKey = targetChapter.Value
    let ch =
        chapters
        |> List.tryFind (fun c -> c.Key = chKey)
        |> Option.defaultWith (fun () -> failwithf "Chapter '%s' not found in %s." chKey spineDir)
    let res = renderOneChapter ch
    match outFile, format with
    | Some p, MatrixOnly ->
        writeUtf8 p res.MatrixMarkdown
        printfn "Wrote %s (%d entries)" p res.EntryCount
    | Some p, _ ->
        writeUtf8 p res.SpecMarkdown
        printfn "Wrote %s (%d entries)" p res.EntryCount
    | None, Both ->
        writeUtf8 (Path.Combine(specDir, res.FileName)) res.SpecMarkdown
        writeUtf8 (Path.Combine(matrixDir, res.FileName)) res.MatrixMarkdown
        printfn "Wrote spec/%s and matrix/%s (%d entries)" res.FileName res.FileName res.EntryCount
    | None, MatrixOnly -> printf "%s" res.MatrixMarkdown
    | None, SpecOnly -> printf "%s" res.SpecMarkdown
