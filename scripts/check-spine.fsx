#load "SpineLib.fsx"

open System
open System.IO
open System.Text.RegularExpressions
open SpineLib

let args = parseCliArgs (fsi.CommandLineArgs |> Array.skip 1)
let scriptDir = __SOURCE_DIRECTORY__
let repoRoot = repoRootFromScript scriptDir

let spineDir =
    args |> tryGetArg "spine" |> Option.defaultValue (Path.Combine(repoRoot, "spine")) |> Path.GetFullPath
let checksDir =
    args |> tryGetArg "checks" |> Option.defaultValue (Path.Combine(spineDir, "checks")) |> Path.GetFullPath
let skipRegistry = hasFlag "skip-registry" args
let duckDb = resolveDuckDb (tryGetArg "duckdb" args)

if not (Directory.Exists spineDir) then
    failwithf "Spine directory not found: %s" spineDir
if not (Directory.Exists checksDir) then
    failwithf "Checks directory not found: %s" checksDir

let spineUnix = toUnixPath spineDir
let sql10Path = Path.Combine(checksDir, "10-spine-check.sql")
let sql17Path = Path.Combine(checksDir, "17-enforcement-table.sql")

let tmpDir = Path.Combine(Path.GetTempPath(), $"clef-spine-check-{Guid.NewGuid():N}")
Directory.CreateDirectory(tmpDir) |> ignore

let exitCode =
    try
        let tmp10 = Path.Combine(tmpDir, "10-spine-check.sql")
        let tmp17 = Path.Combine(tmpDir, "17-enforcement-table.sql")
        let tmpAll = Path.Combine(tmpDir, "run-all.sql")

        let sql10 =
            Regex.Replace(
                readUtf8 sql10Path,
                @"read_text\('[^']+'\)",
                $"read_text('{spineUnix}/[0-9][0-9][0-9][0-9]-*.md')"
            )
        let tmp10Unix = toUnixPath tmp10
        let sql17 =
            Regex.Replace(
                readUtf8 sql17Path,
                @"\.read\s+\S+10-spine-check\.sql",
                $".read {tmp10Unix}"
            )
        writeUtf8 tmp10 sql10
        writeUtf8 tmp17 sql17

        let tmp17Unix = toUnixPath tmp17
        let statsSql = $"""
.read {tmp17Unix}
.print === SPINE_TOTALS ===
SELECT kind, COUNT(*) AS n FROM k GROUP BY kind ORDER BY n DESC, kind;
.print === SPINE_GRAND_TOTAL ===
SELECT COUNT(*) AS total FROM k;
"""
        writeUtf8 tmpAll statsSql

        let _, stdout, stderr = runProcess duckDb [ "-markdown"; "-c"; $".read {toUnixPath tmpAll}" ]
        let combined =
            [ stdout; stderr ]
            |> List.collect (fun s -> Regex.Split(s, @"\r?\n") |> Array.toList)
            |> List.filter (fun l ->
                not (Regex.IsMatch(l, @"^\|---"))
                && not (l.Contains("agent mode"))
                && not (l.Contains("rows, hash")))
            |> List.toArray

        let sqlErrors =
            combined
            |> Array.filter (fun l -> Regex.IsMatch(l, @"^(?i)(parser|binder|catalog|conversion|invalid|io) ?error"))

        if sqlErrors.Length > 0 then
            eprintfn "DuckDB SQL errors:"
            for e in sqlErrors do eprintfn "%s" e
            2
        else
            let mutable badChecks = 0
            let mutable totalChecks = 0
            for i = 0 to combined.Length - 1 do
                if combined.[i].Contains("expect none") then
                    totalChecks <- totalChecks + 1
                    let rows = ResizeArray<string>()
                    let mutable j = i + 2
                    while j < combined.Length && not (combined.[j].StartsWith("--")) && not (combined.[j].StartsWith("=== ")) do
                        if not (String.IsNullOrWhiteSpace combined.[j]) then
                            rows.Add(combined.[j])
                        j <- j + 1
                    if rows.Count > 0 then
                        badChecks <- badChecks + 1
                        eprintfn "%s" combined.[i]
                        for r in rows |> Seq.truncate 12 do
                            eprintfn "  %s" r

            match Array.tryFindIndex ((=) "=== SPINE_TOTALS ===") combined with
            | Some idx ->
                printfn ""
                for l in combined.[(idx + 1)..] do
                    if l <> "=== SPINE_GRAND_TOTAL ===" then
                        printfn "%s" l
            | None -> ()

            let changeSets =
                Directory.GetFiles(spineDir, "*.md")
                |> Array.filter (fun f -> Regex.IsMatch(Path.GetFileName f, @"^\d{4}-.*\.md$"))
            let decidedCount =
                changeSets
                |> Array.filter (fun f -> Regex.IsMatch(readUtf8 f, @"(?m)^\*\*Decided[^:]*:\*\*"))
                |> Array.length

            printfn ""
            printfn "checks with rows: %d of %d" badChecks totalChecks
            printfn "change-set files: %d (decided: %d, without Decided: %d)" changeSets.Length decidedCount (changeSets.Length - decidedCount)

            let mutable regFailed = false
            let regPath = Path.Combine(spineDir, "diagnostics-registry.json")
            let syncScript = Path.Combine(scriptDir, "sync-diagnostics.fsx")
            if not skipRegistry && File.Exists regPath && File.Exists syncScript then
                let rc, sOut, sErr =
                    runProcess "dotnet" [
                        "fsi"; "--nologo"; "--exec"; syncScript; "--"
                        "--spine"; spineDir
                        "--registry"; regPath
                        "--duckdb"; duckDb
                        "--check-only"
                    ]
                if not (String.IsNullOrWhiteSpace sOut) then printf "%s" sOut
                if not (String.IsNullOrWhiteSpace sErr) then eprintf "%s" sErr
                if rc <> 0 then regFailed <- true

            if badChecks > 0 || regFailed then 1 else 0
    finally
        if Directory.Exists tmpDir then
            Directory.Delete(tmpDir, true)

exit exitCode
