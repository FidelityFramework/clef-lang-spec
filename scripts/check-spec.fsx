// Checks the specification text in spec/ against itself and against registry/.
//
//   dotnet fsi --nologo --exec scripts/check-spec.fsx
//   dotnet fsi --nologo --exec scripts/check-spec.fsx -- --revise "<subject>"
//   dotnet fsi --nologo --exec scripts/check-spec.fsx -- --record-hashes
//   dotnet fsi --nologo --exec scripts/check-spec.fsx -- --new-diagnostic <band> <diag.key>
//
// --revise records a new numbered revision: it updates the stored text hash of every rule
// whose paragraph changed, adds new rules, drops deleted ones, and appends a row to Annex B.
// --new-diagnostic assigns the next free code in a band and records it in registry/diagnostics.json.

open System
open System.Collections.Generic
open System.IO
open System.Security.Cryptography
open System.Text
open System.Text.Json
open System.Text.Json.Nodes
open System.Text.RegularExpressions

let repo = Path.GetFullPath(Path.Combine(__SOURCE_DIRECTORY__, ".."))
let specDir = Path.Combine(repo, "spec")
let revisionsPath = Path.Combine(repo, "registry", "revisions.json")
let diagnosticsPath = Path.Combine(repo, "registry", "diagnostics.json")
let annexDiagFile = "annex-a-diagnostics.md"
let annexRevFile = "annex-b-revision-history.md"
let termsFile = "03-terms-and-definitions.md"

let argv = fsi.CommandLineArgs |> Array.skip 1 |> Array.filter (fun a -> a <> "--")
let argValue (name: string) =
    match Array.tryFindIndex ((=) name) argv with
    | Some i when i + 1 < argv.Length -> Some argv.[i + 1]
    | _ -> None

let utf8 = UTF8Encoding(false)
let errors = ResizeArray<string>()
let err (s: string) = errors.Add s

// ---------------------------------------------------------------- read the text
type Anchor = { File: string; Line: int; Id: string }
type Link = { File: string; Line: int; Owner: string; TargetFile: string; TargetId: string }

let files =
    Directory.GetFiles(specDir, "*.md") |> Array.map Path.GetFileName |> Array.sort
let lines = files |> Array.map (fun f -> f, File.ReadAllLines(Path.Combine(specDir, f))) |> Map.ofArray

let anchorRx = Regex("<a id=\"([^\"]+)\"></a>")
let linkRx = Regex(@"\]\(([A-Za-z0-9_.\-]+\.md)?#([^)\s]+)\)")
let fileLinkRx = Regex(@"\]\(([A-Za-z0-9_.\-]+\.md)\)")

let anchors = ResizeArray<Anchor>()
let links = ResizeArray<Link>()
for f in files do
    let mutable owner = ""
    let mutable inCode = false
    lines.[f] |> Array.iteri (fun i line ->
        if line.TrimStart().StartsWith("```") then inCode <- not inCode
        for m in anchorRx.Matches(line) do
            anchors.Add { File = f; Line = i + 1; Id = m.Groups.[1].Value }
            owner <- m.Groups.[1].Value
        if not inCode then
            for m in linkRx.Matches(line) do
                let tf = if m.Groups.[1].Success && m.Groups.[1].Value <> "" then m.Groups.[1].Value else f
                links.Add { File = f; Line = i + 1; Owner = owner; TargetFile = tf; TargetId = m.Groups.[2].Value }
            for m in fileLinkRx.Matches(line) do
                if not (File.Exists(Path.Combine(specDir, m.Groups.[1].Value))) then
                    err $"{f}:{i + 1}: link to missing file {m.Groups.[1].Value}")

// ---------------------------------------------------------------- anchors and links
let anchorSet = HashSet<string>(anchors |> Seq.map (fun a -> $"{a.File}#{a.Id}"))
for KeyValue(id, occ) in anchors |> Seq.groupBy (fun a -> a.Id) |> Seq.map (fun (k, v) -> KeyValuePair(k, List.ofSeq v)) do
    if occ.Length > 1 then
        let where = occ |> List.map (fun a -> $"{a.File}:{a.Line}") |> String.concat ", "
        err $"duplicate anchor {id}: {where}"
for l in links do
    if not (anchorSet.Contains $"{l.TargetFile}#{l.TargetId}") then
        err $"{l.File}:{l.Line}: link to {l.TargetFile}#{l.TargetId} does not resolve"

// ---------------------------------------------------------------- paragraphs
/// The paragraph that follows an anchor line: the next non-empty lines up to a blank line.
let paragraphAfter (a: Anchor) =
    let ls = lines.[a.File]
    let mutable i = a.Line // 0-based index of the line after the anchor
    while i < ls.Length && (ls.[i].Trim() = "" || anchorRx.IsMatch(ls.[i]) && ls.[i].Trim().StartsWith("<a ")) do
        i <- i + 1
    let sb = StringBuilder()
    while i < ls.Length && ls.[i].Trim() <> "" do
        sb.Append(ls.[i].Trim()).Append(' ') |> ignore
        i <- i + 1
    sb.ToString().Trim()

let stripCode (s: string) = Regex.Replace(s, "`[^`]*`", "``")

// Text checks over every line outside fenced code.
for f in files do
    let mutable inCode = false
    lines.[f] |> Array.iteri (fun i line ->
        if line.TrimStart().StartsWith("```") then inCode <- not inCode
        elif not inCode then
            let t = stripCode line
            if Regex.IsMatch(t, @"\b(SHALL|SHOULD|MUST|MAY)\b") then
                err $"{f}:{i + 1}: verbal form in capitals; write shall, shall not, should, should not, may or can"
            if Regex.IsMatch(t, @"\bspine\b", RegexOptions.IgnoreCase) then
                err $"{f}:{i + 1}: 'spine' is not a term of this document"
            if Regex.IsMatch(t, @"\((?:[Ss]ets?|Set) \d{1,4}\b") || Regex.IsMatch(t, @"\bSet \d{4}\b") then
                err $"{f}:{i + 1}: change-set citation in the text; cite the clause instead")

let ruleAnchors = anchors |> Seq.filter (fun a -> a.Id.StartsWith "rule.") |> List.ofSeq
let termAnchors = anchors |> Seq.filter (fun a -> a.Id.StartsWith "term.") |> List.ofSeq

for a in ruleAnchors do
    let p = stripCode (paragraphAfter a)
    if not (Regex.IsMatch(p, @"\b(shall|should|may)\b")) then
        err $"{a.File}:{a.Line}: requirement {a.Id} has no verbal form (shall, should or may)"

for a in termAnchors do
    if a.File <> termsFile then err $"{a.File}:{a.Line}: term {a.Id} is defined outside Clause 3"
    else
        let p = stripCode (paragraphAfter a)
        if Regex.IsMatch(p, @"\b(shall|should)\b") then
            err $"{a.File}:{a.Line}: definition of {a.Id} states a requirement; move it to the clause that specifies the term"

// A term, or a tree of terms, that nothing outside it refers to.
let termIds = termAnchors |> List.map (fun a -> a.Id) |> HashSet
let isRootTerm (t: string) =
    let parts = t.Split('.')
    not ([ 2 .. parts.Length - 1 ] |> List.exists (fun n -> termIds.Contains(String.Join(".", parts.[0 .. n - 1]))))
let within (root: string) (k: string) = k = root || k.StartsWith(root + ".")
for t in termIds |> Seq.filter isRootTerm |> Seq.sort do
    let used = links |> Seq.exists (fun l -> within t l.TargetId && not (within t l.Owner))
    if not used then err $"{termsFile}: term {t} (with the terms under it) is not referred to anywhere"

// ---------------------------------------------------------------- grammar
let gramAnchors = anchors |> Seq.filter (fun a -> a.Id.StartsWith "gram.") |> Seq.map (fun a -> a.Id.Substring 5) |> HashSet
let productions = Dictionary<string, string>()
for f in files do
    let mutable inEbnf = false
    let mutable cur = ""
    for line in lines.[f] do
        let t = line.Trim()
        if t.StartsWith("```") then
            inEbnf <- (not inEbnf) && t = "```ebnf"
            cur <- ""
        elif inEbnf then
            let m = Regex.Match(line, @"^\s*([a-z][a-z0-9\-]*)\s*:=(.*)$")
            if m.Success then
                cur <- m.Groups.[1].Value
                if productions.ContainsKey cur then err $"{f}: production {cur} is defined twice"
                productions.[cur] <- m.Groups.[2].Value
            elif cur <> "" then productions.[cur] <- productions.[cur] + " " + line
for lhs in productions.Keys do
    if not (gramAnchors.Contains lhs) then err $"production {lhs} has no anchor gram.{lhs}"
for g in gramAnchors do
    if not (productions.ContainsKey g) then err $"anchor gram.{g} has no production"
for KeyValue(lhs, rhs) in productions do
    let bare = Regex.Replace(rhs, @"'[^']*'|""[^""]*""|\[[^\]]*\]|\\p\{\w+\}", " ")
    for m in Regex.Matches(bare, @"[a-z][a-z0-9\-]*") do
        if not (productions.ContainsKey m.Value) then err $"production {lhs} uses {m.Value}, which has no production"

// ---------------------------------------------------------------- diagnostics
let diagDoc = JsonNode.Parse(File.ReadAllText diagnosticsPath).AsObject()
let active = diagDoc.["active"].AsArray() |> Seq.map (fun n -> n.["code"].GetValue<string>(), n.["key"].GetValue<string>()) |> List.ofSeq
let retired = diagDoc.["retired"].AsArray() |> Seq.map (fun n -> n.["code"].GetValue<string>()) |> HashSet
let activeCodes = active |> List.map fst |> HashSet
let annexLines = lines.[annexDiagFile]
let annexPairs =
    annexLines |> Array.choose (fun l ->
        let m = Regex.Match(l, "^<a id=\"(CLEF\\d{4})\"></a><a id=\"(diag\\.[^\"]+)\"></a>$")
        if m.Success then Some (m.Groups.[1].Value, m.Groups.[2].Value) else None) |> Set.ofArray
let registryPairs = Set.ofList active
for code, key in Set.difference registryPairs annexPairs do err $"{annexDiagFile}: active diagnostic {code} ({key}) is missing"
for code, key in Set.difference annexPairs registryPairs do err $"{annexDiagFile}: diagnostic {code} ({key}) is not active in registry/diagnostics.json"
for a in anchors do
    if retired.Contains a.Id && not (activeCodes.Contains a.Id) then err $"{a.File}:{a.Line}: retired code {a.Id} used as an anchor"

let diagRefRx = Regex(@"Diagnostic: \[`(CLEF\d{4})`\]")
for a in ruleAnchors do
    for m in diagRefRx.Matches(paragraphAfter a) do
        if not (activeCodes.Contains m.Groups.[1].Value) then err $"{a.File}:{a.Line}: {a.Id} names {m.Groups.[1].Value}, which is not an active code"

// ---------------------------------------------------------------- rules and revisions
let revDoc = JsonNode.Parse(File.ReadAllText revisionsPath).AsObject()
let rulesNode = revDoc.["rules"].AsObject()
let hashOf (text: string) =
    let norm = Regex.Replace(text, @"\s+", " ").Trim()
    Convert.ToHexString(SHA256.HashData(utf8.GetBytes norm)).Substring(0, 16).ToLowerInvariant()

let textRules = ruleAnchors |> List.map (fun a -> a.Id, (a, paragraphAfter a)) |> Map.ofList
let registered = rulesNode |> Seq.map (fun kv -> kv.Key) |> Set.ofSeq
let present = textRules |> Map.keys |> Set.ofSeq

for KeyValue(id, (a, p)) in textRules do
    match rulesNode.[id] with
    | null -> ()
    | node ->
        let party = node.["party"].GetValue<string>()
        if (party = "program" || party = "project" || party = "platform-description")
           && Regex.IsMatch(stripCode p, @"\bshall\b")
           && not (p.Contains "Diagnostic: [" || p.Contains "No diagnostic is required") then
            err $"{a.File}:{a.Line}: requirement {id} on a {party} names no diagnostic and gives no reason for having none"

let revise = argValue "--revise"
let added = Set.difference present registered
let removed = Set.difference registered present
let changed =
    textRules |> Map.toList |> List.choose (fun (id, (_, p)) ->
        match rulesNode.[id] with
        | null -> None
        | node ->
            let stored = node.["hash"].GetValue<string>()
            if stored = "" || stored = hashOf p then None else Some id)
let unhashed =
    textRules |> Map.toList |> List.filter (fun (id, _) -> match rulesNode.[id] with null -> false | n -> n.["hash"].GetValue<string>() = "") |> List.map fst

let writeJson (path: string) (node: JsonNode) =
    File.WriteAllText(path, node.ToJsonString(JsonSerializerOptions(WriteIndented = true, Encoder = System.Text.Encodings.Web.JavaScriptEncoder.UnsafeRelaxedJsonEscaping)) + "\n", utf8)

match revise with
| None when Array.contains "--record-hashes" argv ->
    // Fills in the hash of rules that have none yet, without opening a revision.
    // Used once, when a rule's text is first stored, and refused for any rule whose text changed.
    for id in unhashed do rulesNode.[id].["hash"] <- JsonValue.Create(hashOf (snd textRules.[id]))
    writeJson revisionsPath revDoc
    printfn "%d first hashes recorded" unhashed.Length
| Some subject ->
    let number = revDoc.["latest"].GetValue<int>() + 1
    let date = DateTime.Now.ToString("yyyy-MM-dd")
    let revisions = revDoc.["revisions"].AsArray()
    revisions.Add(JsonObject(dict [ "number", JsonValue.Create(number) :> JsonNode; "date", JsonValue.Create(date); "subject", JsonValue.Create(subject) ]))
    revDoc.["latest"] <- JsonValue.Create(number)
    for id in unhashed do rulesNode.[id].["hash"] <- JsonValue.Create(hashOf (snd textRules.[id]))
    for id in changed do
        let node = rulesNode.[id]
        node.["impacts"].AsArray().Add(JsonObject(dict [ "revision", JsonValue.Create(number) :> JsonNode; "reason", JsonValue.Create("text revised") ]))
        node.["hash"] <- JsonValue.Create(hashOf (snd textRules.[id]))
    for id in added do
        let p = snd textRules.[id]
        let party = if p.Contains "#term.party.program" || p.StartsWith "A program" || Regex.IsMatch(p, @"^\*\*\[[^\]]+\]\*\* A program") then "program" else "implementation"
        rulesNode.[id] <- JsonObject(dict [
            "added", JsonValue.Create(number) :> JsonNode
            "party", JsonValue.Create(party)
            "diagnostic", JsonValue.Create(p.Contains "Diagnostic: [")
            "impacts", JsonArray()
            "hash", JsonValue.Create(hashOf p) ])
    for id in removed do rulesNode.Remove(id) |> ignore
    writeJson revisionsPath revDoc
    let annexPath = Path.Combine(specDir, annexRevFile)
    let escaped = subject.Replace("|", @"\|")
    let row = $"| {number:D4} | {date} | {escaped} |"
    File.WriteAllText(annexPath, File.ReadAllText(annexPath).TrimEnd() + "\n" + row + "\n", utf8)
    printfn "revision %04d recorded: %d changed, %d added, %d removed, %d first hashes" number changed.Length added.Count removed.Count unhashed.Length
| None ->
    if not unhashed.IsEmpty then err $"{unhashed.Length} rules have no recorded text hash; run with --revise to record them"
    for id in changed do
        let a, _ = textRules.[id]
        err $"{a.File}:{a.Line}: text of {id} changed since its last revision; run with --revise \"<subject>\""
    for id in added do
        let a, _ = textRules.[id]
        err $"{a.File}:{a.Line}: {id} is not in registry/revisions.json; run with --revise \"<subject>\""
    for id in removed do err $"{id} is recorded in registry/revisions.json but no longer in the text; run with --revise \"<subject>\""

// ---------------------------------------------------------------- diagnostic code allocation
match argValue "--new-diagnostic" with
| Some band ->
    let key =
        match Array.tryFindIndex ((=) "--new-diagnostic") argv with
        | Some i when i + 2 < argv.Length -> argv.[i + 2]
        | _ -> failwith "--new-diagnostic <band> <diag.key>"
    if not (key.StartsWith "diag.") then failwith "the key must start with diag."
    if active |> List.exists (fun (_, k) -> k = key) then failwithf "%s already has a code" key
    let b = diagDoc.["bands"].[band]
    if isNull b then failwithf "unknown band %s" band
    let next = b.["next_number"].GetValue<int>()
    if next > b.["end"].GetValue<int>() then failwithf "band %s is full" band
    let code = sprintf "CLEF%04d" next
    if retired.Contains code || activeCodes.Contains code then failwithf "%s is already assigned or retired" code
    b.["next_number"] <- JsonValue.Create(next + 1)
    let date = DateTime.Now.ToString("yyyy-MM-dd")
    diagDoc.["active"].AsArray().Add(JsonObject(dict [
        "code", JsonValue.Create(code) :> JsonNode; "key", JsonValue.Create(key); "band", JsonValue.Create(band)
        "status", JsonValue.Create("active"); "assigned_at", JsonValue.Create(date); "raised_by", JsonArray() ]))
    diagDoc.["events"].AsArray().Add(JsonObject(dict [
        "timestamp", JsonValue.Create(DateTime.Now.ToString("o")) :> JsonNode; "action", JsonValue.Create("assigned")
        "code", JsonValue.Create(code); "key", JsonValue.Create(key); "band", JsonValue.Create(band); "details", JsonValue.Create("") ]))
    writeJson diagnosticsPath diagDoc
    printfn "%s assigned to %s; add its entry to Annex A" code key
| None -> ()

// ---------------------------------------------------------------- summary
printfn "spec: %d files, %d anchors, %d links, %d terms, %d requirements, %d productions, %d active diagnostics"
    files.Length anchors.Count links.Count termAnchors.Length ruleAnchors.Length productions.Count active.Length
if errors.Count > 0 then
    for e in errors |> Seq.truncate 200 do eprintfn "%s" e
    eprintfn "%d problems" errors.Count
    exit 1
printfn "0 problems"
