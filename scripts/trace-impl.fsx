#load "SpineLib.fsx"

open System
open System.Collections.Generic
open System.IO
open System.Text
open System.Text.Json
open System.Text.RegularExpressions
open SpineLib

type TraceKind =
    | ImplRule
    | ImplDiag
    | ImplSet
    | TestRef

type RawAnnotation = {
    Repo: string
    RelPath: string
    Line: int
    Symbol: string
    Kind: TraceKind
    Target: string
    PinnedSet: int option
}

type ImpactEvent = {
    SetNum: int
    Reason: string
}

type RuleInfo = {
    Entry: SpineEntry
    AddedInSet: int
    Impacts: ImpactEvent list
    LatestImpactSet: int
}

type DiagInfo = {
    Code: string
    Key: string
    Band: string
    AddedInSet: int
    Severity: string
    Summary: string
    RaisedBy: string list
    Impacts: ImpactEvent list
    LatestImpactSet: int
}

type RetiredInfo = {
    Code: string
    Key: string
    SupersededBy: string option
}

type ValidatedAnnotation = {
    Ann: RawAnnotation
    CanonicalTarget: string
    AddedInSet: int
    LatestImpactSet: int
    IsStale: bool
    ImpactReasonsAfterPin: ImpactEvent list
}

let args = parseCliArgs (fsi.CommandLineArgs |> Array.skip 1)
let scriptDir = __SOURCE_DIRECTORY__
let repoRoot = repoRootFromScript scriptDir
let workspaceRoot = Directory.GetParent(repoRoot).FullName

let spineDir = args |> tryGetArg "spine" |> Option.defaultValue (Path.Combine(repoRoot, "spine")) |> Path.GetFullPath
let registryPath = Path.Combine(spineDir, "diagnostics-registry.json")
let matrixDir = args |> tryGetArg "matrix-dir" |> Option.defaultValue (Path.Combine(repoRoot, "matrix")) |> Path.GetFullPath
let duckDb = resolveDuckDb (tryGetArg "duckdb" args)

let writeMatrix = hasFlag "write-matrix" args
let failOnStale = hasFlag "fail-on-stale" args
let requirePins = hasFlag "require-pins" args
let impactSetArg = tryGetArg "impact-set" args
let impactRangeArg = tryGetArg "impact-range" args
let filterRule = tryGetArg "rule" args
let filterDiag = tryGetArg "diag" args
let filterFile = tryGetArg "file" args

let defaultRoots =
    [
        "clef-lang-spec", Path.Combine(repoRoot, "tests", "phg-saturation")
        "clef", Path.Combine(workspaceRoot, "clef", "src")
        "clef", Path.Combine(workspaceRoot, "clef", "tests")
        "Fidelity.PHG", Path.Combine(workspaceRoot, "Fidelity.PHG", "src")
        "Alex", Path.Combine(workspaceRoot, "Alex", "src")
        "Composer", Path.Combine(workspaceRoot, "Composer", "src")
        "Farscape", Path.Combine(workspaceRoot, "Farscape", "clef")
        "BAREWire", Path.Combine(workspaceRoot, "BAREWire", "clef")
    ]
    |> List.filter (fun (_, p) -> Directory.Exists p)

let scanRoots : (string * string) list =
    match tryGetArg "roots" args with
    | Some raw ->
        raw.Split(',', StringSplitOptions.RemoveEmptyEntries)
        |> Array.map (fun s ->
            let p = Path.GetFullPath(s.Trim())
            if not (Directory.Exists p) then failwithf "Scan root does not exist: %s" p
            let repoName =
                let rel = Path.GetRelativePath(workspaceRoot, p).Replace('\\', '/')
                if rel.StartsWith("..") then Path.GetFileName(p)
                else rel.Split('/').[0]
            repoName, p)
        |> Array.toList
    | None -> defaultRoots

// 1. Load spine entries, relations, active sets, and diagnostic registry
let entries = loadAllSpineEntries duckDb spineDir
let relations = loadSpineRelations duckDb spineDir
let activeSets = loadActiveSets spineDir
let setMap = activeSets |> List.map (fun s -> s.Seq, s) |> Map.ofList
let maxSpineSet = activeSets |> List.map (fun s -> s.Seq) |> List.max

let relationsByDst =
    relations
    |> List.groupBy (fun r -> r.Dst)
    |> Map.ofList

let rulesList =
    entries
    |> List.filter (fun e -> e.Kind = "rule")
    |> List.map (fun e ->
        let relImpacts =
            relationsByDst
            |> Map.tryFind e.Key
            |> Option.defaultValue []
            |> List.map (fun rel -> { SetNum = rel.Seq; Reason = $"{rel.Kind} from {rel.Src}" })
            |> List.sortBy (fun i -> i.SetNum)
        let latest =
            (e.Seq :: (relImpacts |> List.map (fun i -> i.SetNum)))
            |> List.max
        {
            Entry = e
            AddedInSet = e.Seq
            Impacts = relImpacts
            LatestImpactSet = latest
        })

let ruleMap = rulesList |> List.map (fun r -> r.Entry.Key, r) |> Map.ofList
let rulesBySet = rulesList |> List.groupBy (fun r -> r.AddedInSet) |> Map.ofList

// Load diagnostics-registry.json
let activeDiags, retiredDiags =
    use doc = JsonDocument.Parse(readUtf8 registryPath)
    let root = doc.RootElement
    let act =
        [ for el in root.GetProperty("active").EnumerateArray() do
            let code = getJsonString el "code"
            let key = getJsonString el "key"
            let added = getJsonInt el "added_in_set"
            let raisedBy = getJsonStringList el "raised_by"
            let ruleImpacts =
                raisedBy
                |> List.collect (fun rk ->
                    match ruleMap.TryFind rk with
                    | Some ri ->
                        [
                            if ri.AddedInSet > added then
                                yield { SetNum = ri.AddedInSet; Reason = $"raised by {rk} (added Set {ri.AddedInSet:D4})" }
                            for imp in ri.Impacts do
                                if imp.SetNum > added then
                                    yield { SetNum = imp.SetNum; Reason = $"via {rk}: {imp.Reason}" }
                        ]
                    | None -> [])
                |> List.distinct
                |> List.sortBy (fun i -> i.SetNum)
            let latest =
                (added :: (ruleImpacts |> List.map (fun i -> i.SetNum)))
                |> List.max
            {
                Code = code
                Key = key
                Band = getJsonString el "band"
                AddedInSet = added
                Severity = getJsonString el "severity"
                Summary = getJsonString el "summary"
                RaisedBy = raisedBy
                Impacts = ruleImpacts
                LatestImpactSet = latest
            } ]
    let ret =
        [ for el in root.GetProperty("retired").EnumerateArray() do
            let sup =
                match el.TryGetProperty("superseded_by") with
                | true, v when v.ValueKind = JsonValueKind.String -> Some (v.GetString())
                | _ -> None
            {
                Code = getJsonString el "code"
                Key = getJsonString el "key"
                SupersededBy = sup
            } ]
    act, ret

let diagByCode = activeDiags |> List.map (fun d -> d.Code, d) |> Map.ofList
let diagByKey = activeDiags |> List.map (fun d -> d.Key, d) |> Map.ofList
let retiredByCode = retiredDiags |> List.map (fun r -> r.Code, r) |> Map.ofList
let diagsBySet = activeDiags |> List.groupBy (fun d -> d.AddedInSet) |> Map.ofList

// 2. Scan compiler & test sources for /// @spec-{rule,diag,test,set}: tags
let skipDirs = set [ "bin"; "obj"; ".git"; "node_modules"; ".artifacts"; "artifacts"; "_vendor"; ".clef" ]
let sourceExts = set [ ".clef"; ".fs"; ".fsi"; ".v" ]

let rec enumSourceFiles (dir: string) : string seq =
    seq {
        for f in Directory.GetFiles(dir) do
            if sourceExts.Contains(Path.GetExtension(f).ToLowerInvariant()) then
                yield f
        for sub in Directory.GetDirectories(dir) do
            if not (skipDirs.Contains(Path.GetFileName(sub))) then
                yield! enumSourceFiles sub
    }

let rxTagLine = Regex(@"^\s*///\s*@(spec-rule|spec-diag|spec-test|spec-set)\s*:\s*(.+)$")
let rxModuleLine = Regex(@"^\s*(?:module|namespace)\s+(?:rec\s+)?([A-Za-z0-9_.]+)")
let rxDeclLine = Regex(@"^\s*(?:(?:let(?:\s+(?:rec|inline|mutable|private|internal|literal))*|and(?:\s+(?:inline|private|internal))*|member(?:\s+(?:private|internal|inline|static))*\s+[A-Za-z0-9_]+\.|type(?:\s+(?:private|internal))*|prove|module(?:\s+(?:rec|private|internal))*|Theorem|Lemma|Definition|Fixpoint)\s+)([A-Za-z_][A-Za-z0-9_'.]*)")
let rxAttrLine = Regex(@"^\s*\[<.*>\]\s*$")
let rxRefToken = Regex(@"^([A-Za-z0-9_.\-]+)(?:@(\d{1,4}))?$")

let parseSourceFile (repo: string) (rootDir: string) (filePath: string) : RawAnnotation list * string list =
    let lines = File.ReadAllLines(filePath)
    let relPath = toUnixPath (Path.GetRelativePath(workspaceRoot, filePath))
    let anns = ResizeArray<RawAnnotation>()
    let parseErrors = ResizeArray<string>()

    let mutable currentModule = Path.GetFileNameWithoutExtension(filePath)
    let pendingTags = ResizeArray<int * TraceKind * string * int option>()

    let flushPending (symbolName: string) =
        for lineNo, kind, target, pin in pendingTags do
            anns.Add {
                Repo = repo
                RelPath = relPath
                Line = lineNo
                Symbol = symbolName
                Kind = kind
                Target = target
                PinnedSet = pin
            }
        pendingTags.Clear()

    for idx = 0 to lines.Length - 1 do
        let lineNo = idx + 1
        let line = lines.[idx]
        let modM = rxModuleLine.Match(line)
        if modM.Success && pendingTags.Count = 0 then
            currentModule <- modM.Groups.[1].Value

        let tagM = rxTagLine.Match(line)
        if tagM.Success then
            let tagKind =
                match tagM.Groups.[1].Value with
                | "spec-rule" -> ImplRule
                | "spec-diag" -> ImplDiag
                | "spec-set" -> ImplSet
                | _ -> TestRef
            let rawItems = tagM.Groups.[2].Value.Split(',', StringSplitOptions.RemoveEmptyEntries)
            for raw in rawItems do
                let cleaned = raw.Trim().Trim('`')
                // Allow trailing inline note after whitespace, e.g. `rule.foo@0168 (note)`
                let token = cleaned.Split([| ' '; '\t'; '(' |], StringSplitOptions.RemoveEmptyEntries).[0]
                let rm = rxRefToken.Match(token)
                if not rm.Success then
                    parseErrors.Add($"{relPath}:{lineNo}: malformed @{tagM.Groups.[1].Value} reference '{cleaned}'")
                else
                    let target = rm.Groups.[1].Value
                    let pin =
                        if rm.Groups.[2].Success then Some (Int32.Parse(rm.Groups.[2].Value))
                        else None
                    pendingTags.Add(lineNo, tagKind, target, pin)
        elif line.TrimStart().StartsWith("///") then
            // Still inside contiguous doc block
            ()
        elif rxAttrLine.IsMatch(line) then
            // Retained attribute between doc block and declaration (Set 212)
            ()
        elif String.IsNullOrWhiteSpace(line) then
            if pendingTags.Count > 0 then
                flushPending $"<module:{currentModule}>"
        else
            if pendingTags.Count > 0 then
                let declM = rxDeclLine.Match(line)
                if declM.Success then
                    let sym = declM.Groups.[1].Value
                    if modM.Success then currentModule <- sym
                    flushPending sym
                else
                    flushPending $"<module:{currentModule}>"

    if pendingTags.Count > 0 then
        flushPending $"<module:{currentModule}>"

    List.ofSeq anns, List.ofSeq parseErrors

let allRaw = ResizeArray<RawAnnotation>()
let errors = ResizeArray<string>()
let warnings = ResizeArray<string>()
let mutable filesScanned = 0

for repo, rootDir in scanRoots do
    for f in enumSourceFiles rootDir do
        filesScanned <- filesScanned + 1
        let anns, errs = parseSourceFile repo rootDir f
        allRaw.AddRange(anns)
        errors.AddRange(errs)

// 3. Validate T1–T4 against DuckDB spine + diagnostic registry
let validated = ResizeArray<ValidatedAnnotation>()

let validateRule (ann: RawAnnotation) (ruleKey: string) (pinOpt: int option) =
    match ruleMap.TryFind ruleKey with
    | None ->
        errors.Add($"[T1] {ann.RelPath}:{ann.Line} ({ann.Symbol}): unknown spine rule '{ruleKey}'")
    | Some ri ->
        match pinOpt with
        | None ->
            if requirePins then
                errors.Add($"[T3] {ann.RelPath}:{ann.Line} ({ann.Symbol}): missing @NNNN change-set pin on '{ruleKey}' (latest: @{ri.LatestImpactSet:D4})")
            else
                warnings.Add($"[T3] {ann.RelPath}:{ann.Line} ({ann.Symbol}): unpinned reference '{ruleKey}' — add @{ri.LatestImpactSet:D4} for change-set impact tracking")
            validated.Add {
                Ann = ann
                CanonicalTarget = ruleKey
                AddedInSet = ri.AddedInSet
                LatestImpactSet = ri.LatestImpactSet
                IsStale = false
                ImpactReasonsAfterPin = []
            }
        | Some pin ->
            if not (setMap.ContainsKey pin) then
                errors.Add($"[T3] {ann.RelPath}:{ann.Line} ({ann.Symbol}): change set @{pin:D4} does not exist in spine/ (max: @{maxSpineSet:D4})")
            elif pin < ri.AddedInSet then
                errors.Add($"[T3] {ann.RelPath}:{ann.Line} ({ann.Symbol}): pin @{pin:D4} precedes rule '{ruleKey}' introduction in Set {ri.AddedInSet:D4}")
            else
                let laterImpacts = ri.Impacts |> List.filter (fun i -> i.SetNum > pin)
                let isStale = pin < ri.LatestImpactSet
                validated.Add {
                    Ann = ann
                    CanonicalTarget = ruleKey
                    AddedInSet = ri.AddedInSet
                    LatestImpactSet = ri.LatestImpactSet
                    IsStale = isStale
                    ImpactReasonsAfterPin = laterImpacts
                }

let validateDiag (ann: RawAnnotation) (diagCode: string) (pinOpt: int option) =
    match diagByCode.TryFind diagCode with
    | None ->
        match retiredByCode.TryFind diagCode with
        | Some ret ->
            let hint = match ret.SupersededBy with Some s -> $" — superseded by {s}" | None -> " (retired)"
            errors.Add($"[T2] {ann.RelPath}:{ann.Line} ({ann.Symbol}): retired diagnostic code '{diagCode}'{hint}")
        | None ->
            errors.Add($"[T2] {ann.RelPath}:{ann.Line} ({ann.Symbol}): unknown diagnostic code '{diagCode}'")
    | Some di ->
        match pinOpt with
        | None ->
            if requirePins then
                errors.Add($"[T3] {ann.RelPath}:{ann.Line} ({ann.Symbol}): missing @NNNN change-set pin on '{diagCode}' (latest: @{di.LatestImpactSet:D4})")
            else
                warnings.Add($"[T3] {ann.RelPath}:{ann.Line} ({ann.Symbol}): unpinned reference '{diagCode}' — add @{di.LatestImpactSet:D4}")
            validated.Add {
                Ann = ann
                CanonicalTarget = diagCode
                AddedInSet = di.AddedInSet
                LatestImpactSet = di.LatestImpactSet
                IsStale = false
                ImpactReasonsAfterPin = []
            }
        | Some pin ->
            if not (setMap.ContainsKey pin) then
                errors.Add($"[T3] {ann.RelPath}:{ann.Line} ({ann.Symbol}): change set @{pin:D4} does not exist in spine/")
            elif pin < di.AddedInSet then
                errors.Add($"[T3] {ann.RelPath}:{ann.Line} ({ann.Symbol}): pin @{pin:D4} precedes diagnostic '{diagCode}' introduction in Set {di.AddedInSet:D4}")
            else
                let laterImpacts = di.Impacts |> List.filter (fun i -> i.SetNum > pin)
                let isStale = pin < di.LatestImpactSet
                validated.Add {
                    Ann = ann
                    CanonicalTarget = diagCode
                    AddedInSet = di.AddedInSet
                    LatestImpactSet = di.LatestImpactSet
                    IsStale = isStale
                    ImpactReasonsAfterPin = laterImpacts
                }

let validateSet (ann: RawAnnotation) (setStr: string) =
    match Int32.TryParse(setStr) with
    | false, _ ->
        errors.Add($"[T3] {ann.RelPath}:{ann.Line} ({ann.Symbol}): invalid @spec-set number '{setStr}'")
    | true, seq ->
        if not (setMap.ContainsKey seq) then
            errors.Add($"[T3] {ann.RelPath}:{ann.Line} ({ann.Symbol}): change set {seq:D4} does not exist in spine/")
        else
            let setRules = rulesBySet |> Map.tryFind seq |> Option.defaultValue []
            let laterImpacts =
                setRules
                |> List.collect (fun ri ->
                    ri.Impacts
                    |> List.filter (fun i -> i.SetNum > seq)
                    |> List.map (fun i -> { SetNum = i.SetNum; Reason = $"rule {ri.Entry.Key}: {i.Reason}" }))
                |> List.distinct
                |> List.sortBy (fun i -> i.SetNum)
            let latest =
                (seq :: (laterImpacts |> List.map (fun i -> i.SetNum)))
                |> List.max
            validated.Add {
                Ann = { ann with PinnedSet = Some seq }
                CanonicalTarget = sprintf "set:%04d" seq
                AddedInSet = seq
                LatestImpactSet = latest
                IsStale = seq < latest
                ImpactReasonsAfterPin = laterImpacts
            }

for ann in allRaw do
    match ann.Kind with
    | ImplRule -> validateRule ann ann.Target ann.PinnedSet
    | ImplDiag -> validateDiag ann ann.Target ann.PinnedSet
    | ImplSet -> validateSet ann ann.Target
    | TestRef ->
        if ann.Target.StartsWith("rule.") then
            validateRule ann ann.Target ann.PinnedSet
        elif Regex.IsMatch(ann.Target, @"^(CLEF|CCS)\d{4}$") then
            validateDiag ann ann.Target ann.PinnedSet
        else
            errors.Add($"[T1/T2] {ann.RelPath}:{ann.Line} ({ann.Symbol}): @spec-test target '{ann.Target}' must be a rule.* key or CLEFxxxx code")

let validatedList = List.ofSeq validated
let staleList = validatedList |> List.filter (fun v -> v.IsStale)

// Helper: parse impact set query
let impactQuerySets : Set<int> option =
    match impactSetArg, impactRangeArg with
    | Some s, _ ->
        let nums =
            s.Split(',', StringSplitOptions.RemoveEmptyEntries)
            |> Array.map (fun x -> Int32.Parse(x.Trim()))
            |> Set.ofArray
        Some nums
    | None, Some r ->
        let parts = r.Split("..")
        if parts.Length <> 2 then failwithf "Invalid --impact-range '%s' (expected A..B, e.g. 0232..0238)" r
        let a = Int32.Parse(parts.[0].Trim())
        let b = Int32.Parse(parts.[1].Trim())
        Some (Set.ofList [ a .. b ])
    | None, None -> None

// 4. Optional targeted query modes
match impactQuerySets with
| Some qSets ->
    let addedRules = rulesList |> List.filter (fun r -> qSets.Contains r.AddedInSet)
    let impactedRules =
        rulesList
        |> List.filter (fun r ->
            not (qSets.Contains r.AddedInSet)
            && (r.Impacts |> List.exists (fun i -> qSets.Contains i.SetNum)))
    let touchedRuleKeys =
        (addedRules @ impactedRules) |> List.map (fun r -> r.Entry.Key) |> Set.ofList
    let touchedDiagCodes =
        activeDiags
        |> List.filter (fun d ->
            qSets.Contains d.AddedInSet
            || (d.Impacts |> List.exists (fun i -> qSets.Contains i.SetNum))
            || (d.RaisedBy |> List.exists touchedRuleKeys.Contains))
        |> List.map (fun d -> d.Code)
        |> Set.ofList
    let affectedAnns =
        validatedList
        |> List.filter (fun v ->
            match v.Ann.Kind with
            | ImplRule -> touchedRuleKeys.Contains v.CanonicalTarget
            | ImplDiag -> touchedDiagCodes.Contains v.CanonicalTarget
            | TestRef -> touchedRuleKeys.Contains v.CanonicalTarget || touchedDiagCodes.Contains v.CanonicalTarget
            | ImplSet ->
                qSets.Contains v.AddedInSet
                || (v.ImpactReasonsAfterPin |> List.exists (fun i -> qSets.Contains i.SetNum)))
    let setListStr = qSets |> Set.toList |> List.map (sprintf "%04d") |> String.concat ", "
    printfn "=== Change-Set Impact Report: Sets [%s] ===" setListStr
    printfn "Rules added: %d | Existing rules impacted via relations: %d | Diagnostics touched: %d" addedRules.Length impactedRules.Length touchedDiagCodes.Count
    if not impactedRules.IsEmpty then
        printfn "\nExisting rules impacted by [%s]:" setListStr
        for r in impactedRules do
            let rs = r.Impacts |> List.filter (fun i -> qSets.Contains i.SetNum) |> List.map (fun i -> $"Set {i.SetNum:D4}: {i.Reason}") |> String.concat "; "
            printfn "  - %s (added Set %04d) <- %s" r.Entry.Key r.AddedInSet rs
    printfn "\nAnnotated compiler functions & tests affected (%d):" affectedAnns.Length
    if affectedAnns.IsEmpty then
        printfn "  (none annotated yet for these rules/diagnostics)"
    else
        for v in affectedAnns do
            let pinStr = match v.Ann.PinnedSet with Some p -> sprintf "@%04d" p | None -> "(unpinned)"
            let status = if v.IsStale then $"STALE (latest @{v.LatestImpactSet:D4})" else "current"
            printfn "  [%A] %s:%d %s -> %s %s [%s]" v.Ann.Kind v.Ann.RelPath v.Ann.Line v.Ann.Symbol v.CanonicalTarget pinStr status
| None -> ()

match filterRule with
| Some rk ->
    match ruleMap.TryFind rk with
    | None -> printfn "Rule not found: %s" rk
    | Some ri ->
        printfn "=== Rule Trace: %s ===" rk
        printfn "  Chapter: %s | Added: Set %04d | Latest Impact: Set %04d | Raises: %s"
            ri.Entry.ChapterKey ri.AddedInSet ri.LatestImpactSet (if ri.Entry.RaisesCode = "" then "—" else ri.Entry.RaisesCode)
        for imp in ri.Impacts do
            printfn "  Impact: Set %04d (%s)" imp.SetNum imp.Reason
        let hits = validatedList |> List.filter (fun v -> v.CanonicalTarget = rk)
        printfn "  Linked implementations & tests (%d):" hits.Length
        for h in hits do
            let pinStr = match h.Ann.PinnedSet with Some p -> sprintf "@%04d" p | None -> "(unpinned)"
            printfn "    [%A] %s:%d %s (%s)%s" h.Ann.Kind h.Ann.RelPath h.Ann.Line h.Ann.Symbol pinStr (if h.IsStale then " [STALE]" else "")
| None -> ()

match filterDiag with
| Some dc ->
    match diagByCode.TryFind dc with
    | None -> printfn "Diagnostic not found: %s" dc
    | Some di ->
        printfn "=== Diagnostic Trace: %s (%s) ===" di.Code di.Key
        printfn "  Band: %s | Severity: %s | Added: Set %04d | Latest Impact: Set %04d" di.Band di.Severity di.AddedInSet di.LatestImpactSet
        printfn "  Raised by: %s" (if di.RaisedBy.IsEmpty then "—" else String.concat ", " di.RaisedBy)
        let hits = validatedList |> List.filter (fun v -> v.CanonicalTarget = dc)
        printfn "  Linked emitters & tests (%d):" hits.Length
        for h in hits do
            let pinStr = match h.Ann.PinnedSet with Some p -> sprintf "@%04d" p | None -> "(unpinned)"
            printfn "    [%A] %s:%d %s (%s)%s" h.Ann.Kind h.Ann.RelPath h.Ann.Line h.Ann.Symbol pinStr (if h.IsStale then " [STALE]" else "")
| None -> ()

match filterFile with
| Some sub ->
    let hits = validatedList |> List.filter (fun v -> v.Ann.RelPath.Contains(sub, StringComparison.OrdinalIgnoreCase))
    printfn "=== File Trace matching '%s' (%d annotations) ===" sub hits.Length
    for h in hits do
        let pinStr = match h.Ann.PinnedSet with Some p -> sprintf "@%04d" p | None -> "(unpinned)"
        printfn "  %s:%d %s [%A] -> %s %s%s" h.Ann.RelPath h.Ann.Line h.Ann.Symbol h.Ann.Kind h.CanonicalTarget pinStr (if h.IsStale then $" [STALE -> @{h.LatestImpactSet:D4}]" else "")
| None -> ()

// 5. Coverage summary
let implRulesSet =
    validatedList
    |> List.collect (fun v ->
        match v.Ann.Kind with
        | ImplRule -> [ v.CanonicalTarget ]
        | ImplSet ->
            rulesBySet
            |> Map.tryFind v.AddedInSet
            |> Option.defaultValue []
            |> List.map (fun r -> r.Entry.Key)
        | _ -> [])
    |> Set.ofList

let testedRulesSet =
    validatedList
    |> List.filter (fun v -> v.Ann.Kind = TestRef && v.CanonicalTarget.StartsWith("rule."))
    |> List.map (fun v -> v.CanonicalTarget)
    |> Set.ofList

let implDiagsSet =
    validatedList
    |> List.filter (fun v -> v.Ann.Kind = ImplDiag)
    |> List.map (fun v -> v.CanonicalTarget)
    |> Set.ofList

// 6. Optional matrix export (matrix/implementation-trace.json & matrix/implementation-trace.md)
if writeMatrix then
    let jsonPath = Path.Combine(matrixDir, "implementation-trace.json")
    let mdPath = Path.Combine(matrixDir, "implementation-trace.md")

    use ms = new MemoryStream()
    use w = new Utf8JsonWriter(ms, JsonWriterOptions(Indented = true))
    w.WriteStartObject()
    w.WriteString("schema", "clef.implementation-trace.v1")
    w.WriteNumber("max_spine_set", maxSpineSet)
    w.WriteNumber("total_rules", rulesList.Length)
    w.WriteNumber("linked_rules", implRulesSet.Count)
    w.WriteNumber("tested_rules", testedRulesSet.Count)
    w.WriteNumber("total_active_diagnostics", activeDiags.Length)
    w.WriteNumber("linked_diagnostics", implDiagsSet.Count)
    w.WriteNumber("total_annotations", validatedList.Length)
    w.WriteNumber("stale_annotations", staleList.Length)
    w.WriteStartArray("annotations")
    for v in validatedList do
        w.WriteStartObject()
        w.WriteString("repo", v.Ann.Repo)
        w.WriteString("file", v.Ann.RelPath)
        w.WriteNumber("line", v.Ann.Line)
        w.WriteString("symbol", v.Ann.Symbol)
        w.WriteString("kind", sprintf "%A" v.Ann.Kind)
        w.WriteString("target", v.CanonicalTarget)
        match v.Ann.PinnedSet with
        | Some p -> w.WriteNumber("pinned_set", p)
        | None -> w.WriteNull("pinned_set")
        w.WriteNumber("added_in_set", v.AddedInSet)
        w.WriteNumber("latest_impact_set", v.LatestImpactSet)
        w.WriteBoolean("stale", v.IsStale)
        w.WriteStartArray("impacts_after_pin")
        for imp in v.ImpactReasonsAfterPin do
            w.WriteStartObject()
            w.WriteNumber("set", imp.SetNum)
            w.WriteString("reason", imp.Reason)
            w.WriteEndObject()
        w.WriteEndArray()
        w.WriteEndObject()
    w.WriteEndArray()
    w.WriteEndObject()
    w.Flush()
    writeUtf8 jsonPath (Encoding.UTF8.GetString(ms.ToArray()) + "\n")

    let sb = StringBuilder()
    let ln (s: string) = sb.Append(s).Append('\n') |> ignore
    ln "# Clef Implementation & Change-Set Traceability Matrix"
    ln ""
    ln (sprintf "> Generated automatically by `scripts/trace-impl.fsx --write-matrix` against spine Set **%04d** (%d files scanned)." maxSpineSet filesScanned)
    ln ""
    ln "## Coverage Summary"
    ln ""
    ln "| Metric | Count |"
    ln "|---|---:|"
    ln $"| Normative rules in spine | {rulesList.Length} |"
    ln $"| Rules linked to compiler implementations | {implRulesSet.Count} |"
    ln $"| Rules linked to conformance tests | {testedRulesSet.Count} |"
    ln $"| Active `CLEF` diagnostics in registry | {activeDiags.Length} |"
    ln $"| Diagnostics linked to compiler emitters | {implDiagsSet.Count} |"
    ln $"| Total verified source annotations | {validatedList.Length} |"
    ln $"| **Stale / impacted annotations (`pin < latest`)** | **{staleList.Length}** |"
    ln ""
    if not staleList.IsEmpty then
        ln "## Stale / Impacted Functions (Action Required)"
        ln ""
        ln "| File | Symbol | Target | Pinned | Latest | Impacting Change Sets |"
        ln "|---|---|---|---:|---:|---|"
        for v in staleList do
            let pinStr = match v.Ann.PinnedSet with Some p -> sprintf "%04d" p | None -> "—"
            let reasons = v.ImpactReasonsAfterPin |> List.map (fun i -> $"Set {i.SetNum:D4} ({i.Reason})") |> String.concat "; "
            ln $"| `{v.Ann.RelPath}:{v.Ann.Line}` | `{v.Ann.Symbol}` | `{v.CanonicalTarget}` | {pinStr} | {v.LatestImpactSet:D4} | {escapeCell reasons} |"
        ln ""
    ln "## Linked Compiler Functions & Tests"
    ln ""
    ln "| Target | Kind | Pinned Set | Latest Set | Status | Location | Symbol |"
    ln "|---|---|---:|---:|---|---|---|"
    for v in validatedList |> List.sortBy (fun x -> x.CanonicalTarget, x.Ann.RelPath, x.Ann.Line) do
        let pinStr = match v.Ann.PinnedSet with Some p -> sprintf "%04d" p | None -> "—"
        let status = if v.IsStale then "**STALE**" else "current"
        ln $"| `{v.CanonicalTarget}` | `{v.Ann.Kind}` | {pinStr} | {v.LatestImpactSet:D4} | {status} | `{v.Ann.RelPath}:{v.Ann.Line}` | `{v.Ann.Symbol}` |"
    writeUtf8 mdPath (sb.ToString().TrimEnd() + "\n")
    printfn "Wrote %s and %s" jsonPath mdPath

// 7. Standard summary & exit status
printfn ""
printfn "trace-impl summary: files_scanned=%d, annotations=%d, linked_rules=%d/%d, tested_rules=%d/%d, linked_diags=%d/%d, stale=%d, warnings=%d, errors=%d"
    filesScanned validatedList.Length implRulesSet.Count rulesList.Length testedRulesSet.Count rulesList.Length implDiagsSet.Count activeDiags.Length staleList.Length warnings.Count errors.Count

if warnings.Count > 0 then
    printfn "\nWarnings (%d):" warnings.Count
    for w in warnings do printfn "  WARN: %s" w

if staleList.Length > 0 then
    printfn "\nStale / impacted annotations (%d):" staleList.Length
    for v in staleList do
        let pinStr = match v.Ann.PinnedSet with Some p -> sprintf "@%04d" p | None -> "(unpinned)"
        let reasons = v.ImpactReasonsAfterPin |> List.map (fun i -> $"Set {i.SetNum:D4}: {i.Reason}") |> String.concat "; "
        printfn "  STALE: %s:%d (%s) -> %s pinned %s, latest @%04d [%s]" v.Ann.RelPath v.Ann.Line v.Ann.Symbol v.CanonicalTarget pinStr v.LatestImpactSet reasons

if errors.Count > 0 then
    printfn "\nErrors (%d):" errors.Count
    for e in errors do printfn "  ERROR: %s" e
    exit 1

if failOnStale && staleList.Length > 0 then
    exit 2
