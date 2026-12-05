module ClefSpec.Build.RunnerDag

open System
open System.Collections.Generic
open System.Diagnostics
open System.IO
open System.Security.Cryptography
open System.Text
open System.Text.Json
open System.Threading
open System.Threading.Tasks
open Ranvier.Build

type ExtractDef =
    {
        Script: string
        WorkingDir: string option
        Outputs: string[]
    }

type RunnerDef =
    {
        Name: string
        Description: string
        Enabled: bool
        Modules: string[]
        VerifyMode: string
        Extract: ExtractDef option
        Command: string option
        Args: string[]
        WorkingDir: string option
        WatchPaths: string[]
    }

let private utf8NoBom = UTF8Encoding (false)

let private resolvePath (baseDir: string) (p: string) : string =
    if Path.IsPathRooted p then Path.GetFullPath p
    else Path.GetFullPath (Path.Combine (baseDir, p))

let private tryGetString (el: JsonElement) (prop: string) : string option =
    let mutable v = Unchecked.defaultof<JsonElement>

    if el.ValueKind = JsonValueKind.Object && el.TryGetProperty (prop, &v) && v.ValueKind = JsonValueKind.String then
        let s = v.GetString ()
        if String.IsNullOrWhiteSpace s then None else Some s
    else
        None

let private tryGetBool (el: JsonElement) (prop: string) (defaultVal: bool) : bool =
    let mutable v = Unchecked.defaultof<JsonElement>

    if el.ValueKind = JsonValueKind.Object && el.TryGetProperty (prop, &v) then
        if v.ValueKind = JsonValueKind.True then true
        elif v.ValueKind = JsonValueKind.False then false
        else defaultVal
    else
        defaultVal

let private getStringArray (el: JsonElement) (prop: string) : string[] =
    let mutable v = Unchecked.defaultof<JsonElement>

    if el.ValueKind = JsonValueKind.Object && el.TryGetProperty (prop, &v) && v.ValueKind = JsonValueKind.Array then
        let list = ResizeArray<string>()

        for item in v.EnumerateArray () do
            if item.ValueKind = JsonValueKind.String then
                let s = item.GetString ()
                if not (String.IsNullOrWhiteSpace s) then
                    list.Add s

        list.ToArray ()
    else
        Array.empty

let resolveManifestPath (repoRoot: string) (manifestOpt: string option) : string =
    match manifestOpt with
    | Some p when not (String.IsNullOrWhiteSpace p) -> resolvePath repoRoot p
    | _ ->
        let envPath = Environment.GetEnvironmentVariable "CLEF_SPEC_RUNNERS"

        if not (String.IsNullOrWhiteSpace envPath) then
            resolvePath repoRoot envPath
        else
            Path.Combine (repoRoot, "theories", "runners.json")

let loadManifest (repoRoot: string) (manifestOpt: string option) : Result<string * RunnerDef[], string> =
    let path = resolveManifestPath repoRoot manifestOpt

    if not (File.Exists path) then
        Error ($"Runner manifest not found: {path}. Create theories/runners.json or pass --manifest <path>.")
    else
        try
            use doc = JsonDocument.Parse (File.ReadAllText path)
            let root = doc.RootElement
            let mutable arrEl = Unchecked.defaultof<JsonElement>

            let runnersEl =
                if root.ValueKind = JsonValueKind.Object && root.TryGetProperty ("runners", &arrEl) && arrEl.ValueKind = JsonValueKind.Array then
                    arrEl
                elif root.ValueKind = JsonValueKind.Array then
                    root
                else
                    failwith "Runner manifest must be a JSON object with a 'runners' array (or a top-level array)."

            let defs = ResizeArray<RunnerDef>()

            for item in runnersEl.EnumerateArray () do
                match tryGetString item "name" with
                | None -> failwith "Every runner entry in runners.json must have a non-empty 'name'."
                | Some name ->
                    let desc = tryGetString item "description" |> Option.defaultValue ""
                    let enabled = tryGetBool item "enabled" true
                    let modules = getStringArray item "modules"
                    let verifyMode = tryGetString item "verifyMode" |> Option.defaultValue "verify"
                    let command = tryGetString item "command"
                    let args = getStringArray item "args"
                    let workDir = tryGetString item "workingDir"
                    let watchPaths = getStringArray item "watchPaths"

                    let mutable extEl = Unchecked.defaultof<JsonElement>

                    let extractOpt =
                        if item.TryGetProperty ("extract", &extEl) && extEl.ValueKind = JsonValueKind.Object then
                            match tryGetString extEl "script" with
                            | Some sc ->
                                Some
                                    {
                                        Script = sc
                                        WorkingDir = tryGetString extEl "workingDir"
                                        Outputs = getStringArray extEl "outputs"
                                    }
                            | None -> failwith ($"Runner '{name}' has an 'extract' block without a 'script' path.")
                        else
                            None

                    defs.Add
                        {
                            Name = name
                            Description = desc
                            Enabled = enabled
                            Modules = modules
                            VerifyMode = verifyMode
                            Extract = extractOpt
                            Command = command
                            Args = args
                            WorkingDir = workDir
                            WatchPaths = watchPaths
                        }

            Ok (path, defs.ToArray ())
        with ex ->
            Error ($"Failed to parse runner manifest {path}: {ex.Message}")

let private runExternalCommandAsync
    (command: string)
    (args: string[])
    (workDir: string)
    (extraEnv: (string * string) list)
    (writeLine: string -> unit)
    (ct: CancellationToken)
    : Task<int> =
    task {
        let psi = ProcessStartInfo ()
        psi.FileName <- command
        psi.WorkingDirectory <- workDir
        psi.UseShellExecute <- false
        psi.RedirectStandardOutput <- true
        psi.RedirectStandardError <- true
        psi.CreateNoWindow <- true

        for a in args do
            psi.ArgumentList.Add a

        for (k, v) in extraEnv do
            psi.Environment[k] <- v

        use proc = new Process ()
        proc.StartInfo <- psi

        if not (proc.Start ()) then
            writeLine ($"  [runner ERROR] Failed to start command: {command}")
            return -1
        else
            let pump (reader: StreamReader) (prefix: string) =
                task {
                    let mutable stop = false

                    while not stop do
                        let! line = reader.ReadLineAsync ct

                        if isNull line then
                            stop <- true
                        else
                            writeLine (prefix + line)
                }

            let outTask = pump proc.StandardOutput "  | "
            let errTask = pump proc.StandardError "  ! "
            do! proc.WaitForExitAsync ct
            do! outTask
            do! errTask
            return proc.ExitCode
    }

let private sha256HexOfStrings (parts: string seq) : string =
    use ms = new MemoryStream ()

    for p in parts do
        let b = utf8NoBom.GetBytes p
        ms.Write (b, 0, b.Length)
        ms.WriteByte 0uy

    Convert.ToHexString (SHA256.HashData (ms.ToArray ()))

let private executeOneRunnerAsync
    (repoRoot: string)
    (runner: RunnerDef)
    (noCache: bool)
    (writeLine: string -> unit)
    (ct: CancellationToken)
    : Task<Result<unit, string>> =
    task {
        let sw = Stopwatch.StartNew ()
        writeLine ($"[runner:{runner.Name}] Starting ({runner.Description})")

        let! proofAndExtractRes =
            RocqDag.withSharedEngineAsync
                repoRoot
                (fun rocqEngine ->
                    task {
                        let! modRes =
                            if runner.Modules.Length = 0 then
                                Task.FromResult (Ok Array.empty)
                            elif runner.VerifyMode.Equals ("check", StringComparison.OrdinalIgnoreCase) then
                                rocqEngine.CheckModulesAsync (runner.Modules, noCache, writeLine, ct)
                            else
                                rocqEngine.VerifyModulesAsync (runner.Modules, noCache, writeLine, ct)

                        match modRes with
                        | Error err -> return Error err
                        | Ok stepResults ->
                            let proofDigest =
                                stepResults
                                |> Array.sortBy (fun r -> r.ModuleName)
                                |> Array.map (fun r -> r.ModuleName + "=" + r.ArtifactDigest)
                                |> sha256HexOfStrings

                            let cachedCnt = stepResults |> Array.filter (fun r -> r.CacheHit) |> Array.length
                            let rebuiltCnt = stepResults.Length - cachedCnt
                            writeLine ($"  [proofs] {stepResults.Length} upstream module(s) ready ({rebuiltCnt} rebuilt, {cachedCnt} cached, digest={proofDigest.Substring(0, 12)})")

                            match runner.Extract with
                            | None -> return Ok (proofDigest, "")
                            | Some ext ->
                                let! extRes =
                                    rocqEngine.ExtractScriptAsync (ext.Script, ext.WorkingDir, runner.Modules, ext.Outputs, noCache, writeLine, ct)

                                match extRes with
                                | Error err -> return Error err
                                | Ok (extDigest, _) -> return Ok (proofDigest, extDigest)
                    })
                ct

        match proofAndExtractRes with
        | Error err -> return Error ($"Runner '{runner.Name}' proof/extract stage failed:\n{err}")
        | Ok (proofDigest, extDigest) ->
            match runner.Command with
            | None ->
                sw.Stop ()
                writeLine ($"[runner:{runner.Name}] PASS (extract-only, {sw.ElapsedMilliseconds} ms)")
                return Ok ()
            | Some cmd ->
                let workDir =
                    match runner.WorkingDir with
                    | Some wd -> resolvePath repoRoot wd
                    | None -> repoRoot

                if not (Directory.Exists workDir) then
                    return Error ($"Runner '{runner.Name}' workingDir does not exist: {workDir}")
                else
                    writeLine ($"  [exec] {cmd} {String.Join(' ', runner.Args)}  (cwd={workDir})")

                    let env =
                        [
                            "CLEF_SPEC_ROOT", Path.GetFullPath repoRoot
                            "CLEF_SPEC_PROOFS_DIGEST", proofDigest
                            if not (String.IsNullOrEmpty extDigest) then
                                "CLEF_SPEC_EXTRACT_DIGEST", extDigest
                        ]

                    let! exitCode = runExternalCommandAsync cmd runner.Args workDir env writeLine ct
                    sw.Stop ()

                    if exitCode <> 0 then
                        return Error ($"Runner '{runner.Name}' failed with exit code {exitCode} after {sw.ElapsedMilliseconds} ms.")
                    else
                        writeLine ($"[runner:{runner.Name}] PASS ({sw.ElapsedMilliseconds} ms)")
                        return Ok ()
    }

let runListDirectAsync (repoRoot: string) (manifestOpt: string option) (writeLine: string -> unit) : Task<Result<unit, string>> =
    task {
        match loadManifest repoRoot manifestOpt with
        | Error err -> return Error err
        | Ok (path, defs) ->
            writeLine ($"[runners] Manifest: {path} ({defs.Length} runner(s))")

            for r in defs do
                let mods = if r.Modules.Length = 0 then "(none)" else String.Join (", ", r.Modules)
                let wdStr =
                    match r.WorkingDir with
                    | Some wd ->
                        let absWd = resolvePath repoRoot wd
                        let exists = if Directory.Exists absWd then "ok" else "MISSING"
                        $"{absWd} [{exists}]"
                    | None -> repoRoot

                let extStr =
                    match r.Extract with
                    | Some e -> e.Script
                    | None -> "(none)"

                let status = if r.Enabled then "enabled" else "disabled"
                writeLine ($"  - {r.Name} ({status}, mode={r.VerifyMode})")
                if not (String.IsNullOrWhiteSpace r.Description) then
                    writeLine ($"      desc:    {r.Description}")
                writeLine ($"      modules: {mods}")
                writeLine ($"      extract: {extStr}")
                writeLine ($"      cwd:     {wdStr}")

            return Ok ()
    }

let runDirectAsync
    (repoRoot: string)
    (nameOpt: string option)
    (manifestOpt: string option)
    (noCache: bool)
    (writeLine: string -> unit)
    (ct: CancellationToken)
    : Task<Result<unit, string>> =
    task {
        match loadManifest repoRoot manifestOpt with
        | Error err -> return Error err
        | Ok (_, defs) ->
            let selected =
                match nameOpt with
                | Some name when not (String.IsNullOrWhiteSpace name) ->
                    defs |> Array.filter (fun r -> r.Name.Equals (name.Trim (), StringComparison.OrdinalIgnoreCase))
                | _ ->
                    defs |> Array.filter (fun r -> r.Enabled)

            if selected.Length = 0 then
                match nameOpt with
                | Some name -> return Error ($"Runner '{name}' not found in manifest.")
                | None ->
                    writeLine "[runners] No enabled runners found in manifest."
                    return Ok ()
            else
                let mutable failure: string option = None

                for r in selected do
                    if failure.IsNone then
                        let! res = executeOneRunnerAsync repoRoot r noCache writeLine ct

                        match res with
                        | Ok () -> ()
                        | Error err -> failure <- Some err

                match failure with
                | Some err -> return Error err
                | None -> return Ok ()
    }

let private snapshotWatchedPaths (repoRoot: string) (watchPaths: string[]) : Dictionary<string, int64 * int64> =
    let map = Dictionary<string, int64 * int64>(StringComparer.OrdinalIgnoreCase)
    let exts = HashSet<string>([| ".v"; ".fs"; ".fsi"; ".fsx"; ".ml"; ".mli"; ".json"; ".clef" |], StringComparer.OrdinalIgnoreCase)

    let scanRoot (root: string) =
        if File.Exists root then
            let fi = FileInfo root
            map[fi.FullName] <- (fi.Length, fi.LastWriteTimeUtc.Ticks)
        elif Directory.Exists root then
            for f in Directory.EnumerateFiles (root, "*", SearchOption.AllDirectories) do
                if not (f.Contains ("\\bin\\", StringComparison.OrdinalIgnoreCase)
                        || f.Contains ("\\obj\\", StringComparison.OrdinalIgnoreCase)
                        || f.Contains ("\\.git\\", StringComparison.OrdinalIgnoreCase)
                        || f.Contains ("\\.artifacts\\", StringComparison.OrdinalIgnoreCase)) then
                    if exts.Contains (Path.GetExtension f) then
                        try
                            let fi = FileInfo f
                            map[fi.FullName] <- (fi.Length, fi.LastWriteTimeUtc.Ticks)
                        with _ -> ()

    scanRoot (Path.Combine (repoRoot, "theories"))

    for wp in watchPaths do
        scanRoot (resolvePath repoRoot wp)

    map

let private snapshotsDiffer (a: Dictionary<string, int64 * int64>) (b: Dictionary<string, int64 * int64>) : bool =
    if a.Count <> b.Count then
        true
    else
        let mutable diff = false

        for KeyValue (k, v) in b do
            let mutable prev = (0L, 0L)

            if not (a.TryGetValue (k, &prev)) || prev <> v then
                diff <- true

        diff

let runWatch (repoRoot: string) (nameOpt: string option) (manifestOpt: string option) : Proc<unit> =
    proc {
        let! ctx = Proc.context

        match loadManifest repoRoot manifestOpt with
        | Error err -> return! Proc.fail err
        | Ok (_, defs) ->
            let targetOpt =
                match nameOpt with
                | Some name when not (String.IsNullOrWhiteSpace name) ->
                    defs |> Array.tryFind (fun r -> r.Name.Equals (name.Trim (), StringComparison.OrdinalIgnoreCase))
                | _ ->
                    defs |> Array.tryFind (fun r -> r.Enabled)

            match targetOpt with
            | None -> return! Proc.fail "No matching runner found to watch. Pass --name <runner>."
            | Some runner ->
                ctx.WriteLine ($"[runners watch] Watching '{runner.Name}' (theories/**/*.v + {runner.WatchPaths.Length} external path(s)). Press Ctrl+C to stop.")

                let! () =
                    Proc.ofTask (fun ct ->
                        task {
                            let mutable lastSnap = snapshotWatchedPaths repoRoot runner.WatchPaths
                            let! initRes = executeOneRunnerAsync repoRoot runner false ctx.WriteLine ct

                            match initRes with
                            | Ok () -> ()
                            | Error e -> ctx.WriteLine ($"[runners watch] Initial run FAILED:\n{e}")

                            while not ct.IsCancellationRequested do
                                try
                                    do! Task.Delay (500, ct)
                                with :? OperationCanceledException -> ()

                                if not ct.IsCancellationRequested then
                                    let currSnap = snapshotWatchedPaths repoRoot runner.WatchPaths

                                    if snapshotsDiffer lastSnap currSnap then
                                        lastSnap <- currSnap
                                        ctx.WriteLine ($"[runners watch] File change detected -> re-running '{runner.Name}' on hot Ranvier.Dag engine...")
                                        let! res = executeOneRunnerAsync repoRoot runner false ctx.WriteLine ct

                                        match res with
                                        | Ok () -> ()
                                        | Error e -> ctx.WriteLine ($"[runners watch] FAILED:\n{e}")
                        })

                return ()
    }
