#load "SpineLib.fsx"

open System
open System.Collections.Generic
open System.IO
open System.Text
open System.Text.Json
open System.Text.RegularExpressions
open SpineLib

type BandConfig = {
    Name: string
    Start: int
    End: int
    mutable NextNumber: int
    Label: string
}

type ActiveDiag = {
    Code: string
    Key: string
    Band: string
    Chapter: string
    Section: string
    AddedInSet: int
    FileName: string
    Severity: string
    Status: string
    AssignedAt: string
    PreviousCodes: string list
    RaisedBy: string list
    Summary: string
}

type RetiredDiag = {
    Code: string
    Key: string
    Band: string
    Status: string
    RetiredAt: string
    RetiredReason: string
    SupersededBy: string option
    Summary: string
}

type AuditEvent = {
    Timestamp: string
    Action: string
    Code: string
    Key: string
    Band: string
    Details: string
}

type LiveDiag = {
    Key: string
    FileName: string
    Seq: int
    Parent: string
    Chapter: string
    ExplicitCode: string
    Title: string
    Summary: string
    RaisedBy: string list
    Severity: string
}

let bandOrder = [ "program"; "lexical"; "types"; "expressions"; "contracts"; "modules"; "representation" ]

let chapterToBand (chapter: string) : string =
    match chapter with
    | "ch.program-structure" | "ch.conformance" | "ch.operation-placement" -> "program"
    | "ch.lexical-structure" -> "lexical"
    | "ch.types" -> "types"
    | "ch.expressions" -> "expressions"
    | "ch.erasable-contracts" -> "contracts"
    | "ch.modules" -> "modules"
    | "ch.representation" -> "representation"
    | _ -> "expressions"

let inferSeverity (key: string) (summary: string) : string =
    if key = "diag.CCS8901" || key = "diag.CCS8902" then "warning"
    elif key = "diag.CCS0039" then "info"
    elif Regex.IsMatch(summary, @"(?i)\bwarning\b") then "warning"
    else "error"

let loadLiveDiagnostics (duckDb: string) (spineDir: string) : LiveDiag list =
    let spineUnix = toUnixPath (Path.GetFullPath spineDir)
    let sql = $"""
CREATE TEMP TABLE f AS
SELECT parse_filename(filename) AS file_name,
       CAST(regexp_extract(parse_filename(filename), '^(\d+)', 1) AS INTEGER) AS seq,
       content
FROM read_text('{spineUnix}/[0-9][0-9][0-9][0-9]-*.md');
CREATE MACRO blocks(c, g) AS regexp_extract_all(c, '(?sm)^:::(\w+)\{{([^}}]*)\}}[ \t]*\r?\n(.*?)^:::[ \t]*\r?$', g);
CREATE TEMP TABLE b AS
SELECT file_name, seq,
       unnest(blocks(content, 1)) AS op,
       unnest(blocks(content, 2)) AS attrs,
       unnest(blocks(content, 3)) AS body
FROM f;
CREATE TEMP TABLE k AS
SELECT file_name, seq,
       regexp_extract(attrs, 'key=([\w.\-]+)', 1) AS key,
       regexp_extract(attrs, 'kind=(\w+)', 1) AS kind,
       regexp_extract(attrs, 'parent=([\w.\-]+)', 1) AS parent,
       regexp_extract(attrs, 'raises=([\w.\-]+)', 1) AS raises,
       regexp_extract(attrs, 'code=([A-Z]+[0-9]+)', 1) AS explicit_code,
       body
FROM b WHERE op = 'add';
CREATE TEMP TABLE ch_map AS
WITH RECURSIVE w AS (
  SELECT key, key AS chapter_key FROM k WHERE kind = 'chapter'
  UNION ALL
  SELECT c.key, w.chapter_key FROM k c JOIN w ON c.parent = w.key
)
SELECT * FROM w;
SELECT d.key, d.file_name, d.seq, d.parent, m.chapter_key, d.explicit_code, d.body,
       (SELECT string_agg(r.key, ',' ORDER BY r.key) FROM k r WHERE r.raises = d.key) AS raised_by
FROM k d LEFT JOIN ch_map m ON m.key = d.key
WHERE d.kind = 'diagnostic'
ORDER BY d.seq, d.key;
"""
    let rc, stdout, stderr = runDuckDbWithFile duckDb "-json" sql
    if rc <> 0 then failwithf "DuckDB diagnostic query failed (exit %d): %s" rc stderr
    let trimmed = stdout.Trim()
    if String.IsNullOrWhiteSpace trimmed || trimmed = "[]" then []
    else
        use doc = JsonDocument.Parse(trimmed)
        [ for el in doc.RootElement.EnumerateArray() do
            let key = getJsonString el "key"
            let title, summary = splitTitleBody (getJsonString el "body")
            let cleanSummary = Regex.Replace(stripLinks summary, @"\r?\n", " ").Trim()
            let raisedRaw = getJsonString el "raised_by"
            let raisedBy =
                if String.IsNullOrWhiteSpace raisedRaw then []
                else raisedRaw.Split(',', StringSplitOptions.RemoveEmptyEntries) |> Array.map (fun s -> s.Trim()) |> Array.toList
            {
                Key = key
                FileName = getJsonString el "file_name"
                Seq = getJsonInt el "seq"
                Parent = getJsonString el "parent"
                Chapter = getJsonString el "chapter_key"
                ExplicitCode = getJsonString el "explicit_code"
                Title = title
                Summary = cleanSummary
                RaisedBy = raisedBy
                Severity = inferSeverity key cleanSummary
            } ]

let loadRegistry (regPath: string) =
    use doc = JsonDocument.Parse(readUtf8 regPath)
    let root = doc.RootElement
    let schemaVersion = getJsonInt root "schema_version"
    let prefix = getJsonString root "prefix"
    let digits = getJsonInt root "digits"
    let bands = Dictionary<string, BandConfig>()
    for prop in root.GetProperty("bands").EnumerateObject() do
        let v = prop.Value
        bands.[prop.Name] <- {
            Name = prop.Name
            Start = getJsonInt v "start"
            End = getJsonInt v "end"
            NextNumber = getJsonInt v "next_number"
            Label = getJsonString v "label"
        }
    let active =
        [ for el in root.GetProperty("active").EnumerateArray() do
            {
                Code = getJsonString el "code"
                Key = getJsonString el "key"
                Band = getJsonString el "band"
                Chapter = getJsonString el "chapter"
                Section = getJsonString el "section"
                AddedInSet = getJsonInt el "added_in_set"
                FileName = getJsonString el "file_name"
                Severity = getJsonString el "severity"
                Status = getJsonString el "status"
                AssignedAt = getJsonString el "assigned_at"
                PreviousCodes = getJsonStringList el "previous_codes"
                RaisedBy = getJsonStringList el "raised_by"
                Summary = getJsonString el "summary"
            } ]
    let retired =
        [ for el in root.GetProperty("retired").EnumerateArray() do
            let sup = getJsonString el "superseded_by"
            {
                Code = getJsonString el "code"
                Key = getJsonString el "key"
                Band = getJsonString el "band"
                Status = getJsonString el "status"
                RetiredAt = getJsonString el "retired_at"
                RetiredReason = getJsonString el "retired_reason"
                SupersededBy = if String.IsNullOrWhiteSpace sup then None else Some sup
                Summary = getJsonString el "summary"
            } ]
    let events =
        [ for el in root.GetProperty("events").EnumerateArray() do
            {
                Timestamp = getJsonString el "timestamp"
                Action = getJsonString el "action"
                Code = getJsonString el "code"
                Key = getJsonString el "key"
                Band = getJsonString el "band"
                Details = getJsonString el "details"
            } ]
    schemaVersion, prefix, digits, bands, active, retired, events

let formatCode (prefix: string) (digits: int) (n: int) : string =
    prefix + n.ToString("D" + string digits)

let writeStringArray (w: Utf8JsonWriter) (name: string) (items: string list) =
    w.WriteStartArray(name)
    for s in items do w.WriteStringValue(s)
    w.WriteEndArray()

let saveRegistry
    (regPath: string)
    (schemaVersion: int)
    (prefix: string)
    (digits: int)
    (updatedAt: string)
    (bands: Dictionary<string, BandConfig>)
    (active: ActiveDiag list)
    (retired: RetiredDiag list)
    (events: AuditEvent list) =
    use ms = new MemoryStream()
    let opts = JsonWriterOptions(Indented = true)
    use w = new Utf8JsonWriter(ms, opts)
    w.WriteStartObject()
    w.WriteNumber("schema_version", schemaVersion)
    w.WriteString("prefix", prefix)
    w.WriteNumber("digits", digits)
    w.WriteString("updated_at", updatedAt)

    w.WriteStartObject("bands")
    for bn in bandOrder do
        if bands.ContainsKey bn then
            let b = bands.[bn]
            w.WriteStartObject(bn)
            w.WriteNumber("start", b.Start)
            w.WriteNumber("end", b.End)
            w.WriteNumber("next_number", b.NextNumber)
            w.WriteString("label", b.Label)
            w.WriteEndObject()
    w.WriteEndObject()

    w.WriteStartArray("active")
    for a in active do
        w.WriteStartObject()
        w.WriteString("code", a.Code)
        w.WriteString("key", a.Key)
        w.WriteString("band", a.Band)
        w.WriteString("chapter", a.Chapter)
        w.WriteString("section", a.Section)
        w.WriteNumber("added_in_set", a.AddedInSet)
        w.WriteString("file_name", a.FileName)
        w.WriteString("severity", a.Severity)
        w.WriteString("status", a.Status)
        w.WriteString("assigned_at", a.AssignedAt)
        writeStringArray w "previous_codes" a.PreviousCodes
        writeStringArray w "raised_by" a.RaisedBy
        w.WriteString("summary", a.Summary)
        w.WriteEndObject()
    w.WriteEndArray()

    w.WriteStartArray("retired")
    for r in retired do
        w.WriteStartObject()
        w.WriteString("code", r.Code)
        w.WriteString("key", r.Key)
        w.WriteString("band", r.Band)
        w.WriteString("status", r.Status)
        w.WriteString("retired_at", r.RetiredAt)
        w.WriteString("retired_reason", r.RetiredReason)
        match r.SupersededBy with
        | Some s -> w.WriteString("superseded_by", s)
        | None -> w.WriteNull("superseded_by")
        w.WriteString("summary", r.Summary)
        w.WriteEndObject()
    w.WriteEndArray()

    w.WriteStartArray("events")
    for ev in events do
        w.WriteStartObject()
        w.WriteString("timestamp", ev.Timestamp)
        w.WriteString("action", ev.Action)
        w.WriteString("code", ev.Code)
        w.WriteString("key", ev.Key)
        w.WriteString("band", ev.Band)
        w.WriteString("details", ev.Details)
        w.WriteEndObject()
    w.WriteEndArray()

    w.WriteEndObject()
    w.Flush()
    let json = Encoding.UTF8.GetString(ms.ToArray()) + "\n"
    writeUtf8 regPath json

let writeCatalogFiles
    (repoRoot: string)
    (prefix: string)
    (digits: int)
    (nowIso: string)
    (today: string)
    (bands: Dictionary<string, BandConfig>)
    (active: ActiveDiag list)
    (retired: RetiredDiag list) =
    let specCatPath = Path.Combine(repoRoot, "spec", "diagnostics-catalog.md")
    let matrixJsonPath = Path.Combine(repoRoot, "matrix", "diagnostics-table.json")

    let sb = StringBuilder()
    let ln (s: string) = sb.Append(s).Append('\n') |> ignore

    ln "---"
    ln "title: \"Clef Compiler Diagnostics Catalog\""
    ln "weight: 990"
    ln "category: Compiler"
    ln "status: normative"
    ln "description: \"Unified Clef compiler diagnostics catalog (CLEF1001–CLEF7999) with active codes, legacy code history, and permanent retirement tombstones.\""
    ln "---"
    ln ""
    ln "# Clef Compiler Diagnostics Catalog"
    ln ""
    ln $"> *Generated automatically from `spine/diagnostics-registry.json` on {today}. Active: **{active.Length}** | Retired: **{retired.Length}**.*"
    ln ""
    ln "## Band Allocation Summary"
    ln ""
    ln "| Band | Range | Next Free | Active | Subsystem |"
    ln "|---|---|---|---:|---|"
    for bn in bandOrder do
        if bands.ContainsKey bn then
            let b = bands.[bn]
            let cnt = active |> List.filter (fun a -> a.Band = bn) |> List.length
            let nextCode = formatCode prefix digits b.NextNumber
            let rStart = formatCode prefix digits b.Start
            let rEnd = formatCode prefix digits b.End
            ln $"| `{bn}` | `{rStart}`–`{rEnd}` | `{nextCode}` | {cnt} | {b.Label} |"
    ln ""
    ln $"## Active Diagnostics ({active.Length})"
    ln ""
    for bn in bandOrder do
        if bands.ContainsKey bn then
            let b = bands.[bn]
            let items = active |> List.filter (fun a -> a.Band = bn)
            if not items.IsEmpty then
                ln $"### {b.Label} (`{bn}`)"
                ln ""
                ln "| Code | Severity | Spine Key | Legacy Code(s) | Set | Summary |"
                ln "|---|---|---|---|---:|---|"
                for it in items do
                    let prev =
                        if it.PreviousCodes.IsEmpty then "—"
                        else it.PreviousCodes |> List.map (fun c -> $"`{c}`") |> String.concat ", "
                    let sum = escapeCell it.Summary
                    ln $"| <a id=\"{it.Code}\"></a>`{it.Code}` | {it.Severity} | `{it.Key}` | {prev} | {it.AddedInSet} | {sum} |"
                ln ""

    ln $"## Retired Diagnostics History ({retired.Length})"
    ln ""
    ln "Retired codes are permanently reserved and **never reused**."
    ln ""
    ln "| Retired Code | Spine Key | Retired On | Superseded By | Reason |"
    ln "|---|---|---|---|---|"
    for r in retired do
        let sup = match r.SupersededBy with Some s -> $"`{s}`" | None -> "—"
        let rsn = escapeCell r.RetiredReason
        ln $"| `{r.Code}` | `{r.Key}` | {r.RetiredAt} | {sup} | {rsn} |"
    ln ""

    writeUtf8 specCatPath (sb.ToString())

    use ms = new MemoryStream()
    let opts = JsonWriterOptions(Indented = true)
    use w = new Utf8JsonWriter(ms, opts)
    w.WriteStartObject()
    w.WriteString("generated_at", nowIso)
    w.WriteString("prefix", prefix)
    w.WriteStartArray("active")
    for a in active do
        w.WriteStartObject()
        w.WriteString("code", a.Code)
        w.WriteString("key", a.Key)
        w.WriteString("severity", a.Severity)
        w.WriteString("band", a.Band)
        w.WriteString("chapter", a.Chapter)
        w.WriteString("section", a.Section)
        writeStringArray w "legacy_codes" a.PreviousCodes
        w.WriteString("summary", a.Summary)
        w.WriteEndObject()
    w.WriteEndArray()
    w.WriteStartArray("retired")
    for r in retired do
        w.WriteStartObject()
        w.WriteString("code", r.Code)
        w.WriteString("key", r.Key)
        w.WriteString("retired_at", r.RetiredAt)
        match r.SupersededBy with
        | Some s -> w.WriteString("superseded_by", s)
        | None -> w.WriteNull("superseded_by")
        w.WriteString("reason", r.RetiredReason)
        w.WriteEndObject()
    w.WriteEndArray()
    w.WriteEndObject()
    w.Flush()
    writeUtf8 matrixJsonPath (Encoding.UTF8.GetString(ms.ToArray()) + "\n")

// ---- Main ----
let args = parseCliArgs (fsi.CommandLineArgs |> Array.skip 1)
let scriptDir = __SOURCE_DIRECTORY__
let repoRoot = repoRootFromScript scriptDir

let spineDir = args |> tryGetArg "spine" |> Option.defaultValue (Path.Combine(repoRoot, "spine")) |> Path.GetFullPath
let regPath = args |> tryGetArg "registry" |> Option.defaultValue (Path.Combine(spineDir, "diagnostics-registry.json")) |> Path.GetFullPath
let duckDb = resolveDuckDb (tryGetArg "duckdb" args)

let checkOnly = hasFlag "check-only" args
let writeSpine = hasFlag "write-spine" args
let writeCatalog = hasFlag "write-catalog" args
let retireKey = tryGetArg "retire-key" args
let retireReason = tryGetArg "retire-reason" args |> Option.defaultValue "Explicitly retired via sync-diagnostics.fsx."
let supersededBy = tryGetArg "superseded-by" args

let nowIso = DateTimeOffset.Now.ToString("yyyy-MM-ddTHH:mm:ssK")
let today = DateTimeOffset.Now.ToString("yyyy-MM-dd")

let liveDiags = loadLiveDiagnostics duckDb spineDir
let liveByKey = liveDiags |> List.map (fun d -> d.Key, d) |> Map.ofList

let schemaVersion, prefix, digits, bands, initActive, initRetired, initEvents = loadRegistry regPath

if checkOnly then
    let issues = ResizeArray<string>()
    let activeByKey = initActive |> List.map (fun a -> a.Key, a) |> Map.ofList
    let activeCodes = HashSet<string>()
    let retiredCodes = HashSet<string>()

    for r in initRetired do
        if not (retiredCodes.Add r.Code) then
            issues.Add($"Duplicate retired code: {r.Code}")

    for a in initActive do
        if not (activeCodes.Add a.Code) then
            issues.Add($"Duplicate active code: {a.Code}")
        if retiredCodes.Contains a.Code then
            issues.Add($"Code '{a.Code}' is both active and retired!")
        if not (liveByKey.ContainsKey a.Key) then
            issues.Add($"Active registry key '{a.Key}' ({a.Code}) is missing from spine/ (needs retirement).")
        if bands.ContainsKey a.Band then
            let b = bands.[a.Band]
            let m = Regex.Match(a.Code, $"^{Regex.Escape prefix}([0-9]{{{digits}}})$")
            if not m.Success then
                issues.Add($"Active code '{a.Code}' does not match {prefix} + {digits} digits.")
            else
                let n = int m.Groups.[1].Value
                if n < b.Start || n > b.End || n >= b.NextNumber then
                    issues.Add($"Active code '{a.Code}' outside band '{a.Band}' range [{b.Start}..{b.End}] / next {b.NextNumber}.")

    for d in liveDiags do
        match activeByKey.TryFind d.Key with
        | None ->
            issues.Add($"Live spine diagnostic '{d.Key}' ({d.FileName}) has no active registry entry.")
        | Some a ->
            if d.ExplicitCode <> a.Code then
                issues.Add($"Spine block for '{d.Key}' has code='{d.ExplicitCode}' but registry expects '{a.Code}'.")

    if issues.Count > 0 then
        eprintfn "diagnostic registry checks: %d issue(s)" issues.Count
        for msg in issues do eprintfn "  - %s" msg
        exit 1
    else
        printfn "diagnostic registry checks: 0 issues (active: %d, retired: %d, events: %d)" initActive.Length initRetired.Length initEvents.Length
        exit 0

// Mutating sync mode
let activeMap = Dictionary<string, ActiveDiag>()
for a in initActive do activeMap.[a.Key] <- a
let retiredList = ResizeArray<RetiredDiag>(initRetired)
let retiredCodeSet = HashSet<string>(initRetired |> List.map (fun r -> r.Code))
let activeCodeSet = HashSet<string>(initActive |> List.map (fun a -> a.Code))
let eventList = ResizeArray<AuditEvent>(initEvents)

let mutable assignedCount = 0
let mutable retiredCount = 0
let mutable updatedCount = 0

let allocateCode (bandName: string) : string =
    let b = bands.[bandName]
    let mutable n = b.NextNumber
    let mutable code = formatCode prefix digits n
    while retiredCodeSet.Contains code || activeCodeSet.Contains code do
        n <- n + 1
        code <- formatCode prefix digits n
    if n > b.End then failwithf "Diagnostic band '%s' exhausted!" bandName
    b.NextNumber <- n + 1
    activeCodeSet.Add code |> ignore
    code

let retireEntry (key: string) (reason: string) (sup: string option) =
    if activeMap.ContainsKey key then
        let a = activeMap.[key]
        activeMap.Remove key |> ignore
        activeCodeSet.Remove a.Code |> ignore
        retiredCodeSet.Add a.Code |> ignore
        retiredList.Add {
            Code = a.Code
            Key = a.Key
            Band = a.Band
            Status = "retired"
            RetiredAt = today
            RetiredReason = reason
            SupersededBy = sup
            Summary = a.Summary
        }
        eventList.Add {
            Timestamp = nowIso
            Action = "retired"
            Code = a.Code
            Key = a.Key
            Band = a.Band
            Details = reason
        }
        retiredCount <- retiredCount + 1

// Explicit retirement
match retireKey with
| Some rk -> retireEntry rk retireReason supersededBy
| None -> ()

// Auto-retire keys removed from spine/
let removedKeys =
    activeMap.Keys
    |> Seq.filter (fun k -> not (liveByKey.ContainsKey k))
    |> Seq.toList
for k in removedKeys do
    retireEntry k "Removed from active spine change sets." None

// Assign new & refresh metadata
for d in liveDiags do
    let band = chapterToBand d.Chapter
    if activeMap.ContainsKey d.Key then
        let cur = activeMap.[d.Key]
        let updated =
            { cur with
                Chapter = d.Chapter
                Section = d.Parent
                AddedInSet = d.Seq
                FileName = d.FileName
                Severity = d.Severity
                RaisedBy = d.RaisedBy
                Summary = d.Summary }
        if updated <> cur then
            activeMap.[d.Key] <- updated
            updatedCount <- updatedCount + 1
    else
        let newCode = allocateCode band
        let legacyFromKey =
            let m = Regex.Match(d.Key, @"^diag\.((?:CCS|CLEF)[0-9]{4})$")
            if m.Success && m.Groups.[1].Value <> newCode then Some m.Groups.[1].Value else None
        let prevCodes =
            [
                if not (String.IsNullOrWhiteSpace d.ExplicitCode) && d.ExplicitCode <> newCode then yield d.ExplicitCode
                match legacyFromKey with Some c -> yield c | None -> ()
            ]
            |> List.distinct
        for legacyCode in prevCodes do
            if not (retiredCodeSet.Contains legacyCode) then
                retiredCodeSet.Add legacyCode |> ignore
                retiredList.Add {
                    Code = legacyCode
                    Key = d.Key
                    Band = band
                    Status = "retired"
                    RetiredAt = today
                    RetiredReason = $"Renumbered to unified CLEF band code {newCode}."
                    SupersededBy = Some newCode
                    Summary = d.Summary
                }
                retiredCount <- retiredCount + 1
        activeMap.[d.Key] <- {
            Code = newCode
            Key = d.Key
            Band = band
            Chapter = d.Chapter
            Section = d.Parent
            AddedInSet = d.Seq
            FileName = d.FileName
            Severity = d.Severity
            Status = "active"
            AssignedAt = today
            PreviousCodes = prevCodes
            RaisedBy = d.RaisedBy
            Summary = d.Summary
        }
        eventList.Add {
            Timestamp = nowIso
            Action = "assigned"
            Code = newCode
            Key = d.Key
            Band = band
            Details =
                if prevCodes.IsEmpty then $"Assigned {newCode} to {d.Key}."
                else
                    let legacyStr = String.concat ", " prevCodes
                    $"Assigned {newCode} to {d.Key} (retired legacy {legacyStr})."
        }
        assignedCount <- assignedCount + 1

let sortedActive = activeMap.Values |> Seq.sortBy (fun a -> a.Code) |> Seq.toList
let sortedRetired = retiredList |> Seq.sortBy (fun r -> r.Code, r.Key) |> Seq.toList
let finalEvents = eventList |> Seq.toList

if assignedCount > 0 || retiredCount > 0 || updatedCount > 0 then
    saveRegistry regPath schemaVersion prefix digits nowIso bands sortedActive sortedRetired finalEvents

let mutable spineFilesUpdated = 0
if writeSpine then
    let byFile = liveDiags |> List.groupBy (fun d -> d.FileName)
    for fileName, items in byFile do
        let fullPath = Path.Combine(spineDir, fileName)
        let orig = readUtf8 fullPath
        let mutable text = orig
        for item in items do
            let targetCode = activeMap.[item.Key].Code
            let pat = $@"(?sm)(^:::add\{{[^}}]*\bkey={Regex.Escape item.Key}\b[^}}]*)\}}([ \t]*\r?\n.*?^:::[ \t]*\r?$)"
            text <-
                Regex.Replace(
                    text,
                    pat,
                    MatchEvaluator(fun m ->
                        let header = m.Groups.[1].Value
                        let rest = m.Groups.[2].Value
                        let newHeader =
                            if Regex.IsMatch(header, @"\bcode=[A-Z]+[0-9]+") then
                                Regex.Replace(header, @"\bcode=[A-Z]+[0-9]+", $"code={targetCode}")
                            else
                                $"{header} code={targetCode}"
                        $"{newHeader}}}{rest}"
                    )
                )
        if text <> orig then
            writeUtf8 fullPath text
            spineFilesUpdated <- spineFilesUpdated + 1

if writeCatalog then
    writeCatalogFiles repoRoot prefix digits nowIso today bands sortedActive sortedRetired

printfn "sync-diagnostics complete: assigned=%d, retired=%d, metadata_updated=%d, spine_files_updated=%d" assignedCount retiredCount updatedCount spineFilesUpdated
printfn "totals: active=%d, retired=%d, events=%d" sortedActive.Length sortedRetired.Length finalEvents.Length
