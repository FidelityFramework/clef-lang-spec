module ClefSpec.Build.RunnerDag

open System
open System.Collections.Generic
open System.Diagnostics
open System.IO
open System.Security.Cryptography
open System.Text
open System.Text.Json
open System.Text.RegularExpressions
open System.Threading
open System.Threading.Tasks
open Ranvier.Build

type ExtractDef =
    {
        Script: string
        WorkingDir: string option
        Outputs: string[]
    }

type FileParityCheck =
    {
        Label: string
        Left: string
        Right: string
    }

type TheoryMirrorCheck =
    {
        Mirror: string
        Canonical: string
    }

type TheoryMirrorDirCheck =
    {
        MirrorDir: string
        CanonicalRoot: string
        Exclude: string[]
        Overrides: (string * string)[]
    }

type ExtractedTableCheck =
    {
        Kind: string
        MlFile: string
        FsFile: string
    }

type SourceHygieneRule =
    {
        Name: string
        Pattern: string
        IgnoreCase: bool
        StripLineComments: bool
    }

type SourceHygieneCheck =
    {
        Roots: string[]
        Extensions: string[]
        Rules: SourceHygieneRule[]
    }

type DriftChecksDef =
    {
        RequiredFiles: string[]
        FileParity: FileParityCheck[]
        TheoryMirrors: TheoryMirrorCheck[]
        TheoryMirrorDirs: TheoryMirrorDirCheck[]
        ExtractedTables: ExtractedTableCheck[]
        SourceHygiene: SourceHygieneCheck[]
    }

type RunnerDef =
    {
        Name: string
        Description: string
        Enabled: bool
        Modules: string[]
        VerifyMode: string
        Extract: ExtractDef option
        DriftChecks: DriftChecksDef option
        Command: string option
        Args: string[]
        WorkingDir: string option
        WatchPaths: string[]
    }

let private utf8NoBom = UTF8Encoding (false)

let private resolvePath (baseDir: string) (p: string) : string =
    if Path.IsPathRooted p then Path.GetFullPath p
    else Path.GetFullPath (Path.Combine (baseDir, p))

let private sha256HexOfFile (path: string) : string =
    use stream =
        new FileStream (
            path,
            FileMode.Open,
            FileAccess.Read,
            FileShare.ReadWrite ||| FileShare.Delete,
            65536,
            FileOptions.SequentialScan
        )

    Convert.ToHexString (SHA256.HashData stream)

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

let private parseDriftChecks (el: JsonElement) : DriftChecksDef option =
    let mutable dcEl = Unchecked.defaultof<JsonElement>

    if el.ValueKind <> JsonValueKind.Object || not (el.TryGetProperty ("driftChecks", &dcEl)) || dcEl.ValueKind <> JsonValueKind.Object then
        None
    else
        let requiredFiles = getStringArray dcEl "requiredFiles"

        let fileParity = ResizeArray<FileParityCheck>()
        let mutable fpEl = Unchecked.defaultof<JsonElement>

        if dcEl.TryGetProperty ("fileParity", &fpEl) && fpEl.ValueKind = JsonValueKind.Array then
            for item in fpEl.EnumerateArray () do
                match tryGetString item "left", tryGetString item "right" with
                | Some l, Some r ->
                    let lbl = tryGetString item "label" |> Option.defaultValue (Path.GetFileName l)
                    fileParity.Add { Label = lbl; Left = l; Right = r }
                | _ -> failwith "Each fileParity entry requires 'left' and 'right'."

        let theoryMirrors = ResizeArray<TheoryMirrorCheck>()
        let mutable tmEl = Unchecked.defaultof<JsonElement>

        if dcEl.TryGetProperty ("theoryMirrors", &tmEl) && tmEl.ValueKind = JsonValueKind.Array then
            for item in tmEl.EnumerateArray () do
                match tryGetString item "mirror", tryGetString item "canonical" with
                | Some m, Some c -> theoryMirrors.Add { Mirror = m; Canonical = c }
                | _ -> failwith "Each theoryMirrors entry requires 'mirror' and 'canonical'."

        let theoryMirrorDirs = ResizeArray<TheoryMirrorDirCheck>()
        let mutable tmdEl = Unchecked.defaultof<JsonElement>

        if dcEl.TryGetProperty ("theoryMirrorDirs", &tmdEl) && tmdEl.ValueKind = JsonValueKind.Array then
            for item in tmdEl.EnumerateArray () do
                match tryGetString item "mirrorDir", tryGetString item "canonicalRoot" with
                | Some md, Some cr ->
                    let excl = getStringArray item "exclude"
                    let ovs = ResizeArray<string * string>()
                    let mutable ovEl = Unchecked.defaultof<JsonElement>

                    if item.TryGetProperty ("overrides", &ovEl) && ovEl.ValueKind = JsonValueKind.Object then
                        for prop in ovEl.EnumerateObject () do
                            if prop.Value.ValueKind = JsonValueKind.String then
                                ovs.Add (prop.Name, prop.Value.GetString ())

                    theoryMirrorDirs.Add
                        {
                            MirrorDir = md
                            CanonicalRoot = cr
                            Exclude = excl
                            Overrides = ovs.ToArray ()
                        }
                | _ -> failwith "Each theoryMirrorDirs entry requires 'mirrorDir' and 'canonicalRoot'."

        let extractedTables = ResizeArray<ExtractedTableCheck>()
        let mutable etEl = Unchecked.defaultof<JsonElement>

        if dcEl.TryGetProperty ("extractedTables", &etEl) && etEl.ValueKind = JsonValueKind.Array then
            for item in etEl.EnumerateArray () do
                match tryGetString item "kind", tryGetString item "mlFile", tryGetString item "fsFile" with
                | Some k, Some ml, Some fs ->
                    extractedTables.Add { Kind = k; MlFile = ml; FsFile = fs }
                | _ -> failwith "Each extractedTables entry requires 'kind', 'mlFile', and 'fsFile'."

        let sourceHygiene = ResizeArray<SourceHygieneCheck>()
        let mutable shEl = Unchecked.defaultof<JsonElement>

        if dcEl.TryGetProperty ("sourceHygiene", &shEl) && shEl.ValueKind = JsonValueKind.Array then
            for item in shEl.EnumerateArray () do
                let roots = getStringArray item "roots"
                let exts = getStringArray item "extensions"
                let rules = ResizeArray<SourceHygieneRule>()
                let mutable rulesEl = Unchecked.defaultof<JsonElement>

                if item.TryGetProperty ("rules", &rulesEl) && rulesEl.ValueKind = JsonValueKind.Array then
                    for rItem in rulesEl.EnumerateArray () do
                        match tryGetString rItem "name", tryGetString rItem "pattern" with
                        | Some nm, Some pat ->
                            rules.Add
                                {
                                    Name = nm
                                    Pattern = pat
                                    IgnoreCase = tryGetBool rItem "ignoreCase" false
                                    StripLineComments = tryGetBool rItem "stripLineComments" false
                                }
                        | _ -> failwith "Each sourceHygiene rule requires 'name' and 'pattern'."

                sourceHygiene.Add { Roots = roots; Extensions = exts; Rules = rules.ToArray () }

        Some
            {
                RequiredFiles = requiredFiles
                FileParity = fileParity.ToArray ()
                TheoryMirrors = theoryMirrors.ToArray ()
                TheoryMirrorDirs = theoryMirrorDirs.ToArray ()
                ExtractedTables = extractedTables.ToArray ()
                SourceHygiene = sourceHygiene.ToArray ()
            }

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

                    let driftOpt = parseDriftChecks item

                    defs.Add
                        {
                            Name = name
                            Description = desc
                            Enabled = enabled
                            Modules = modules
                            VerifyMode = verifyMode
                            Extract = extractOpt
                            DriftChecks = driftOpt
                            Command = command
                            Args = args
                            WorkingDir = workDir
                            WatchPaths = watchPaths
                        }

            Ok (path, defs.ToArray ())
        with ex ->
            Error ($"Failed to parse runner manifest {path}: {ex.Message}")

let private rxOldImport = Regex (@"From\s+RelationalParsing\s+Require\b", RegexOptions.Compiled)
let private rxClefImport = Regex (@"From\s+ClefSpec\.(Parsing|Arena|Phg|Boundary|Semantics|EndToEnd)\s+Require\b", RegexOptions.Compiled)

let private normalizeTheoryForMirrorComparison (text: string) : string =
    let lf = text.Replace("\r\n", "\n")
    let s1 = rxOldImport.Replace (lf, "FROM_ROOT")
    rxClefImport.Replace (s1, "FROM_ROOT")

let private verifyExtractedTable (repoRoot: string) (chk: ExtractedTableCheck) (failures: ResizeArray<string>) (writeLine: string -> unit) : unit =
    let mlPath = resolvePath repoRoot chk.MlFile
    let fsPath = resolvePath repoRoot chk.FsFile

    if not (File.Exists mlPath) then
        failures.Add ($"Extracted OCaml file missing: {mlPath}")
    elif not (File.Exists fsPath) then
        failures.Add ($"Generated F# file missing: {fsPath}")
    else
        let mlText = (File.ReadAllText mlPath).Replace("\r\n", "\n")
        let fsText = (File.ReadAllText fsPath).Replace("\r\n", "\n")

        match chk.Kind.ToLowerInvariant () with
        | "farscape-boundary" ->
            if not (mlText.Contains ("let abi_width_bits_of_tag", StringComparison.Ordinal)
                    && mlText.Contains ("let borrow_step", StringComparison.Ordinal)
                    && mlText.Contains ("let owned_step", StringComparison.Ordinal)) then
                failures.Add ($"{mlPath} is missing extracted FarscapeBoundary definitions.")
            else
                let expectedWidth = "let abiWidthBitsTable : byte[] = [| 8uy; 16uy; 32uy; 64uy |]"

                if not (fsText.Contains (expectedWidth, StringComparison.Ordinal)) then
                    failures.Add ($"{fsPath}: abiWidthBitsTable drifted from FarscapeBoundary.abi_width_bits_of_tag.")

                let extractByteList (tableName: string) : string =
                    let m = Regex.Match (fsText, $"let {tableName} : byte\\[\\] = \\[\\|([\\s\\S]*?)\\|\\]")

                    if not m.Success then
                        ""
                    else
                        let vals = ResizeArray<string>()

                        for bm in Regex.Matches (m.Groups[1].Value, @"\d+uy") do
                            vals.Add bm.Value

                        String.Join (",", vals)

                let borrowVals = extractByteList "borrowTypestateTable"
                let expectedBorrow = "1uy,3uy,0uy,0uy,3uy,1uy,2uy,2uy,3uy,3uy,2uy,2uy,3uy,3uy,3uy,3uy"

                if borrowVals <> expectedBorrow then
                    failures.Add ($"{fsPath}: borrowTypestateTable drifted (got [{borrowVals}], expected [{expectedBorrow}]).")

                let ownedVals = extractByteList "ownedTypestateTable"
                let expectedOwned = "1uy,2uy,3uy,3uy,3uy,3uy,1uy,2uy,3uy,3uy,3uy,3uy,3uy,3uy,3uy,3uy"

                if ownedVals <> expectedOwned then
                    failures.Add ($"{fsPath}: ownedTypestateTable drifted (got [{ownedVals}], expected [{expectedOwned}]).")

                writeLine ($"  [drift OK] {Path.GetFileName fsPath} matches extracted {Path.GetFileName mlPath} (FarscapeBoundary)")

        | "clef-arena-plan" ->
            let mAssocs = Regex.Match (mlText, @"let clef_tier_assocs =([\s\S]*?)\n\s*let ")

            if not mAssocs.Success then
                failures.Add ($"{mlPath}: could not locate extracted clef_tier_assocs.")
            else
                let assocBools = ResizeArray<string>()

                for am in Regex.Matches (mAssocs.Groups[1].Value, @"Tiers\.(Right|Left)") do
                    assocBools.Add (if am.Groups[1].Value = "Right" then "true" else "false")

                let expectedTier = "let tierRightAssoc : bool[] = [| false; " + String.Join ("; ", assocBools) + " |]"

                if not (fsText.Contains (expectedTier, StringComparison.Ordinal)) then
                    failures.Add ($"{fsPath}: tierRightAssoc drifted from ClefArenaPlan.clef_tier_assocs (expected: {expectedTier}).")

                let mFsRes = Regex.Match (fsText, @"let reservedWords : string\[\] = \[\|([\s\S]*?)\|\]")
                let mMlRes = Regex.Match (mlText, @"let reserved =([\s\S]*?)\n\s*(?:let |end)")

                if not mFsRes.Success || not mMlRes.Success then
                    failures.Add ($"Could not locate reservedWords / LocatedBinding.reserved between {fsPath} and {mlPath}.")
                else
                    let fsWords = ResizeArray<string>()

                    for wm in Regex.Matches (mFsRes.Groups[1].Value, "\"([^\"]+)\"") do
                        fsWords.Add wm.Groups[1].Value

                    let mlWords = ResizeArray<string>()
                    let asciiRx = Regex (@"Ascii\s*\(\s*(true|false)\s*,\s*(true|false)\s*,\s*(true|false)\s*,\s*(true|false)\s*,\s*(true|false)\s*,\s*(true|false)\s*,\s*(true|false)\s*,\s*(true|false)\s*\)", RegexOptions.Singleline)
                    let chunks = mMlRes.Groups[1].Value.Split ([| "EmptyString" |], StringSplitOptions.None)

                    for ci = 0 to chunks.Length - 2 do
                        let sb = StringBuilder ()

                        for am in asciiRx.Matches chunks[ci] do
                            let mutable code = 0

                            for bit = 0 to 7 do
                                if am.Groups[bit + 1].Value = "true" then
                                    code <- code ||| (1 <<< bit)

                            sb.Append (char code) |> ignore

                        if sb.Length > 0 then
                            mlWords.Add (sb.ToString ())

                    if String.Join (",", fsWords) <> String.Join (",", mlWords) then
                        failures.Add ($"{fsPath}: reservedWords ({fsWords.Count}) drifted from LocatedBinding.reserved ({mlWords.Count}).")
                    else
                        writeLine ($"  [drift OK] {Path.GetFileName fsPath} matches extracted {Path.GetFileName mlPath} ({assocBools.Count} tiers, {fsWords.Count} reserved words)")

        | "access-lattice" ->
            if not (mlText.Contains ("let accLe", StringComparison.Ordinal)
                    && mlText.Contains ("let canConvert", StringComparison.Ordinal)
                    && mlText.Contains ("let projectPerm", StringComparison.Ordinal)) then
                failures.Add ($"{mlPath} is missing extracted AccessLattice definitions.")
            else
                let extractByteList (tableName: string) : string =
                    let m = Regex.Match (fsText, $"let {tableName} : byte\\[\\] = \\[\\|([\\s\\S]*?)\\|\\]")

                    if not m.Success then
                        ""
                    else
                        let vals = ResizeArray<string>()

                        for bm in Regex.Matches (m.Groups[1].Value, @"\d+uy") do
                            vals.Add bm.Value

                        String.Join (",", vals)

                let canConvVals = extractByteList "accessCanConvertTable"
                let expectedCanConv = "1uy,0uy,0uy,0uy,1uy,1uy,0uy,0uy,1uy,0uy,1uy,0uy,1uy,1uy,1uy,1uy"

                if canConvVals <> expectedCanConv then
                    failures.Add ($"{fsPath}: accessCanConvertTable drifted from AccessLattice.canConvert (got [{canConvVals}], expected [{expectedCanConv}]).")

                let projVals = extractByteList "accessProjectPermTable"
                let expectedProj = "0uy,0uy,0uy,0uy,0uy,1uy,0uy,1uy,0uy,0uy,2uy,2uy,0uy,1uy,2uy,3uy"

                if projVals <> expectedProj then
                    failures.Add ($"{fsPath}: accessProjectPermTable drifted from AccessLattice.projectPerm (got [{projVals}], expected [{expectedProj}]).")

                let tagMapVals = extractByteList "boundaryAccessToMaskTable"
                let expectedTagMap = "1uy,2uy,3uy"

                if tagMapVals <> expectedTagMap then
                    failures.Add ($"{fsPath}: boundaryAccessToMaskTable drifted from WorkspaceBridge.boundaryAccessToMask (got [{tagMapVals}], expected [{expectedTagMap}]).")

                writeLine ($"  [drift OK] {Path.GetFileName fsPath} matches extracted {Path.GetFileName mlPath} (AccessLattice 2-bit QF_BV)")

        | other ->
            failures.Add ($"Unknown extractedTables check kind '{other}'. Supported: farscape-boundary, clef-arena-plan, access-lattice.")

let private executeDriftChecks (repoRoot: string) (dc: DriftChecksDef) (writeLine: string -> unit) : Result<unit, string> =
    let failures = ResizeArray<string>()

    for rf in dc.RequiredFiles do
        let abs = resolvePath repoRoot rf

        if not (File.Exists abs) then
            failures.Add ($"Required extracted file missing: {abs}")
        elif (FileInfo abs).Length = 0L then
            failures.Add ($"Required extracted file is empty: {abs}")

    for fp in dc.FileParity do
        let lPath = resolvePath repoRoot fp.Left
        let rPath = resolvePath repoRoot fp.Right

        if not (File.Exists lPath) then
            failures.Add ($"File parity left missing ({fp.Label}): {lPath}")
        elif not (File.Exists rPath) then
            failures.Add ($"File parity right missing ({fp.Label}): {rPath}")
        else
            let hL = sha256HexOfFile lPath
            let hR = sha256HexOfFile rPath

            if hL <> hR then
                failures.Add ($"File parity drift for {fp.Label}: {lPath} ({hL.Substring(0, 12)}) <> {rPath} ({hR.Substring(0, 12)})")
            else
                writeLine ($"  [drift OK] {fp.Label} SHA-256 parity ({hL.Substring(0, 12)})")

    for et in dc.ExtractedTables do
        verifyExtractedTable repoRoot et failures writeLine

    let mutable mirroredChecked = 0

    let checkMirrorPair (mirrorPath: string) (canonPath: string) =
        let mAbs = resolvePath repoRoot mirrorPath
        let cAbs = resolvePath repoRoot canonPath

        if not (File.Exists cAbs) then
            failures.Add ($"Canonical ClefSpec theory missing: {cAbs}")
        elif File.Exists mAbs then
            mirroredChecked <- mirroredChecked + 1
            let mNorm = normalizeTheoryForMirrorComparison (File.ReadAllText mAbs)
            let cNorm = normalizeTheoryForMirrorComparison (File.ReadAllText cAbs)

            if mNorm <> cNorm then
                failures.Add ($"Un-transposed theory drift between mirror '{mAbs}' and canonical '{cAbs}'. Transpose into ClefSpec first.")

    for tm in dc.TheoryMirrors do
        checkMirrorPair tm.Mirror tm.Canonical

    for tmd in dc.TheoryMirrorDirs do
        let mDir = resolvePath repoRoot tmd.MirrorDir
        let cRoot = resolvePath repoRoot tmd.CanonicalRoot

        if Directory.Exists mDir then
            let exclSet = HashSet<string>(tmd.Exclude, StringComparer.OrdinalIgnoreCase)
            let ovMap = Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)

            for (k, v) in tmd.Overrides do
                ovMap[k] <- v

            for f in Directory.GetFiles (mDir, "*.v", SearchOption.TopDirectoryOnly) do
                let stem = Path.GetFileNameWithoutExtension f

                if not (exclSet.Contains stem) then
                    let mutable relCanon = ""

                    let targetCanon =
                        if ovMap.TryGetValue (stem, &relCanon) then
                            Path.Combine (cRoot, relCanon)
                        else
                            Path.Combine (cRoot, "Parsing", Path.GetFileName f)

                    checkMirrorPair f targetCanon

    writeLine ($"  [drift OK] {mirroredChecked} mirrored .v proof file(s) match canonical ClefSpec theories (0 drift)")

    for sh in dc.SourceHygiene do
        let extSet = HashSet<string>(sh.Extensions, StringComparer.OrdinalIgnoreCase)
        let compiledRules =
            sh.Rules
            |> Array.map (fun r ->
                let opts = if r.IgnoreCase then RegexOptions.IgnoreCase ||| RegexOptions.Compiled else RegexOptions.Compiled
                r, Regex (r.Pattern, opts))

        let mutable filesScanned = 0
        let mutable ruleHits = 0

        for root in sh.Roots do
            let absRoot = resolvePath repoRoot root

            if not (Directory.Exists absRoot) then
                failures.Add ($"Source hygiene root missing: {absRoot}")
            else
                for file in Directory.EnumerateFiles (absRoot, "*", SearchOption.AllDirectories) do
                    let normPath = file.Replace('\\', '/')

                    if not (normPath.Contains ("/bin/", StringComparison.OrdinalIgnoreCase)
                            || normPath.Contains ("/obj/", StringComparison.OrdinalIgnoreCase)
                            || normPath.Contains ("/.git/", StringComparison.OrdinalIgnoreCase)) then
                        let ext = Path.GetExtension file

                        if extSet.Count = 0 || extSet.Contains ext then
                            filesScanned <- filesScanned + 1
                            let lines = File.ReadAllLines file

                            for li = 0 to lines.Length - 1 do
                                let rawLine = lines[li]

                                for (rule, rx) in compiledRules do
                                    let targetLine =
                                        if rule.StripLineComments then
                                            let cIdx = rawLine.IndexOf ("//", StringComparison.Ordinal)
                                            if cIdx >= 0 then rawLine.Substring (0, cIdx) else rawLine
                                        else
                                            rawLine

                                    if rx.IsMatch targetLine then
                                        ruleHits <- ruleHits + 1

                                        if ruleHits <= 20 then
                                            let preview = if rawLine.Length > 100 then rawLine.Substring (0, 100) else rawLine
                                            failures.Add ($"[source-hygiene:{rule.Name}] {normPath}:{li + 1}: {preview.Trim()}")

        if ruleHits = 0 then
            writeLine ($"  [drift OK] Source hygiene: {compiledRules.Length} zero-hit rule(s) across {filesScanned} source file(s)")

    if failures.Count > 0 then
        Error (String.Join ("\n", failures))
    else
        Ok ()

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
            let driftRes =
                match runner.DriftChecks with
                | None -> Ok ()
                | Some dc -> executeDriftChecks repoRoot dc writeLine

            match driftRes with
            | Error err -> return Error ($"Runner '{runner.Name}' drift gate FAILED:\n{err}")
            | Ok () ->
                match runner.Command with
                | None ->
                    sw.Stop ()
                    writeLine ($"[runner:{runner.Name}] PASS ({sw.ElapsedMilliseconds} ms)")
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
