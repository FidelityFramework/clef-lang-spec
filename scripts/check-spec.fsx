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
let grammarFile = "annex-c-grammar.md"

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

let obsolete = Regex(@"[s]pine", RegexOptions.IgnoreCase)
for path in [ revisionsPath; diagnosticsPath; Path.Combine(__SOURCE_DIRECTORY__, __SOURCE_FILE__)
              Path.Combine(repo, "README.md"); Path.Combine(repo, "CONTRIBUTING.md") ] do
    if File.Exists path && obsolete.IsMatch(File.ReadAllText path) then err $"{path}: obsolete process term"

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
        if not inCode then
            for m in anchorRx.Matches(line) do
                anchors.Add { File = f; Line = i + 1; Id = m.Groups.[1].Value }
                owner <- m.Groups.[1].Value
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

for a in anchors do
    if a.File = "02-normative-references.md" && a.Id.StartsWith "ref." then
        if not (links |> Seq.exists (fun l ->
            l.TargetId = a.Id && l.TargetFile = a.File && (l.Owner.StartsWith "rule." || l.File = grammarFile))) then
            err $"{a.File}:{a.Line}: normative reference {a.Id} has no normative citation"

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

// A note or example can span paragraphs, lists and code fences. The next
// requirement, subdivision or informative label ends the previous item.
let noProvisions = set [ "foreword.md"; "introduction.md"; "01-scope.md"; "02-normative-references.md"; annexRevFile; "bibliography.md" ]
let subdivisionRx = Regex(@"^#+ ([0-9]+(?:\.\d+)*) ")
let paragraphRx = Regex(@"^\*\*\[([\d.]+)/(\d+)\]\*\* ")
let informativeRx = Regex(@"^\s*(?:>\s*)?(?:\*\*)?(NOTE|EXAMPLE)\b(?:\s+(\d+))?")
let provisionRx = Regex(@"\b(shall|must|should|may)\b", RegexOptions.IgnoreCase)
let prose line = Regex.Replace(stripCode line, @"\]\([^)]*\)", "]")
for f in files do
    let mutable inCode = false
    let mutable item = ""
    let mutable subdivision = ""
    let mutable nextParagraph = 1
    let labels = ResizeArray<string * string * int>()
    let finishSubdivision () =
        for label, group in labels |> Seq.groupBy (fun (label, _, _) -> label) do
            let count = Seq.length group
            for j, (_, number, line) in Seq.indexed group do
                let expected = if count = 1 then "" else string (j + 1)
                if number <> expected then err $"{f}:{line}: invalid {label} numbering"
        labels.Clear()
    lines.[f] |> Array.iteri (fun i line ->
        if obsolete.IsMatch line then err $"{f}:{i + 1}: obsolete process term"
        if line.TrimStart().StartsWith("```") then inCode <- not inCode
        elif not inCode then
            let t = prose (anchorRx.Replace(line, ""))
            if noProvisions.Contains f && provisionRx.IsMatch t then
                err $"{f}:{i + 1}: provision outside normative content"
            if Regex.IsMatch(t, @"\bmust\b") then
                err $"{f}:{i + 1}: use shall for requirements instead of must"
            if not (f = annexDiagFile && line.StartsWith "| `") &&
               Regex.IsMatch(anchorRx.Replace(line, ""), @"\bCCS\d{4}\b") then
                err $"{f}:{i + 1}: retired diagnostic code in text"
            if line.StartsWith("#") then
                finishSubdivision ()
                subdivision <- (subdivisionRx.Match line).Groups.[1].Value
                nextParagraph <- 1
                item <- ""
            elif anchorRx.IsMatch line then item <- ""
            let label = informativeRx.Match line
            if label.Success then
                item <- label.Groups.[1].Value
                labels.Add(item, label.Groups.[2].Value, i + 1)
            if item <> "" && provisionRx.IsMatch t then
                err $"{f}:{i + 1}: {item} contains a verbal form of provision"
            if Regex.IsMatch(t, @"\b(SHALL|SHOULD|MUST|MAY)\b") then
                err $"{f}:{i + 1}: verbal form in capitals; write shall, shall not, should, should not, may or can"
            let para = paragraphRx.Match line
            if para.Success then
                if para.Groups.[1].Value <> subdivision || para.Groups.[2].Value <> string nextParagraph then
                    err $"{f}:{i + 1}: expected paragraph [{subdivision}/{nextParagraph}]"
                nextParagraph <- nextParagraph + 1
            if Regex.IsMatch(t, @"\b(?:sets?\s+\d{1,4}|Invariant \d+)\b", RegexOptions.IgnoreCase) then
                err $"{f}:{i + 1}: change-set citation in the text; cite the clause instead")
    finishSubdivision ()
    if inCode then err $"{f}: unclosed code fence"

let ruleAnchors = anchors |> Seq.filter (fun a -> a.Id.StartsWith "rule.") |> List.ofSeq
let termAnchors = anchors |> Seq.filter (fun a -> a.Id.StartsWith "term.") |> List.ofSeq

for a in ruleAnchors do
    let text = paragraphAfter a
    if not (paragraphRx.IsMatch text) then err $"{a.File}:{a.Line}: missing paragraph number for {a.Id}"
    let p = prose text
    if not (Regex.IsMatch(p, @"\b(shall|should|may)\b")) then
        err $"{a.File}:{a.Line}: requirement {a.Id} has no verbal form (shall, should or may)"

for a in termAnchors do
    if a.File <> termsFile then err $"{a.File}:{a.Line}: term {a.Id} is defined outside Clause 3"
    else
        // The first paragraph is the numbered term heading.
        let ls = lines.[a.File]
        let heading = paragraphAfter a
        let p = prose (paragraphAfter { a with Line = a.Line + 1 })
        if not (Regex.IsMatch(heading, @"^## 3\.\d+ \S")) || a.Line >= ls.Length then
            err $"{a.File}:{a.Line}: invalid term heading for {a.Id}"
        if p = "" || p.StartsWith("#") || p.EndsWith(".") || Regex.IsMatch(p, @"^(?:[Aa]n?|[Tt]he) ") then
            err $"{a.File}:{a.Line}: invalid definition form for {a.Id}"
        if provisionRx.IsMatch p then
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
    let mutable owner = ""
    let mutable cur = ""
    for line in lines.[f] do
        let t = line.Trim()
        if not inEbnf && t.StartsWith("<a id=") then owner <- (anchorRx.Match t).Groups.[1].Value
        if t.StartsWith("```") then
            inEbnf <- (not inEbnf) && t = "```ebnf"
            cur <- ""
        elif inEbnf then
            let m = Regex.Match(line, @"^\s*([a-z][a-z0-9\-]*)\s*:=(.*)$")
            if m.Success then
                cur <- m.Groups.[1].Value
                if f <> grammarFile || owner <> "gram." + cur then
                    err $"{f}: production {cur} is not under its own anchor in Annex C"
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
let unique (label: string) values =
    for value, count in values |> Seq.countBy id do
        if count > 1 then err $"duplicate {label} {value}"
unique "active code" (active |> Seq.map fst)
unique "diagnostic key" (active |> Seq.map snd)
unique "retired code" (diagDoc.["retired"].AsArray() |> Seq.map (fun n -> n.["code"].GetValue<string>()))
for n in diagDoc.["active"].AsArray() do
    let code = n.["code"].GetValue<string>()
    let band = diagDoc.["bands"].[n.["band"].GetValue<string>()]
    if retired.Contains code then err $"active code {code} is retired"
    if isNull band || not (Regex.IsMatch(code, @"^CLEF\d{4}$")) ||
       int code.[4..] < band.["start"].GetValue<int>() ||
       int code.[4..] > band.["end"].GetValue<int>() ||
       int code.[4..] >= band.["next_number"].GetValue<int>() then
        err $"diagnostic {code} is outside its allocated band"

let retirementRx = Regex(@"^\| `([^`]+)` \| `(diag\.[^`]+)` \| (.+) \|$")
let tombstones = annexLines |> Array.filter retirementRx.IsMatch
let expectedRetirements =
    diagDoc.["retired"].AsArray() |> Seq.map (fun n ->
        let code, key = n.["code"].GetValue<string>(), n.["key"].GetValue<string>()
        let target =
            match n.["superseded_by"] with
            | null -> "—"
            | node ->
                let successor = node.GetValue<string>()
                if not (activeCodes.Contains successor) then err $"inactive successor {successor} for {code}"
                $"[`{successor}`](#{successor})"
        $"| `{code}` | `{key}` | {target} |") |> Set.ofSeq
if tombstones.Length <> expectedRetirements.Count || Set.ofArray tombstones <> expectedRetirements then
    err $"{annexDiagFile}: retired codes or successors disagree with registry/diagnostics.json"
let annexPairs =
    annexLines |> Array.choose (fun l ->
        let m = Regex.Match(l, "^<a id=\"(CLEF\\d{4})\"></a><a id=\"(diag\\.[^\"]+)\"></a>$")
        if m.Success then Some (m.Groups.[1].Value, m.Groups.[2].Value) else None) |> Set.ofArray
let diagnosticOrder =
    anchors |> Seq.filter (fun a -> a.File = annexDiagFile && activeCodes.Contains a.Id)
            |> Seq.map (fun a -> a.Id) |> Seq.toList
if diagnosticOrder <> List.sort diagnosticOrder then err $"{annexDiagFile}: diagnostics out of code order"
let registryPairs = Set.ofList active
for code, key in Set.difference registryPairs annexPairs do err $"{annexDiagFile}: active diagnostic {code} ({key}) is missing"
for code, key in Set.difference annexPairs registryPairs do err $"{annexDiagFile}: diagnostic {code} ({key}) is not active in registry/diagnostics.json"
for a in anchors do
    if retired.Contains a.Id && not (activeCodes.Contains a.Id) then err $"{a.File}:{a.Line}: retired code {a.Id} used as an anchor"

let revDoc = JsonNode.Parse(File.ReadAllText revisionsPath).AsObject()
let rulesNode = revDoc.["rules"].AsObject()
let textRules = ruleAnchors |> List.map (fun a -> a.Id, (a, paragraphAfter a)) |> Map.ofList
let bindsInput party = party = "program" || party = "project" || party = "platform-description"

// Clause 4 classifies violations. A diagnostic reported during normal
// implementation activity need not be a violation of the implementation rule.
let ruleLink (a: Anchor, p: string) =
    let number = paragraphRx.Match p
    $"[{number.Groups.[1].Value}/{number.Groups.[2].Value}]({a.File}#{a.Id})"
let severityLink level = $"[{level}](03-terms-and-definitions.md#term.severity.{level})"
let compareSeverity code level id =
    match Map.tryFind id textRules, rulesNode.[id] with
    | Some (a, p), node when not (isNull node) && bindsInput (node.["party"].GetValue<string>()) ->
        let verb = Regex.Match(prose p, @"\b(shall|should)\b").Value
        let governing =
            match verb with
            | "shall" -> Some ("error", "rule.severity.requirement-is-error")
            | "should" -> Some ("warning", "rule.severity.recommendation-is-warning")
            | _ -> None
        match governing with
        | Some (required, rule) when required <> level ->
            printfn "Severity conflict for %s: catalogue %s, %s specifies %s for %s" code level rule required id
            match Map.tryFind rule textRules with
            | Some citation -> Some $"Severity under {ruleLink citation} for {ruleLink (a, p)} — {severityLink required}."
            | None -> err $"missing severity rule {rule}"; None
        | _ -> None
    | _ -> None

let diagRefRx = Regex(@"Diagnostic: \[`(CLEF\d{4})`\]\(annex-a-diagnostics\.md#(CLEF\d{4})\)")
let raisedBy = ResizeArray<string * string>()
let citedBy = ResizeArray<string * string>()
for a in ruleAnchors do
    let p = paragraphAfter a
    if p.Contains "Diagnostic:" && not (diagRefRx.IsMatch p) then
        err $"{a.File}:{a.Line}: malformed diagnostic reference for {a.Id}"
    let citations = Regex.Matches(p, @"\(annex-a-diagnostics\.md#(CLEF\d{4})\)")
    for m in citations do
        if not (p.Contains ("Diagnostic: [`" + m.Groups.[1].Value + "`]")) then
            citedBy.Add(m.Groups.[1].Value, a.Id)
    for m in diagRefRx.Matches p do
        raisedBy.Add(m.Groups.[1].Value, a.Id)
        if m.Groups.[1].Value <> m.Groups.[2].Value then
            err $"{a.File}:{a.Line}: diagnostic label and target disagree for {a.Id}"
        if not (activeCodes.Contains m.Groups.[1].Value) then err $"{a.File}:{a.Line}: {a.Id} names {m.Groups.[1].Value}, which is not an active code"
for node in diagDoc.["active"].AsArray() do
    let code = node.["code"].GetValue<string>()
    let expected = node.["raised_by"].AsArray() |> Seq.map (fun r -> r.GetValue<string>()) |> Set.ofSeq
    let actual = raisedBy |> Seq.choose (fun (c, k) -> if c = code then Some k else None) |> Set.ofSeq
    if expected <> actual then err $"{code}: raising requirements disagree with registry/diagnostics.json"
    match anchors |> Seq.tryFind (fun a -> a.File = annexDiagFile && a.Id = code) with
    | None -> ()
    | Some a ->
        if not (Regex.IsMatch(paragraphAfter a, $@"^### A\.\d+\.\d+ {code}\b")) then
            err $"{annexDiagFile}:{a.Line}: wrong heading for {code}"
        if not (isNull node.["summary"]) && paragraphAfter { a with Line = a.Line + 1 } <> node.["summary"].GetValue<string>() then
            err $"{annexDiagFile}:{a.Line}: wrong description for {code}"
        let severity = node.["severity"]
        let level = if isNull severity then "" else severity.GetValue<string>()
        let differing = actual |> Seq.choose (compareSeverity code level) |> Seq.toList
        let label = if differing.IsEmpty then "Severity" else "Catalogue severity"
        if not (List.contains level [ "error"; "warning"; "info" ]) ||
           paragraphAfter { a with Line = a.Line + 3 } <> $"{label} — {severityLink level}." then
            err $"{annexDiagFile}:{a.Line}: wrong severity for {code}"
        // Preserve both source positions and reject an omitted or stale comparison.
        let comparisons =
            annexLines |> Seq.skip a.Line |> Seq.takeWhile (fun l -> not (l.StartsWith("<a ") || l.StartsWith("## ")))
                       |> Seq.filter (fun l -> l.StartsWith "Severity under ") |> Seq.toList
        if List.sort comparisons <> List.sort differing then
            err $"{annexDiagFile}:{a.Line}: Clause 4 severity comparison disagrees for {code}"
        let key = node.["key"].GetValue<string>()
        let references (prefix: string) =
            links |> Seq.filter (fun l -> l.File = annexDiagFile && l.Owner = key && l.TargetId.StartsWith "rule."
                                          && not (annexLines.[l.Line - 1].StartsWith "Severity under ")
                                          && annexLines.[l.Line - 1].StartsWith(prefix))
                  |> Seq.map (fun l -> l.TargetId) |> Set.ofSeq
        let citations = citedBy |> Seq.choose (fun (c, k) -> if c = code then Some k else None) |> Set.ofSeq
        if references "Required by:" <> expected then err $"{annexDiagFile}:{a.Line}: wrong requirement links for {code}"
        if references "Cited in " <> citations || references "" <> Set.union expected citations then
            err $"{annexDiagFile}:{a.Line}: wrong citation links for {code}"

// ---------------------------------------------------------------- rules and revisions
let history = lines.[annexRevFile] |> Array.filter (fun l -> Regex.IsMatch(l, @"^\| \d+ \|"))
let revisions =
    revDoc.["revisions"].AsArray() |> Seq.map (fun row ->
        let number = row.["number"].GetValue<int>()
        let date = row.["date"].GetValue<string>()
        let subject = row.["subject"].GetValue<string>().Replace("|", @"\|")
        $"| {number:D4} | {date} | {subject} |") |> Array.ofSeq
if history <> revisions then err $"{annexRevFile}: revision history disagrees with registry/revisions.json"
let hashOf (text: string) =
    let norm = Regex.Replace(text, @"\s+", " ").Trim()
    Convert.ToHexString(SHA256.HashData(utf8.GetBytes norm)).Substring(0, 16).ToLowerInvariant()

let registered = rulesNode |> Seq.map (fun kv -> kv.Key) |> Set.ofSeq
let present = textRules |> Map.keys |> Set.ofSeq

let revise = argValue "--revise"
for KeyValue(id, (a, p)) in textRules do
    match rulesNode.[id] with
    | null -> ()
    | node ->
        if revise.IsNone && (isNull node.["diagnostic"] || node.["diagnostic"].GetValue<bool>() <> diagRefRx.IsMatch p) then
            err $"{a.File}:{a.Line}: diagnostic flag disagrees with the assignment for {id}"
        let party = node.["party"].GetValue<string>()
        if bindsInput party
           && Regex.IsMatch(prose p, @"\b(shall|should)\b")
           && not (p.Contains "Diagnostic: [" || p.Contains "No diagnostic is required") then
            err $"{a.File}:{a.Line}: requirement {id} on a {party} names no diagnostic and gives no reason for having none"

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
| None when Array.contains "--record-hashes" argv && errors.Count = 0 &&
            changed.IsEmpty && added.IsEmpty && removed.IsEmpty ->
    // Fills in the hash of rules that have none yet, without opening a revision.
    // Used once, when a rule's text is first stored, and refused for any rule whose text changed.
    for id in unhashed do rulesNode.[id].["hash"] <- JsonValue.Create(hashOf (snd textRules.[id]))
    writeJson revisionsPath revDoc
    printfn "%d first hashes recorded" unhashed.Length
| Some subject when errors.Count = 0 ->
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
    for id in Set.intersect registered present do
        rulesNode.[id].["diagnostic"] <- JsonValue.Create(diagRefRx.IsMatch(snd textRules.[id]))
    for id in added do
        let p = snd textRules.[id]
        let party = if p.Contains "#term.party.program" || p.StartsWith "A program" || Regex.IsMatch(p, @"^\*\*\[[^\]]+\]\*\* A program") then "program" else "implementation"
        rulesNode.[id] <- JsonObject(dict [
            "added", JsonValue.Create(number) :> JsonNode
            "party", JsonValue.Create(party)
            "diagnostic", JsonValue.Create(diagRefRx.IsMatch p)
            "impacts", JsonArray()
            "hash", JsonValue.Create(hashOf p) ])
    for id in removed do rulesNode.Remove(id) |> ignore
    writeJson revisionsPath revDoc
    let annexPath = Path.Combine(specDir, annexRevFile)
    let escaped = subject.Replace("|", @"\|")
    let row = $"| {number:D4} | {date} | {escaped} |"
    File.WriteAllText(annexPath, File.ReadAllText(annexPath).TrimEnd() + "\n" + row + "\n", utf8)
    printfn "revision %04d recorded: %d changed, %d added, %d removed, %d first hashes" number changed.Length added.Count removed.Count unhashed.Length
| Some _ -> err "cannot record a revision while the document contains errors"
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
