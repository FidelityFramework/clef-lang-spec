// Checks the Clef language specification in spec/ against itself and registry/.
//
// Usage:
//   dotnet fsi --nologo --exec scripts/check-spec.fsx
//   dotnet fsi --nologo --exec scripts/check-spec.fsx -- --sync-annexes
//   dotnet fsi --nologo --exec scripts/check-spec.fsx -- --new-diagnostic <band> <diag.key> [--severity error|warning|info] [--summary "..."] [--rule rule.id]
//   dotnet fsi --nologo --exec scripts/check-spec.fsx -- --record-revision "<subject>" [--rule rule.id ...] [--add-rule rule.id:party ...]
//   dotnet fsi --nologo --exec scripts/check-spec.fsx -- --check-trace <repo-dir> [--strict-stale] [--verbose]
//
// Design:
//   - Human-authored normative prose lives directly in spec/*.md (weighted Hugo chapters).
//   - Machine-checked registries live in registry/diagnostics.json and registry/revisions.json.
//   - spec/annex-a-diagnostics.md and spec/annex-b-revision-history.md are generated
//     deterministically from registry/ via --sync-annexes and verified byte-for-byte.
//   - Compiler @spec-rule / @spec-diag pins are verified against registry/ via --check-trace.

open System
open System.Collections.Generic
open System.IO
open System.Security.Cryptography
open System.Text
open System.Text.Encodings.Web
open System.Text.Json
open System.Text.Json.Nodes
open System.Text.RegularExpressions

let repo = Path.GetFullPath(Path.Combine(__SOURCE_DIRECTORY__, ".."))
let specDir = Path.Combine(repo, "spec")
let revisionsPath = Path.Combine(repo, "registry", "revisions.json")
let diagnosticsPath = Path.Combine(repo, "registry", "diagnostics.json")
let annexDiagFile = "annex-a-diagnostics.md"
let annexRevFile = "annex-b-revision-history.md"

let argv = fsi.CommandLineArgs |> Array.skip 1 |> Array.filter (fun a -> a <> "--")
let hasFlag (name: string) = Array.contains name argv
let argValue (name: string) =
    match Array.tryFindIndex ((=) name) argv with
    | Some i when i + 1 < argv.Length -> Some argv.[i + 1]
    | _ -> None
let argValues (name: string) =
    [ for i in 0 .. argv.Length - 2 do
          if argv.[i] = name then yield argv.[i + 1] ]

let utf8 = UTF8Encoding(false)
let jsonOpts = JsonSerializerOptions(WriteIndented = true, Encoder = JavaScriptEncoder.UnsafeRelaxedJsonEscaping)
let writeJson (path: string) (node: JsonNode) =
    File.WriteAllText(path, node.ToJsonString(jsonOpts) + "\n", utf8)

let sha256Short (text: string) =
    let norm = Regex.Replace(text, @"\s+", " ").Trim()
    Convert.ToHexString(SHA256.HashData(utf8.GetBytes norm)).Substring(0, 16).ToLowerInvariant()

let escapeCell (s: string) =
    s.Replace("|", @"\|").Replace("\r", "").Replace("\n", " ").Trim()

// ---------------------------------------------------------------- deterministic annex renderers
let renderAnnexA (diagDoc: JsonObject) : string =
    let sb = StringBuilder()
    let appendLine (s: string) = sb.Append(s).Append('\n') |> ignore

    appendLine "---"
    appendLine "title: \"Annex A: Diagnostics Catalogue\""
    appendLine "weight: 900"
    appendLine "category: Compiler"
    appendLine "status: normative"
    appendLine "---"
    appendLine ""
    appendLine "This annex is generated deterministically from `registry/diagnostics.json`."
    appendLine "Do not edit it by hand; update the registry and run `dotnet fsi --nologo --exec scripts/check-spec.fsx -- --sync-annexes`."
    appendLine ""

    let bandsObj = diagDoc.["bands"].AsObject()
    let activeArr = diagDoc.["active"].AsArray()
    let retiredArr = diagDoc.["retired"].AsArray()

    let activeByBand = Dictionary<string, ResizeArray<JsonObject>>()
    for kv in bandsObj do
        activeByBand.[kv.Key] <- ResizeArray<JsonObject>()
    for node in activeArr do
        let obj = node.AsObject()
        let band = obj.["band"].GetValue<string>()
        if not (activeByBand.ContainsKey band) then
            activeByBand.[band] <- ResizeArray<JsonObject>()
        activeByBand.[band].Add(obj)

    appendLine "## Band Allocation"
    appendLine ""
    appendLine "| Band | Range | Next Free | Active | Subsystem |"
    appendLine "|---|---|---|---:|---|"
    for kv in bandsObj do
        let b = kv.Value.AsObject()
        let startN = b.["start"].GetValue<int>()
        let endN = b.["end"].GetValue<int>()
        let nextN = b.["next_number"].GetValue<int>()
        let label = escapeCell (b.["label"].GetValue<string>())
        let count = activeByBand.[kv.Key].Count
        appendLine $"| `{kv.Key}` | `CLEF{startN:D4}`..`CLEF{endN:D4}` | `CLEF{nextN:D4}` | {count} | {label} |"

    appendLine ""
    appendLine $"## Active Diagnostics ({activeArr.Count})"
    appendLine ""

    for kv in bandsObj do
        let b = kv.Value.AsObject()
        let label = b.["label"].GetValue<string>()
        let items = activeByBand.[kv.Key] |> Seq.sortBy (fun o -> o.["code"].GetValue<string>()) |> Seq.toList
        if not items.IsEmpty then
            appendLine $"### {label} (`{kv.Key}`)"
            appendLine ""
            for obj in items do
                let code = obj.["code"].GetValue<string>()
                let key = obj.["key"].GetValue<string>()
                let sev = obj.["severity"].GetValue<string>()
                let summary = obj.["summary"].GetValue<string>().Trim()
                let raisedBy =
                    obj.["raised_by"].AsArray()
                    |> Seq.map (fun n -> $"`{n.GetValue<string>()}`")
                    |> String.concat ", "
                let prevCodes =
                    match obj.["previous_codes"] with
                    | null -> []
                    | arr -> arr.AsArray() |> Seq.map (fun n -> $"`{n.GetValue<string>()}`") |> Seq.toList
                appendLine $"<a id=\"{code}\"></a><a id=\"{key}\"></a>"
                appendLine $"#### {code} (`{key}`)"
                appendLine ""
                appendLine $"- **Severity:** `{sev}`"
                appendLine $"- **Raised by:** {raisedBy}"
                if not prevCodes.IsEmpty then
                    let joined = String.concat ", " prevCodes
                    appendLine $"- **Legacy code(s):** {joined}"
                appendLine $"- **Summary:** {summary}"
                appendLine ""

    appendLine $"## Retired Diagnostics ({retiredArr.Count})"
    appendLine ""
    appendLine "Retired diagnostic codes are never reassigned."
    appendLine ""
    appendLine "| Code | Key | Superseded By | Reason |"
    appendLine "|---|---|---|---|"
    let sortedRetired =
        retiredArr
        |> Seq.map (fun n -> n.AsObject())
        |> Seq.sortBy (fun o -> o.["code"].GetValue<string>())
    for obj in sortedRetired do
        let code = obj.["code"].GetValue<string>()
        let key = obj.["key"].GetValue<string>()
        let target =
            match obj.["superseded_by"] with
            | null -> "-"
            | n ->
                let succ = n.GetValue<string>()
                $"[`{succ}`](#{succ})"
        let reason =
            match obj.["retired_reason"] with
            | null -> "-"
            | n -> escapeCell (n.GetValue<string>())
        appendLine $"| `{code}` | `{key}` | {target} | {reason} |"

    sb.ToString()

let renderAnnexB (revDoc: JsonObject) : string =
    let sb = StringBuilder()
    let appendLine (s: string) = sb.Append(s).Append('\n') |> ignore

    appendLine "---"
    appendLine "title: \"Annex B: Revision History\""
    appendLine "weight: 910"
    appendLine "category: Process"
    appendLine "status: informative"
    appendLine "---"
    appendLine ""
    appendLine "This annex is generated deterministically from `registry/revisions.json`."
    appendLine "Do not edit it by hand; record changes with `dotnet fsi --nologo --exec scripts/check-spec.fsx -- --record-revision \"<subject>\"` or refresh with `--sync-annexes`."
    appendLine ""
    let revArr = revDoc.["revisions"].AsArray()
    let latest = revDoc.["latest"].GetValue<int>()
    appendLine $"Latest recorded revision: **{latest:D4}** ({revArr.Count} entries)."
    appendLine ""
    appendLine "| Revision | Date | Subject |"
    appendLine "|---|---|---|"
    for node in revArr do
        let row = node.AsObject()
        let number = row.["number"].GetValue<int>()
        let date = row.["date"].GetValue<string>()
        let subject = escapeCell (row.["subject"].GetValue<string>())
        appendLine $"| {number:D4} | {date} | {subject} |"

    sb.ToString()

let writeAnnexes (diagDoc: JsonObject) (revDoc: JsonObject) =
    File.WriteAllText(Path.Combine(specDir, annexDiagFile), renderAnnexA diagDoc, utf8)
    File.WriteAllText(Path.Combine(specDir, annexRevFile), renderAnnexB revDoc, utf8)

// ---------------------------------------------------------------- load registries
let diagDoc = JsonNode.Parse(File.ReadAllText diagnosticsPath).AsObject()
let revDoc = JsonNode.Parse(File.ReadAllText revisionsPath).AsObject()

// ---------------------------------------------------------------- mutating commands (run before validation)
match argValue "--new-diagnostic" with
| Some band ->
    let idx = Array.findIndex ((=) "--new-diagnostic") argv
    if idx + 2 >= argv.Length then
        failwith "usage: --new-diagnostic <band> <diag.key> [--severity error|warning|info] [--summary \"...\"] [--rule rule.id]"
    let key = argv.[idx + 2]
    if not (key.StartsWith "diag.") then failwith "diagnostic key must start with diag."
    let activeArr = diagDoc.["active"].AsArray()
    let retiredSet = diagDoc.["retired"].AsArray() |> Seq.map (fun n -> n.["code"].GetValue<string>()) |> HashSet
    let activeSet = activeArr |> Seq.map (fun n -> n.["code"].GetValue<string>()) |> HashSet
    if activeArr |> Seq.exists (fun n -> n.["key"].GetValue<string>() = key) then
        failwithf "%s already has an assigned code" key
    let b = diagDoc.["bands"].[band]
    if isNull b then failwithf "unknown band %s" band
    let nextN = b.["next_number"].GetValue<int>()
    let endN = b.["end"].GetValue<int>()
    if nextN > endN then failwithf "band %s is exhausted" band
    let code = sprintf "CLEF%04d" nextN
    if activeSet.Contains code || retiredSet.Contains code then
        failwithf "%s is already assigned or retired" code
    let severity = defaultArg (argValue "--severity") "error"
    if not (List.contains severity [ "error"; "warning"; "info" ]) then
        failwithf "invalid severity %s (expected error, warning, or info)" severity
    let summary = defaultArg (argValue "--summary") ""
    if String.IsNullOrWhiteSpace summary then
        failwith "supply --summary \"...\" describing when this diagnostic is reported"
    let rules = argValues "--rule"
    if rules.IsEmpty then
        failwith "supply at least one --rule rule.<id> (must exist in registry/revisions.json)"
    let rulesObj = revDoc.["rules"].AsObject()
    for r in rules do
        if isNull rulesObj.[r] then failwithf "rule %s is not registered in registry/revisions.json; record it first with --record-revision --add-rule" r
        rulesObj.[r].["diagnostic"] <- JsonValue.Create(true)
    b.["next_number"] <- JsonValue.Create(nextN + 1)
    let date = DateTime.Now.ToString("yyyy-MM-dd")
    diagDoc.["updated_at"] <- JsonValue.Create(DateTimeOffset.Now.ToString("yyyy-MM-ddTHH:mm:sszzz"))
    let raisedArr = JsonArray()
    for r in rules do raisedArr.Add(JsonValue.Create(r))
    let newEntry = JsonObject(dict [
        "code", JsonValue.Create(code) :> JsonNode
        "key", JsonValue.Create(key)
        "band", JsonValue.Create(band)
        "severity", JsonValue.Create(severity)
        "status", JsonValue.Create("active")
        "assigned_at", JsonValue.Create(date)
        "previous_codes", JsonArray()
        "raised_by", raisedArr
        "summary", JsonValue.Create(summary) ])
    let mutable insertAt = activeArr.Count
    for i = 0 to activeArr.Count - 1 do
        if insertAt = activeArr.Count && String.CompareOrdinal(code, activeArr.[i].["code"].GetValue<string>()) < 0 then
            insertAt <- i
    activeArr.Insert(insertAt, newEntry)
    diagDoc.["events"].AsArray().Add(JsonObject(dict [
        "timestamp", JsonValue.Create(DateTimeOffset.Now.ToString("o")) :> JsonNode
        "action", JsonValue.Create("assigned")
        "code", JsonValue.Create(code)
        "key", JsonValue.Create(key)
        "band", JsonValue.Create(band)
        "details", JsonValue.Create($"Assigned {code} to {key}.") ]))
    writeJson diagnosticsPath diagDoc
    writeJson revisionsPath revDoc
    writeAnnexes diagDoc revDoc
    printfn "assigned %s to %s and updated %s" code key annexDiagFile
| None -> ()

match argValue "--record-revision" with
| Some subject ->
    if String.IsNullOrWhiteSpace subject then failwith "--record-revision requires a non-empty subject"
    let nextNum = revDoc.["latest"].GetValue<int>() + 1
    let date = DateTime.Now.ToString("yyyy-MM-dd")
    revDoc.["latest"] <- JsonValue.Create(nextNum)
    revDoc.["revisions"].AsArray().Add(JsonObject(dict [
        "number", JsonValue.Create(nextNum) :> JsonNode
        "date", JsonValue.Create(date)
        "subject", JsonValue.Create(subject) ]))
    let rulesObj = revDoc.["rules"].AsObject()
    for spec in argValues "--add-rule" do
        let parts = spec.Split(':', 2)
        if parts.Length <> 2 || not (parts.[0].StartsWith "rule.") then
            failwithf "invalid --add-rule %s (expected rule.<id>:<party>)" spec
        let rid, party = parts.[0], parts.[1]
        if not (List.contains party [ "program"; "implementation"; "project"; "platform-description"; "specification" ]) then
            failwithf "invalid party %s for %s" party rid
        if not (isNull rulesObj.[rid]) then failwithf "rule %s already exists" rid
        rulesObj.[rid] <- JsonObject(dict [
            "added", JsonValue.Create(nextNum) :> JsonNode
            "party", JsonValue.Create(party)
            "diagnostic", JsonValue.Create(false)
            "impacts", JsonArray()
            "hash", JsonValue.Create(sha256Short $"{rid}@{nextNum}:{subject}") ])
    for rid in argValues "--rule" do
        match rulesObj.[rid] with
        | null -> failwithf "rule %s does not exist in registry/revisions.json (use --add-rule to register it)" rid
        | node ->
            node.["impacts"].AsArray().Add(JsonObject(dict [
                "revision", JsonValue.Create(nextNum) :> JsonNode
                "reason", JsonValue.Create("text revised") ]))
            node.["hash"] <- JsonValue.Create(sha256Short $"{rid}@{nextNum}:{subject}")
    writeJson revisionsPath revDoc
    writeAnnexes diagDoc revDoc
    printfn "recorded revision %04d and updated %s" nextNum annexRevFile
| None -> ()

if hasFlag "--sync-annexes" then
    writeAnnexes diagDoc revDoc
    printfn "synced %s and %s from registry/" annexDiagFile annexRevFile

// ---------------------------------------------------------------- full validation suite
let errors = ResizeArray<string>()
let err (s: string) = errors.Add s

// 1. Obsolete process term ban
let obsolete = Regex(@"[s]pine", RegexOptions.IgnoreCase)
for path in [ revisionsPath; diagnosticsPath; Path.Combine(__SOURCE_DIRECTORY__, __SOURCE_FILE__)
              Path.Combine(repo, "README.md"); Path.Combine(repo, "CONTRIBUTING.md") ] do
    if File.Exists path && obsolete.IsMatch(File.ReadAllText path) then
        err $"{Path.GetRelativePath(repo, path)}: obsolete process term"

// 2. Load spec chapters
let files =
    Directory.GetFiles(specDir, "*.md") |> Array.map Path.GetFileName |> Array.sort
let fileSet = HashSet<string>(files)
let rawText = files |> Array.map (fun f -> f, File.ReadAllText(Path.Combine(specDir, f))) |> Map.ofArray
let lines = files |> Array.map (fun f -> f, File.ReadAllLines(Path.Combine(specDir, f))) |> Map.ofArray

let requiredChapters = [
    "front-matter.md"
    "introduction.md"
    "scope.md"
    "normative-references.md"
    "terms-and-definitions.md"
    "conformance.md"
    "change-process-management.md"
    annexDiagFile
    annexRevFile
]
for req in requiredChapters do
    if not (fileSet.Contains req) then
        err $"spec/{req}: required chapter is missing"

// 3. Front matter and unique weights (Hugo site contract)
let validCategories = set [ "Compiler"; "Language"; "Platform"; "Process"; "Representation"; "Semantics" ]
let validStatuses = set [ "normative"; "informative" ]
let weightOwners = Dictionary<int, string>()
for f in files do
    let text = rawText.[f].Replace("\r\n", "\n")
    let fmMatch = Regex.Match(text, @"\A---\n(.*?)\n---\n", RegexOptions.Singleline)
    if not fmMatch.Success then
        err $"spec/{f}: missing YAML front matter"
    else
        let fm = fmMatch.Groups.[1].Value
        let titleM = Regex.Match(fm, @"^title:\s*(.+)$", RegexOptions.Multiline)
        let weightM = Regex.Match(fm, @"^weight:\s*(\d+)\s*$", RegexOptions.Multiline)
        let catM = Regex.Match(fm, @"^category:\s*(\S+)\s*$", RegexOptions.Multiline)
        let statM = Regex.Match(fm, @"^status:\s*(\S+)\s*$", RegexOptions.Multiline)
        if not titleM.Success || String.IsNullOrWhiteSpace(titleM.Groups.[1].Value) then
            err $"spec/{f}: missing title in front matter"
        if not weightM.Success then
            err $"spec/{f}: missing numeric weight in front matter"
        else
            let w = int weightM.Groups.[1].Value
            if weightOwners.ContainsKey w then
                err $"spec/{f}: duplicate front matter weight {w} (also used by spec/{weightOwners.[w]})"
            else
                weightOwners.[w] <- f
        if not catM.Success || not (validCategories.Contains(catM.Groups.[1].Value)) then
            err $"spec/{f}: invalid or missing category in front matter"
        if not statM.Success || not (validStatuses.Contains(statM.Groups.[1].Value)) then
            err $"spec/{f}: invalid or missing status in front matter"

// 4. Markdown fences, explicit anchors, Goldmark heading slugs, and cross-links
let anchorRx = Regex("<a id=\"([^\"]+)\"></a>")
let headingRx = Regex(@"^#{1,6}\s+(.+?)\s*$")
let mdLinkStripRx = Regex(@"\[([^\]]+)\]\([^)]+\)")
let inlineCodeRx = Regex(@"`[^`]*`")
let mdLinkRx = Regex(@"\]\(([A-Za-z0-9_.\-]+\.md)(?:#([^)\s]+))?\)")
let localFragRx = Regex(@"\]\(#([^)\s]+)\)")
let activeBandClefRx = Regex(@"\b(CLEF[1-7]\d{3})\b")

// Goldmark github autoHeadingID: strip inline markdown wrappers, lowercase, keep letters/digits/_/- and turn spaces into '-' without collapsing.
let goldmarkSlug (heading: string) =
    let plain = mdLinkStripRx.Replace(heading, "$1").Replace("`", "").Replace("*", "").Trim().ToLowerInvariant()
    let sb = StringBuilder()
    for ch in plain do
        if Char.IsLetterOrDigit ch || ch = '-' || ch = '_' then
            sb.Append ch |> ignore
        elif ch = ' ' then
            sb.Append '-' |> ignore
    sb.ToString()

let explicitAnchorsByFile = Dictionary<string, HashSet<string>>()
let headingAnchorsByFile = Dictionary<string, HashSet<string>>()
let globalExplicitAnchors = Dictionary<string, ResizeArray<string * int>>()
let proseClefCodes = ResizeArray<string * string * int>()

for f in files do
    let expSet = HashSet<string>()
    let headSet = HashSet<string>()
    let slugCounts = Dictionary<string, int>()
    explicitAnchorsByFile.[f] <- expSet
    headingAnchorsByFile.[f] <- headSet
    let mutable inCode = false
    lines.[f] |> Array.iteri (fun i line ->
        let trimmed = line.TrimStart()
        if trimmed.StartsWith("```") then
            inCode <- not inCode
        elif not inCode then
            if obsolete.IsMatch line then
                err $"spec/{f}:{i + 1}: obsolete process term"
            for m in anchorRx.Matches line do
                let id = m.Groups.[1].Value
                expSet.Add id |> ignore
                if not (globalExplicitAnchors.ContainsKey id) then
                    globalExplicitAnchors.[id] <- ResizeArray()
                globalExplicitAnchors.[id].Add(f, i + 1)
            let hm = headingRx.Match line
            if hm.Success then
                let baseSlug = goldmarkSlug hm.Groups.[1].Value
                if baseSlug <> "" then
                    match slugCounts.TryGetValue baseSlug with
                    | true, n ->
                        let nextN = n + 1
                        slugCounts.[baseSlug] <- nextN
                        headSet.Add $"{baseSlug}-{nextN}" |> ignore
                    | false, _ ->
                        slugCounts.[baseSlug] <- 0
                        headSet.Add baseSlug |> ignore
            if f <> annexDiagFile then
                for m in activeBandClefRx.Matches line do
                    proseClefCodes.Add(m.Groups.[1].Value, f, i + 1))
    if inCode then
        err $"spec/{f}: unclosed code fence"

for KeyValue(id, locs) in globalExplicitAnchors do
    if locs.Count > 1 then
        let where = locs |> Seq.map (fun (f, l) -> $"spec/{f}:{l}") |> String.concat ", "
        err $"duplicate explicit anchor {id}: {where}"

for f in files do
    let mutable inCode = false
    lines.[f] |> Array.iteri (fun i line ->
        if line.TrimStart().StartsWith("```") then
            inCode <- not inCode
        elif not inCode then
            let noCode = inlineCodeRx.Replace(line, "")
            for m in mdLinkRx.Matches noCode do
                let tf = m.Groups.[1].Value
                let frag = if m.Groups.[2].Success then m.Groups.[2].Value else ""
                if not (fileSet.Contains tf) then
                    err $"spec/{f}:{i + 1}: link to missing chapter {tf}"
                elif frag <> "" && not (explicitAnchorsByFile.[tf].Contains frag || headingAnchorsByFile.[tf].Contains frag) then
                    err $"spec/{f}:{i + 1}: link to {tf}#{frag} does not resolve"
            for m in localFragRx.Matches noCode do
                let frag = m.Groups.[1].Value
                if not (explicitAnchorsByFile.[f].Contains frag || headingAnchorsByFile.[f].Contains frag) then
                    err $"spec/{f}:{i + 1}: local link #{frag} does not resolve")

// 5. Revision and rule registry validation
let latestRev = revDoc.["latest"].GetValue<int>()
let revArr = revDoc.["revisions"].AsArray()
let dateRx = Regex(@"^\d{4}-\d{2}-\d{2}$")
let mutable prevRev = 0
for node in revArr do
    let row = node.AsObject()
    let num = row.["number"].GetValue<int>()
    let date = row.["date"].GetValue<string>()
    let subject = row.["subject"].GetValue<string>()
    if num <= prevRev then
        err $"registry/revisions.json: revision {num} is out of order (after {prevRev})"
    prevRev <- num
    if not (dateRx.IsMatch date) then
        err $"registry/revisions.json: invalid date '{date}' for revision {num}"
    if String.IsNullOrWhiteSpace subject then
        err $"registry/revisions.json: empty subject for revision {num}"
if prevRev <> latestRev then
    err $"registry/revisions.json: latest ({latestRev}) does not match max revision ({prevRev})"

let rulesObj = revDoc.["rules"].AsObject()
let validParties = set [ "program"; "implementation"; "project"; "platform-description"; "specification" ]
let ruleLatestTouch = Dictionary<string, int>()
for kv in rulesObj do
    let rid = kv.Key
    let r = kv.Value.AsObject()
    if not (rid.StartsWith "rule.") then
        err $"registry/revisions.json: rule key '{rid}' does not start with rule."
    let added = r.["added"].GetValue<int>()
    if added < 1 || added > latestRev then
        err $"registry/revisions.json: rule {rid} has invalid added revision {added}"
    let party = r.["party"].GetValue<string>()
    if not (validParties.Contains party) then
        err $"registry/revisions.json: rule {rid} has invalid party '{party}'"
    if isNull r.["diagnostic"] then
        err $"registry/revisions.json: rule {rid} missing diagnostic flag"
    if isNull r.["hash"] || String.IsNullOrWhiteSpace(r.["hash"].GetValue<string>()) then
        err $"registry/revisions.json: rule {rid} has empty hash"
    let mutable latestTouch = added
    for imp in r.["impacts"].AsArray() do
        let irev = imp.["revision"].GetValue<int>()
        if irev < 1 || irev > latestRev then
            err $"registry/revisions.json: rule {rid} has invalid impact revision {irev}"
        if irev > latestTouch then latestTouch <- irev
    ruleLatestTouch.[rid] <- latestTouch

// 6. Diagnostic registry validation and cross-registry integrity
let bandsObj = diagDoc.["bands"].AsObject()
let bandRanges = ResizeArray<string * int * int>()
for kv in bandsObj do
    let b = kv.Value.AsObject()
    let sN = b.["start"].GetValue<int>()
    let eN = b.["end"].GetValue<int>()
    let nN = b.["next_number"].GetValue<int>()
    if sN > eN || nN < sN || nN > eN + 1 then
        err $"registry/diagnostics.json: band '{kv.Key}' has invalid range [{sN}..{eN}] next={nN}"
    bandRanges.Add(kv.Key, sN, eN)

let sortedBands = bandRanges |> Seq.sortBy (fun (_, s, _) -> s) |> Seq.toArray
for i in 0 .. sortedBands.Length - 2 do
    let n1, _, e1 = sortedBands.[i]
    let n2, s2, _ = sortedBands.[i + 1]
    if e1 >= s2 then
        err $"registry/diagnostics.json: bands '{n1}' and '{n2}' overlap"

let activeArr = diagDoc.["active"].AsArray()
let retiredArr = diagDoc.["retired"].AsArray()
let activeCodes = HashSet<string>()
let activeKeys = HashSet<string>()
let retiredCodes = HashSet<string>()
let codeRx = Regex(@"^CLEF\d{4}$")

for node in retiredArr do
    let code = node.["code"].GetValue<string>()
    if not (retiredCodes.Add code) then
        err $"registry/diagnostics.json: duplicate retired code {code}"

let mutable prevActive = ""
for node in activeArr do
    let obj = node.AsObject()
    let code = obj.["code"].GetValue<string>()
    let key = obj.["key"].GetValue<string>()
    let bandName = obj.["band"].GetValue<string>()
    if not (activeCodes.Add code) then
        err $"registry/diagnostics.json: duplicate active code {code}"
    if not (activeKeys.Add key) then
        err $"registry/diagnostics.json: duplicate active key {key}"
    if prevActive <> "" && String.CompareOrdinal(code, prevActive) < 0 then
        err $"registry/diagnostics.json: active diagnostics out of code order ({code} after {prevActive})"
    prevActive <- code
    if retiredCodes.Contains code then
        err $"registry/diagnostics.json: active code {code} is also retired"
    let b = bandsObj.[bandName]
    if isNull b || not (codeRx.IsMatch code) then
        err $"registry/diagnostics.json: active code {code} has invalid format or unknown band '{bandName}'"
    else
        let num = int code.[4..]
        if num < b.["start"].GetValue<int>() || num > b.["end"].GetValue<int>() || num >= b.["next_number"].GetValue<int>() then
            err $"registry/diagnostics.json: {code} is outside allocated band '{bandName}'"
    let sev = if isNull obj.["severity"] then "" else obj.["severity"].GetValue<string>()
    if not (List.contains sev [ "error"; "warning"; "info" ]) then
        err $"registry/diagnostics.json: {code} has invalid severity '{sev}'"
    if isNull obj.["summary"] || String.IsNullOrWhiteSpace(obj.["summary"].GetValue<string>()) then
        err $"registry/diagnostics.json: {code} has empty summary"
    let raised = obj.["raised_by"].AsArray()
    if raised.Count = 0 then
        err $"registry/diagnostics.json: {code} has empty raised_by list"
    for rNode in raised do
        let rid = rNode.GetValue<string>()
        match rulesObj.[rid] with
        | null -> err $"registry/diagnostics.json: {code} references unregistered rule {rid}"
        | rObj ->
            if rObj.["diagnostic"].GetValue<bool>() <> true then
                err $"registry/diagnostics.json: {code} references {rid}, whose diagnostic flag is false in registry/revisions.json"

for node in retiredArr do
    let code = node.["code"].GetValue<string>()
    match node.["superseded_by"] with
    | null -> ()
    | succNode ->
        let succ = succNode.GetValue<string>()
        if not (activeCodes.Contains succ) then
            err $"registry/diagnostics.json: retired code {code} has inactive successor {succ}"

// Verify every CLEF1001..CLEF7999 cited in prose is registered active
for code, f, line in proseClefCodes do
    if not (activeCodes.Contains code) then
        err $"spec/{f}:{line}: diagnostic code {code} is not an active code in registry/diagnostics.json"

// 7. Generated annex byte-for-byte parity
if fileSet.Contains annexDiagFile then
    let expectedA = renderAnnexA diagDoc
    let actualA = rawText.[annexDiagFile].Replace("\r\n", "\n")
    if actualA <> expectedA then
        err $"spec/{annexDiagFile}: out of sync with registry/diagnostics.json; run with --sync-annexes"

if fileSet.Contains annexRevFile then
    let expectedB = renderAnnexB revDoc
    let actualB = rawText.[annexRevFile].Replace("\r\n", "\n")
    if actualB <> expectedB then
        err $"spec/{annexRevFile}: out of sync with registry/revisions.json; run with --sync-annexes"

// 8. Optional compiler pin trace check (--check-trace <repo-dir>)
match argValue "--check-trace" with
| Some traceRoot ->
    let fullRoot = Path.GetFullPath traceRoot
    if not (Directory.Exists fullRoot) then
        err $"--check-trace: directory does not exist: {fullRoot}"
    else
        let rulePinRx = Regex(@"@spec-rule:\s*(.+)$")
        let diagPinRx = Regex(@"@spec-diag:\s*(.+)$")
        let ruleTokRx = Regex(@"(rule\.[A-Za-z0-9_.\-]+)(?:@(\d+))?")
        let diagTokRx = Regex(@"((?:CLEF|CCS)\d{4})(?:@(\d+))?")
        let mutable totalRulePins = 0
        let mutable totalDiagPins = 0
        let stalePins = ResizeArray<string * int * string * int * int>()
        let enumClefFiles dir =
            Directory.EnumerateFiles(dir, "*.clef", SearchOption.AllDirectories)
            |> Seq.filter (fun p ->
                let rel = Path.GetRelativePath(fullRoot, p)
                not (rel.StartsWith "build" || rel.StartsWith ".git" || rel.StartsWith "artifacts" || rel.Contains "/obj/" || rel.Contains "/bin/"))
        for filePath in enumClefFiles fullRoot do
            let rel = Path.GetRelativePath(fullRoot, filePath)
            File.ReadAllLines filePath
            |> Array.iteri (fun i line ->
                let rm = rulePinRx.Match line
                if rm.Success then
                    for m in ruleTokRx.Matches rm.Groups.[1].Value do
                        totalRulePins <- totalRulePins + 1
                        let rid = m.Groups.[1].Value
                        if isNull rulesObj.[rid] then
                            err $"trace {rel}:{i + 1}: unknown rule pin {rid}"
                        elif m.Groups.[2].Success then
                            let pinRev = int m.Groups.[2].Value
                            if pinRev < 1 || pinRev > latestRev then
                                err $"trace {rel}:{i + 1}: rule pin {rid}@{pinRev:D4} exceeds latest revision {latestRev:D4}"
                            elif pinRev < ruleLatestTouch.[rid] then
                                stalePins.Add(rel, i + 1, rid, pinRev, ruleLatestTouch.[rid])
                let dm = diagPinRx.Match line
                if dm.Success then
                    for m in diagTokRx.Matches dm.Groups.[1].Value do
                        totalDiagPins <- totalDiagPins + 1
                        let code = m.Groups.[1].Value
                        if not (activeCodes.Contains code || retiredCodes.Contains code) then
                            err $"trace {rel}:{i + 1}: unknown diagnostic pin {code}"
                        elif m.Groups.[2].Success then
                            let pinRev = int m.Groups.[2].Value
                            if pinRev < 1 || pinRev > latestRev then
                                err $"trace {rel}:{i + 1}: diagnostic pin {code}@{pinRev:D4} exceeds latest revision {latestRev:D4}")
        printfn "trace (%s): %d @spec-rule pins, %d @spec-diag pins, %d stale"
            (Path.GetFileName fullRoot) totalRulePins totalDiagPins stalePins.Count
        if hasFlag "--verbose" || hasFlag "--strict-stale" then
            for rel, ln, rid, pinRev, latestTouch in stalePins do
                let msg = $"stale pin {rel}:{ln}: {rid}@{pinRev:D4} (revised at {latestTouch:D4})"
                if hasFlag "--strict-stale" then err msg else printfn "  %s" msg
| None -> ()

// ---------------------------------------------------------------- summary
printfn "spec: %d chapters, %d active diagnostics, %d retired diagnostics, %d rules, latest rev %04d"
    files.Length activeCodes.Count retiredCodes.Count rulesObj.Count latestRev
if errors.Count > 0 then
    for e in errors |> Seq.truncate 200 do eprintfn "%s" e
    eprintfn "%d problems" errors.Count
    exit 1
printfn "0 problems"
