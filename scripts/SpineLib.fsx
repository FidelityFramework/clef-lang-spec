module SpineLib

open System
open System.Collections.Generic
open System.Diagnostics
open System.IO
open System.Text
open System.Text.Json
open System.Text.RegularExpressions

let utf8NoBom = UTF8Encoding(false)

let readUtf8 (path: string) : string =
    File.ReadAllText(path, utf8NoBom)

let writeUtf8 (path: string) (content: string) : unit =
    let dir = Path.GetDirectoryName(path)
    if not (String.IsNullOrEmpty dir) then
        Directory.CreateDirectory(dir) |> ignore
    File.WriteAllText(path, content, utf8NoBom)

let toUnixPath (path: string) : string =
    path.Replace('\\', '/').TrimEnd('/')

let repoRootFromScript (scriptDir: string) : string =
    Directory.GetParent(scriptDir).FullName

let resolveDuckDb (explicitPath: string option) : string =
    let envPath = Environment.GetEnvironmentVariable("DUCKDB_EXE")
    let pathCandidates =
        let pathEnv = Environment.GetEnvironmentVariable("PATH")
        if String.IsNullOrWhiteSpace pathEnv then []
        else
            pathEnv.Split(Path.PathSeparator, StringSplitOptions.RemoveEmptyEntries)
            |> Array.toList
            |> List.collect (fun d -> [ Path.Combine(d, "duckdb.exe"); Path.Combine(d, "duckdb") ])

    let fallback = @"C:\Users\shaya\AppData\Local\Temp\claude\s\994885508832\scratchpad\duckdb-dl\duckdb.exe"

    [
        yield! Option.toList explicitPath
        if not (String.IsNullOrWhiteSpace envPath) then yield envPath
        yield! pathCandidates
        yield fallback
    ]
    |> List.tryFind (fun p -> not (String.IsNullOrWhiteSpace p) && File.Exists p)
    |> Option.defaultWith (fun () ->
        failwith "duckdb executable not found. Pass --duckdb <path>, set DUCKDB_EXE, or put duckdb on PATH.")

let runProcess (exe: string) (args: string list) : int * string * string =
    let psi = ProcessStartInfo(exe)
    psi.UseShellExecute <- false
    psi.RedirectStandardOutput <- true
    psi.RedirectStandardError <- true
    psi.StandardOutputEncoding <- utf8NoBom
    psi.StandardErrorEncoding <- utf8NoBom
    for a in args do
        psi.ArgumentList.Add(a)
    use proc = Process.Start(psi)
    let stdoutTask = proc.StandardOutput.ReadToEndAsync()
    let stderrTask = proc.StandardError.ReadToEndAsync()
    proc.WaitForExit()
    proc.ExitCode, stdoutTask.Result, stderrTask.Result

let runDuckDbWithFile (duckDb: string) (modeFlag: string) (sql: string) : int * string * string =
    let tmp = Path.Combine(Path.GetTempPath(), $"clef-spine-{Guid.NewGuid():N}.sql")
    try
        writeUtf8 tmp sql
        let unixTmp = toUnixPath tmp
        runProcess duckDb [ modeFlag; "-c"; $".read {unixTmp}" ]
    finally
        if File.Exists tmp then File.Delete tmp

let parseCliArgs (rawArgs: string[]) : Map<string, string option> =
    let rec loop idx (acc: Map<string, string option>) =
        if idx >= rawArgs.Length then acc
        else
            let tok = rawArgs.[idx]
            if tok = "--" then
                loop (idx + 1) acc
            elif tok.StartsWith("--") then
                let eqIdx = tok.IndexOf('=')
                if eqIdx > 2 then
                    let name = tok.Substring(2, eqIdx - 2).ToLowerInvariant()
                    let value = tok.Substring(eqIdx + 1)
                    loop (idx + 1) (acc.Add(name, Some value))
                else
                    let name = tok.Substring(2).ToLowerInvariant()
                    if idx + 1 < rawArgs.Length && not (rawArgs.[idx + 1].StartsWith("--")) then
                        loop (idx + 2) (acc.Add(name, Some rawArgs.[idx + 1]))
                    else
                        loop (idx + 1) (acc.Add(name, None))
            else
                loop (idx + 1) acc
    loop 0 Map.empty

let tryGetArg (name: string) (args: Map<string, string option>) : string option =
    args |> Map.tryFind name |> Option.flatten

let hasFlag (name: string) (args: Map<string, string option>) : bool =
    args.ContainsKey name

let getJsonString (el: JsonElement) (prop: string) : string =
    match el.TryGetProperty(prop) with
    | true, v when v.ValueKind = JsonValueKind.String ->
        match v.GetString() with null -> "" | s -> s
    | _ -> ""

let getJsonInt (el: JsonElement) (prop: string) : int =
    match el.TryGetProperty(prop) with
    | true, v when v.ValueKind = JsonValueKind.Number -> v.GetInt32()
    | _ -> 0

let getJsonStringList (el: JsonElement) (prop: string) : string list =
    match el.TryGetProperty(prop) with
    | true, v when v.ValueKind = JsonValueKind.Array ->
        [ for item in v.EnumerateArray() do
            if item.ValueKind = JsonValueKind.String then
                let s = item.GetString()
                if not (String.IsNullOrWhiteSpace s) then yield s ]
    | true, v when v.ValueKind = JsonValueKind.String ->
        let s = v.GetString()
        if String.IsNullOrWhiteSpace s then [] else [ s ]
    | _ -> []

let splitTitleBody (body: string) : string * string =
    let lines = Regex.Split(body, @"\r?\n")
    if lines.Length > 0 then
        let m = Regex.Match(lines.[0], @"^#\s*(.+)$")
        if m.Success then
            let title = m.Groups.[1].Value.Trim()
            let rest =
                if lines.Length > 1 then
                    String.Join("\n", lines.[1..]).Trim()
                else ""
            title, rest
        else
            "", body.Trim()
    else
        "", ""

let stripLinks (text: string) : string =
    Regex.Replace(text, @"\[([^\]]+)\]\[([\w.\-]+)\]", "$1")

let escapeCell (text: string) : string =
    if String.IsNullOrWhiteSpace text then ""
    else
        let s = stripLinks text
        Regex.Replace(s.Replace("|", @"\|"), @"\r?\n", " ").Trim()

let orderSiblings (getKey: 'T -> string) (getAfter: 'T -> string) (items: 'T list) : 'T list =
    match items with
    | [] | [ _ ] -> items
    | _ ->
        let keySet = items |> List.map getKey |> HashSet<string>
        let placed = ResizeArray<'T>()
        let placedKeys = HashSet<string>()
        let remaining = ResizeArray<'T>(items)
        let mutable guard = 0
        while remaining.Count > 0 && guard < 10000 do
            guard <- guard + 1
            let mutable moved = false
            let mutable i = 0
            while i < remaining.Count && not moved do
                let item = remaining.[i]
                let k = getKey item
                let ak = getAfter item
                if String.IsNullOrEmpty ak || not (keySet.Contains ak) then
                    placed.Add(item)
                    placedKeys.Add(k) |> ignore
                    remaining.RemoveAt(i)
                    moved <- true
                elif placedKeys.Contains ak then
                    let idx = placed.FindIndex(fun p -> getKey p = ak)
                    placed.Insert(idx + 1, item)
                    placedKeys.Add(k) |> ignore
                    remaining.RemoveAt(i)
                    moved <- true
                else
                    i <- i + 1
            if not moved then
                let item = remaining.[0]
                placed.Add(item)
                placedKeys.Add(getKey item) |> ignore
                remaining.RemoveAt(0)
        placed |> Seq.toList

type SpineEntry = {
    Seq: int
    BlkOrd: int
    ChapterKey: string
    Depth: int
    Key: string
    Kind: string
    Parent: string
    AfterKey: string
    Keyword: string
    Binds: string
    Subject: string
    Raises: string
    Cond: string
    NoDiag: string
    DiagCode: string
    Body: string
    RaisesCode: string
    ExceptionTo: string
}

let loadAllSpineEntries (duckDb: string) (spineDir: string) : SpineEntry list =
    let spineUnix = toUnixPath (Path.GetFullPath spineDir)
    let sql = $"""
CREATE TEMP TABLE f AS
SELECT CAST(regexp_extract(parse_filename(filename), '^(\d+)', 1) AS INTEGER) AS seq, content
FROM read_text('{spineUnix}/[0-9][0-9][0-9][0-9]-*.md');
CREATE MACRO blocks(c, g) AS regexp_extract_all(c, '(?sm)^:::(\w+)\{{([^}}]*)\}}[ \t]*\r?\n(.*?)^:::[ \t]*\r?$', g);
CREATE TEMP TABLE b AS
SELECT seq, row_number() OVER () AS blk_ord,
       unnest(blocks(content, 1)) AS op,
       unnest(blocks(content, 2)) AS attrs,
       unnest(blocks(content, 3)) AS body
FROM f;
CREATE TEMP TABLE k AS
SELECT seq, blk_ord,
       regexp_extract(attrs, 'key=([\w.\-]+)', 1) AS key,
       regexp_extract(attrs, 'kind=(\w+)', 1) AS kind,
       trim(regexp_extract(attrs, 'keyword=("[^"]*"|\S+)', 1), '"') AS keyword,
       regexp_extract(attrs, 'parent=([\w.\-]+)', 1) AS parent,
       regexp_extract(attrs, 'after=([\w.\-]+)', 1) AS after_key,
       regexp_extract(attrs, 'subject=([\w.\-]+)', 1) AS subject,
       regexp_extract(attrs, 'raises=([\w.\-]+)', 1) AS raises,
       regexp_extract(attrs, 'binds=([\w.\-]+)', 1) AS binds,
       regexp_extract(attrs, 'cond=([\w.\-]+)', 1) AS cond,
       regexp_extract(attrs, 'no_diag="([^"]*)"', 1) AS no_diag,
       regexp_extract(attrs, 'code=([A-Z]+[0-9]+)', 1) AS diag_code,
       body
FROM b WHERE op = 'add';

CREATE TEMP TABLE rel AS
SELECT seq,
       regexp_extract(attrs, 'from=([\w.\-]+)', 1) AS src,
       regexp_extract(attrs, 'kind=(\w+)', 1) AS kind,
       regexp_extract(attrs, 'to=([\w.\-]+)', 1) AS dst
FROM b WHERE op = 'relate';

CREATE TEMP TABLE ch_map AS
WITH RECURSIVE w AS (
  SELECT key, key AS chapter_key, 0 AS depth FROM k WHERE kind = 'chapter'
  UNION ALL
  SELECT c.key, w.chapter_key, w.depth + 1 FROM k c JOIN w ON c.parent = w.key
)
SELECT * FROM w;

SELECT k.seq, k.blk_ord, m.chapter_key, m.depth, k.key, k.kind, k.parent, k.after_key,
       k.keyword, k.binds, k.subject, k.raises, k.cond, k.no_diag, k.diag_code, k.body,
       (SELECT d.diag_code FROM k d WHERE d.key = k.raises LIMIT 1) AS raises_code,
       (SELECT string_agg(r.dst, ',') FROM rel r WHERE r.src = k.key AND r.kind = 'exception_to') AS exc_to
FROM ch_map m JOIN k USING (key)
ORDER BY k.seq, k.blk_ord;
"""
    let code, stdout, stderr = runDuckDbWithFile duckDb "-json" sql
    if code <> 0 then
        failwithf "DuckDB query failed (exit %d): %s" code stderr
    let trimmed = stdout.Trim()
    if String.IsNullOrWhiteSpace trimmed || trimmed = "[]" then []
    else
        use doc = JsonDocument.Parse(trimmed)
        [ for el in doc.RootElement.EnumerateArray() do
            {
                Seq = getJsonInt el "seq"
                BlkOrd = getJsonInt el "blk_ord"
                ChapterKey = getJsonString el "chapter_key"
                Depth = getJsonInt el "depth"
                Key = getJsonString el "key"
                Kind = getJsonString el "kind"
                Parent = getJsonString el "parent"
                AfterKey = getJsonString el "after_key"
                Keyword = getJsonString el "keyword"
                Binds = getJsonString el "binds"
                Subject = getJsonString el "subject"
                Raises = getJsonString el "raises"
                Cond = getJsonString el "cond"
                NoDiag = getJsonString el "no_diag"
                DiagCode = getJsonString el "diag_code"
                Body = getJsonString el "body"
                RaisesCode = getJsonString el "raises_code"
                ExceptionTo = getJsonString el "exc_to"
            } ]

type SpineRelation = {
    Seq: int
    Src: string
    Kind: string
    Dst: string
}

type SpineSetInfo = {
    Seq: int
    FileName: string
    Title: string
}

let loadSpineRelations (duckDb: string) (spineDir: string) : SpineRelation list =
    let spineUnix = toUnixPath (Path.GetFullPath spineDir)
    let sql = $"""
CREATE TEMP TABLE f AS
SELECT CAST(regexp_extract(parse_filename(filename), '^(\d+)', 1) AS INTEGER) AS seq, content
FROM read_text('{spineUnix}/[0-9][0-9][0-9][0-9]-*.md');
CREATE MACRO blocks(c, g) AS regexp_extract_all(c, '(?sm)^:::(\w+)\{{([^}}]*)\}}[ \t]*\r?\n(.*?)^:::[ \t]*\r?$', g);
CREATE TEMP TABLE b AS
SELECT seq,
       unnest(blocks(content, 1)) AS op,
       unnest(blocks(content, 2)) AS attrs
FROM f;
SELECT seq,
       regexp_extract(attrs, 'from=([\w.\-]+)', 1) AS src,
       regexp_extract(attrs, 'kind=(\w+)', 1) AS kind,
       regexp_extract(attrs, 'to=([\w.\-]+)', 1) AS dst
FROM b WHERE op = 'relate'
ORDER BY seq, src, dst;
"""
    let code, stdout, stderr = runDuckDbWithFile duckDb "-json" sql
    if code <> 0 then
        failwithf "DuckDB relation query failed (exit %d): %s" code stderr
    let trimmed = stdout.Trim()
    if String.IsNullOrWhiteSpace trimmed || trimmed = "[]" then []
    else
        use doc = JsonDocument.Parse(trimmed)
        [ for el in doc.RootElement.EnumerateArray() do
            {
                Seq = getJsonInt el "seq"
                Src = getJsonString el "src"
                Kind = getJsonString el "kind"
                Dst = getJsonString el "dst"
            } ]

let loadActiveSets (spineDir: string) : SpineSetInfo list =
    Directory.GetFiles(spineDir, "*.md")
    |> Array.choose (fun path ->
        let name = Path.GetFileName(path)
        let m = Regex.Match(name, @"^(\d{4})-.*\.md$")
        if not m.Success then None
        else
            let seq = Int32.Parse(m.Groups.[1].Value)
            let title =
                File.ReadLines(path)
                |> Seq.truncate 10
                |> Seq.tryPick (fun line ->
                    let tm = Regex.Match(line, @"^title:\s*[""']?(.+?)[""']?\s*$")
                    if tm.Success then Some (tm.Groups.[1].Value.Trim()) else None)
                |> Option.defaultValue name
            Some { Seq = seq; FileName = name; Title = title })
    |> Array.sortBy (fun s -> s.Seq)
    |> Array.toList
