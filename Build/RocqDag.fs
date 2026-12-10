module ClefSpec.Build.RocqDag

open System
open System.Collections.Concurrent
open System.Collections.Generic
open System.Diagnostics
open System.IO
open System.Security.Cryptography
open System.Text
open System.Threading
open System.Threading.Tasks
open Ranvier.Build
open Ranvier.Dag
open Ranvier.Dag.EngineAndSessionExtensions

[<Literal>]
let LogicalRoot = "ClefSpec"

type Toolchain =
    {
        BinDir: string
        RocqRoot: string option
        CoqcPath: string
        CoqdepPath: string
        RocqchkPath: string
        DpdusagePath: string option
        CoqcDigest: string
        RocqchkDigest: string
        CompileFlags: string list
        CheckerFlags: string list
        ExtraEnv: (string * string) list
    }

type TheoryModule =
    {
        /// Logical module name without the ClefSpec prefix, e.g. "AccessLattice" or "Sub.Foo".
        LogicalName: string
        /// Fully qualified Rocq module name, e.g. "ClefSpec.AccessLattice".
        QualifiedName: string
        /// Relative path from repo root using '/', e.g. "theories/AccessLattice.v".
        RelSourcePath: string
        /// Absolute path to the .v file.
        AbsSourcePath: string
        /// Direct upstream logical module names inside ClefSpec.
        DirectDeps: string[]
    }

[<Struct>]
type StepResult =
    {
        ModuleName: string
        ArtifactDigest: string
        CacheHit: bool
        Assumptions: string[]
    }

type private ExecOutput =
    {
        ExitCode: int
        StdOut: string
        StdErr: string
    }

let private utf8NoBom = UTF8Encoding (false)

let private sha256HexOfBytes (bytes: byte[]) : string =
    let hash = SHA256.HashData bytes
    Convert.ToHexString hash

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

    let hash = SHA256.HashData stream
    Convert.ToHexString hash

let private sha256HexOfStrings (parts: string seq) : string =
    use ms = new MemoryStream ()

    for p in parts do
        let b = utf8NoBom.GetBytes p
        ms.Write (b, 0, b.Length)
        ms.WriteByte 0uy

    sha256HexOfBytes (ms.ToArray ())

let private runProcessAsync
    (exePath: string)
    (args: string list)
    (workDir: string)
    (tc: Toolchain)
    (ct: CancellationToken)
    : Task<ExecOutput> =
    task {
        let psi = ProcessStartInfo ()
        psi.FileName <- exePath
        psi.WorkingDirectory <- workDir
        psi.UseShellExecute <- false
        psi.RedirectStandardOutput <- true
        psi.RedirectStandardError <- true
        psi.CreateNoWindow <- true

        for a in args do
            psi.ArgumentList.Add a

        let existingPath = Environment.GetEnvironmentVariable "PATH"
        let sep = if OperatingSystem.IsWindows () then ";" else ":"

        let newPath =
            if String.IsNullOrEmpty existingPath then
                tc.BinDir
            else
                tc.BinDir + sep + existingPath

        psi.Environment["PATH"] <- newPath

        for (k, v) in tc.ExtraEnv do
            psi.Environment[k] <- v

        use proc = new Process ()
        proc.StartInfo <- psi

        if not (proc.Start ()) then
            return { ExitCode = -1; StdOut = ""; StdErr = $"Failed to start process: {exePath}" }
        else
            let outTask = proc.StandardOutput.ReadToEndAsync ct
            let errTask = proc.StandardError.ReadToEndAsync ct
            do! proc.WaitForExitAsync ct
            let! stdout = outTask
            let! stderr = errTask
            return { ExitCode = proc.ExitCode; StdOut = stdout; StdErr = stderr }
    }

let private exeName (stem: string) : string =
    if OperatingSystem.IsWindows () then stem + ".exe" else stem

let private loadProjectFlags (repoRoot: string) : string list * string list =
    let coqProj = Path.Combine (repoRoot, "theories", "_CoqProject")
    let compileFlags = ResizeArray<string>()
    let checkerFlags = ResizeArray<string>()
    let mutable hasMapping = false

    if File.Exists coqProj then
        for raw in File.ReadAllLines coqProj do
            let line = raw.Trim ()

            if line.Length > 0 && not (line.StartsWith ("#", StringComparison.Ordinal)) then
                let toks = line.Split ([| ' '; '\t' |], StringSplitOptions.RemoveEmptyEntries)

                if toks.Length >= 3 && (toks[0] = "-Q" || toks[0] = "-R") then
                    hasMapping <- true
                    compileFlags.Add toks[0]
                    compileFlags.Add toks[1]
                    compileFlags.Add toks[2]
                    checkerFlags.Add toks[0]
                    checkerFlags.Add toks[1]
                    checkerFlags.Add toks[2]
                elif toks.Length >= 2 && toks[0] = "-arg" then
                    for i = 1 to toks.Length - 1 do
                        let f = toks[i]
                        compileFlags.Add f

                        if f = "-impredicative-set" || f = "-indices-matter" then
                            checkerFlags.Add f

    if not hasMapping then
        compileFlags.AddRange [| "-Q"; "theories"; LogicalRoot |]
        checkerFlags.AddRange [| "-Q"; "theories"; LogicalRoot |]

    List.ofSeq compileFlags, List.ofSeq checkerFlags

let private buildRelocatedEnv (repoRoot: string) (binDir: string) : string option * (string * string) list =
    let parent = Directory.GetParent binDir

    if isNull parent then
        None, []
    else
        let rootDir = parent.FullName
        let libDir = Path.Combine (rootDir, "lib")
        let coqLibDir = Path.Combine (libDir, "coq")
        let rocqRuntimeDir = Path.Combine (libDir, "rocq-runtime")

        if not (Directory.Exists libDir && Directory.Exists coqLibDir) then
            None, []
        else
            let env = ResizeArray<string * string>()
            env.Add ("OCAMLPATH", libDir)
            env.Add ("ROCQLIB", coqLibDir)

            if Directory.Exists rocqRuntimeDir then
                env.Add ("ROCQRUNTIMELIB", rocqRuntimeDir)

            let cacheDir = Path.Combine (repoRoot, ".artifacts", "rocq-cache")
            Directory.CreateDirectory cacheDir |> ignore
            let confPath = Path.Combine (cacheDir, "findlib.conf")
            let escapedLib = libDir.Replace("\\", "\\\\")

            let confText =
                String.Join (
                    "\n",
                    [|
                        $"destdir=\"{escapedLib}\""
                        $"path=\"{escapedLib}\""
                        "ocamlc=\"ocamlc.opt\""
                        "ocamlopt=\"ocamlopt.opt\""
                        "ocamldep=\"ocamldep.opt\""
                        "ocamldoc=\"ocamldoc.opt\""
                    |]
                )
                + "\n"

            if not (File.Exists confPath) || File.ReadAllText confPath <> confText then
                File.WriteAllText (confPath, confText, utf8NoBom)

            env.Add ("OCAMLFIND_CONF", confPath)
            Some rootDir, List.ofSeq env

let private tryResolveInDir (repoRoot: string) (dir: string) : Toolchain option =
    if String.IsNullOrWhiteSpace dir || not (Directory.Exists dir) then
        None
    else
        let coqc = Path.Combine (dir, exeName "coqc")
        let coqdep = Path.Combine (dir, exeName "coqdep")
        let rocqchk = Path.Combine (dir, exeName "rocqchk")
        let coqchkFallback = Path.Combine (dir, exeName "coqchk")

        let checker =
            if File.Exists rocqchk then Some rocqchk
            elif File.Exists coqchkFallback then Some coqchkFallback
            else None

        match checker with
        | Some chk when File.Exists coqc && File.Exists coqdep ->
            let fullBin = Path.GetFullPath dir
            let dpd = Path.Combine (fullBin, exeName "dpdusage")
            let rocqRoot, extraEnv = buildRelocatedEnv repoRoot fullBin
            let compileFlags, checkerFlags = loadProjectFlags repoRoot

            Some
                {
                    BinDir = fullBin
                    RocqRoot = rocqRoot
                    CoqcPath = Path.GetFullPath coqc
                    CoqdepPath = Path.GetFullPath coqdep
                    RocqchkPath = Path.GetFullPath chk
                    DpdusagePath = if File.Exists dpd then Some (Path.GetFullPath dpd) else None
                    CoqcDigest = sha256HexOfFile coqc
                    RocqchkDigest = sha256HexOfFile chk
                    CompileFlags = compileFlags
                    CheckerFlags = checkerFlags
                    ExtraEnv = extraEnv
                }
        | _ -> None

let discoverToolchain (repoRoot: string) : Result<Toolchain, string> =
    let candidates = ResizeArray<string>()
    let envOverride = Environment.GetEnvironmentVariable "CLEF_ROCQ_BIN"

    if not (String.IsNullOrWhiteSpace envOverride) then
        candidates.Add envOverride

    let localAppData = Environment.GetFolderPath Environment.SpecialFolder.LocalApplicationData

    if not (String.IsNullOrWhiteSpace localAppData) then
        let toolchainsDir = Path.Combine (localAppData, "Composer", "toolchains")

        if Directory.Exists toolchainsDir then
            let rocqDirs =
                Directory.GetDirectories (toolchainsDir, "rocq-*")
                |> Array.sortWith (fun a b -> StringComparer.OrdinalIgnoreCase.Compare (b, a))

            for rd in rocqDirs do
                candidates.Add (Path.Combine (rd, "bin"))

    let pathEnv = Environment.GetEnvironmentVariable "PATH"

    if not (String.IsNullOrWhiteSpace pathEnv) then
        let sep = if OperatingSystem.IsWindows () then ';' else ':'

        for entry in pathEnv.Split (sep, StringSplitOptions.RemoveEmptyEntries) do
            candidates.Add (entry.Trim ())

    let mutable found: Toolchain option = None

    for c in candidates do
        if found.IsNone then
            found <- tryResolveInDir repoRoot c

    match found with
    | Some tc -> Ok tc
    | None ->
        Error
            "Could not locate a Rocq toolchain (coqc, coqdep, rocqchk). Set CLEF_ROCQ_BIN or install rocq-* under %LOCALAPPDATA%\\Composer\\toolchains\\."

let private logicalNameOfFile (theoriesDir: string) (absFile: string) : string =
    let rel = (Path.GetRelativePath (theoriesDir, absFile)).Replace('\\', '/')
    let withoutExt = if rel.EndsWith (".v", StringComparison.OrdinalIgnoreCase) then rel.Substring (0, rel.Length - 2) else rel
    withoutExt.Replace('/', '.')

let private parseCoqdepDependencies
    (repoRoot: string)
    (theoriesDir: string)
    (coqdepOut: string)
    (knownByRelNoExt: Dictionary<string, string>)
    : Dictionary<string, string[]> =
    let result = Dictionary<string, string[]>(StringComparer.Ordinal)
    let lines = coqdepOut.Replace("\r\n", "\n").Split('\n')

    for rawLine in lines do
        let line = rawLine.Trim ()
        let colonIdx = line.IndexOf ':'

        if colonIdx > 0 then
            let lhs = line.Substring (0, colonIdx)
            let rhs = line.Substring (colonIdx + 1)
            let lhsTokens = lhs.Split ([| ' '; '\t' |], StringSplitOptions.RemoveEmptyEntries)
            let targetVo = lhsTokens |> Array.tryFind (fun t -> t.EndsWith (".vo", StringComparison.OrdinalIgnoreCase))

            match targetVo with
            | Some voTok ->
                let normTarget = voTok.Replace('\\', '/')
                let stem = normTarget.Substring (0, normTarget.Length - 3)
                let mutable targetMod = ""

                if knownByRelNoExt.TryGetValue (stem, &targetMod) then
                    let deps = ResizeArray<string>()
                    let seen = HashSet<string>(StringComparer.Ordinal)

                    for tok in rhs.Split ([| ' '; '\t' |], StringSplitOptions.RemoveEmptyEntries) do
                        let norm = tok.Replace('\\', '/')

                        if norm.EndsWith (".vo", StringComparison.OrdinalIgnoreCase) then
                            let depStem = norm.Substring (0, norm.Length - 3)
                            let mutable depMod = ""

                            if knownByRelNoExt.TryGetValue (depStem, &depMod) && depMod <> targetMod && seen.Add depMod then
                                deps.Add depMod

                    deps.Sort StringComparer.Ordinal
                    result[targetMod] <- deps.ToArray ()
            | None -> ()

    ignore repoRoot
    ignore theoriesDir
    result

let private sortStrings (arr: string[]) : string[] =
    Array.sortWith (fun a b -> StringComparer.Ordinal.Compare (a, b)) arr

/// Computes a fast fingerprint of every .v file's path + Require/Import/Export header lines
/// so hot in-memory sessions skip spawning coqdep when only proof bodies or non-import lines changed.
let private computeImportTopologyKey (repoRoot: string) (tc: Toolchain) (files: string[]) : string =
    let parts = ResizeArray<string>()
    parts.Add "topo-v1"

    for f in tc.CompileFlags do
        parts.Add f

    for absFile in files do
        let rel = (Path.GetRelativePath (repoRoot, absFile)).Replace('\\', '/')
        parts.Add ("FILE:" + rel)

        for rawLine in File.ReadLines absFile do
            let trimmed = rawLine.Trim ()

            if trimmed.Contains ("Require", StringComparison.Ordinal) then
                parts.Add trimmed

    sha256HexOfStrings parts

/// Parses `From ClefSpec... Require ...` imports from an external extraction `.v` script.
let parseScriptClefSpecDeps (scriptPath: string) : string[] =
    let deps = ResizeArray<string>()
    let seen = HashSet<string>(StringComparer.Ordinal)

    if File.Exists scriptPath then
        let text = File.ReadAllText scriptPath
        let normalized = text.Replace("\r\n", "\n").Replace("\n", " ")
        let statements = normalized.Split('.', StringSplitOptions.RemoveEmptyEntries)

        for rawStmt in statements do
            let stmt = rawStmt.Trim ()

            if stmt.StartsWith ("From " + LogicalRoot, StringComparison.Ordinal) then
                let reqIdx = stmt.IndexOf ("Require", StringComparison.Ordinal)

                if reqIdx > 0 then
                    let prefix = stmt.Substring("From ".Length, reqIdx - "From ".Length).Trim ()
                    let subPrefix =
                        if prefix = LogicalRoot then ""
                        elif prefix.StartsWith (LogicalRoot + ".", StringComparison.Ordinal) then prefix.Substring(LogicalRoot.Length + 1) + "."
                        else ""

                    let afterReq = stmt.Substring(reqIdx + "Require".Length).Trim ()
                    let body =
                        if afterReq.StartsWith ("Import ", StringComparison.Ordinal) then afterReq.Substring("Import ".Length).Trim ()
                        elif afterReq.StartsWith ("Export ", StringComparison.Ordinal) then afterReq.Substring("Export ".Length).Trim ()
                        else afterReq

                    for tok in body.Split([| ' '; '\t' |], StringSplitOptions.RemoveEmptyEntries) do
                        let fullLogical = subPrefix + tok

                        if seen.Add fullLogical then
                            deps.Add fullLogical

    deps.Sort StringComparer.Ordinal
    deps.ToArray ()

let private absolutizeCompileFlags (repoRoot: string) (flags: string list) : string list =
    let rec loop acc rem =
        match rem with
        | flag :: dir :: logical :: rest when flag = "-Q" || flag = "-R" ->
            let absDir =
                if Path.IsPathRooted dir then dir
                else Path.GetFullPath (Path.Combine (repoRoot, dir))
            loop (logical :: absDir :: flag :: acc) rest
        | x :: rest -> loop (x :: acc) rest
        | [] -> List.rev acc

    loop [] flags

let discoverModulesAsync (repoRoot: string) (tc: Toolchain) (ct: CancellationToken) : Task<Result<Dictionary<string, TheoryModule>, string>> =
    task {
        let theoriesDir = Path.Combine (repoRoot, "theories")

        if not (Directory.Exists theoriesDir) then
            return Error ($"Theories directory not found: {theoriesDir}")
        else
            let files =
                Directory.GetFiles (theoriesDir, "*.v", SearchOption.AllDirectories)
                |> sortStrings

            if files.Length = 0 then
                return Ok (Dictionary<string, TheoryModule>(StringComparer.Ordinal))
            else
                let knownByRelNoExt = Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
                let relFiles = ResizeArray<string>()

                for f in files do
                    let rel = (Path.GetRelativePath (repoRoot, f)).Replace('\\', '/')
                    let logical = logicalNameOfFile theoriesDir f
                    let relNoExt = rel.Substring (0, rel.Length - 2)
                    knownByRelNoExt[relNoExt] <- logical
                    relFiles.Add rel

                let args = tc.CompileFlags @ List.ofSeq relFiles
                let! depRes = runProcessAsync tc.CoqdepPath args repoRoot tc ct

                if depRes.ExitCode <> 0 then
                    return Error ($"coqdep failed (exit {depRes.ExitCode}):\n{depRes.StdErr}\n{depRes.StdOut}")
                else
                    let depMap = parseCoqdepDependencies repoRoot theoriesDir depRes.StdOut knownByRelNoExt
                    let modules = Dictionary<string, TheoryModule>(StringComparer.Ordinal)

                    for f in files do
                        let rel = (Path.GetRelativePath (repoRoot, f)).Replace('\\', '/')
                        let logical = logicalNameOfFile theoriesDir f
                        let mutable deps: string[] = Array.empty

                        if not (depMap.TryGetValue (logical, &deps)) then
                            deps <- Array.empty

                        modules[logical] <-
                            {
                                LogicalName = logical
                                QualifiedName = LogicalRoot + "." + logical
                                RelSourcePath = rel
                                AbsSourcePath = f
                                DirectDeps = deps
                            }

                    return Ok modules
    }

let private artifactPath (m: TheoryModule) (ext: string) : string =
    let dir = Path.GetDirectoryName m.AbsSourcePath
    let stem = Path.GetFileNameWithoutExtension m.AbsSourcePath
    Path.Combine (dir, stem + ext)

let private cacheRoot (repoRoot: string) : string =
    Path.Combine (repoRoot, ".artifacts", "rocq-cache")

let private receiptPath (repoRoot: string) (bucket: string) (logicalName: string) : string =
    let dir = Path.Combine (cacheRoot repoRoot, bucket)
    Directory.CreateDirectory dir |> ignore
    Path.Combine (dir, logicalName.Replace('.', '_') + ".receipt")

let private tryReadReceipt (path: string) : (string * string * string[]) option =
    if not (File.Exists path) then
        None
    else
        try
            let lines = File.ReadAllLines path

            if lines.Length < 2 then
                None
            else
                let key = lines[0].Trim ()
                let digest = lines[1].Trim ()

                let assumptions =
                    if lines.Length <= 2 then
                        Array.empty
                    else
                        lines[2..]
                        |> Array.map (fun s -> s.Trim ())
                        |> Array.filter (fun s -> not (String.IsNullOrWhiteSpace s))

                Some (key, digest, assumptions)
        with _ ->
            None

let private writeReceipt (path: string) (key: string) (digest: string) (assumptions: string[]) : unit =
    let sb = StringBuilder ()
    sb.AppendLine key |> ignore
    sb.AppendLine digest |> ignore

    for a in assumptions do
        sb.AppendLine a |> ignore

    File.WriteAllText (path, sb.ToString (), utf8NoBom)

/// Parses `rocqchk -o` stdout/stderr to detect any non-closed assumptions (Axiom / Parameter / Admitted).
let private parseAssumptions (output: string) : string[] =
    let lines = output.Replace("\r\n", "\n").Split('\n')
    let found = ResizeArray<string>()
    let mutable inAxiomsBlock = false

    for raw in lines do
        let line = raw.Trim ()

        if line.StartsWith ("Axioms:", StringComparison.Ordinal) then
            inAxiomsBlock <- true
            let after = line.Substring("Axioms:".Length).Trim ()

            if after.Length > 0 && not (after.Equals ("<none>", StringComparison.OrdinalIgnoreCase)) then
                found.Add after
        elif inAxiomsBlock then
            if String.IsNullOrWhiteSpace line || line.StartsWith ("Checking ", StringComparison.Ordinal) || line.StartsWith ("Modules ", StringComparison.Ordinal) then
                inAxiomsBlock <- false
            elif not (line.Equals ("<none>", StringComparison.OrdinalIgnoreCase)) then
                found.Add line

    found.ToArray ()

let private stepResultHasher: IHasher<StepResult> =
    Hasher.ofFn (fun r ->
        let h1 = Hasher.string.Hash r.ModuleName
        let h2 = Hasher.string.Hash r.ArtifactDigest
        StructuralPrimitives.record2 h1 h2)

/// Stateful Ranvier.Dag incremental Rocq engine supporting:
/// - Two-phase `-vos` (content-firewall early cutoff) + `-vok` parallel checking
/// - Full `.vo` + incremental `rocqchk -norec -o` content-addressed trust gate
[<Sealed>]
type IncrementalRocqEngine(repoRoot: string, tc: Toolchain) =
    let engine = new Engine ()
    let builder = SnapshotBuilder ()
    let mutable currentModules = Dictionary<string, TheoryModule>(StringComparer.Ordinal)
    let mutable lastTopologyKey = ""
    let statDigestCache = ConcurrentDictionary<string, int64 * int64 * string>(StringComparer.OrdinalIgnoreCase)
    let mutable bypassDiskCache = false
    let mutable logLine: string -> unit = ignore
    let inputKeys = ConcurrentDictionary<string, SnapshotInput<string>>(StringComparer.Ordinal)

    let cachedFileDigest (absPath: string) : string =
        let fi = FileInfo absPath
        let len = fi.Length
        let ticks = fi.LastWriteTimeUtc.Ticks

        match statDigestCache.TryGetValue absPath with
        | true, (prevLen, prevTicks, prevDigest) when prevLen = len && prevTicks = ticks -> prevDigest
        | _ ->
            let digest = sha256HexOfFile absPath
            statDigestCache[absPath] <- (len, ticks, digest)
            digest

    let getSourceInput (logicalName: string) : SnapshotInput<string> =
        inputKeys.GetOrAdd (
            logicalName,
            fun name -> SnapshotInput<string>(Input<string>("src:" + name, InputDurability.Low), Hasher.string)
        )

    let getModule (logicalName: string) : TheoryModule =
        let mutable m = Unchecked.defaultof<TheoryModule>

        if not (currentModules.TryGetValue (logicalName, &m)) then
            failwith ($"Unknown Rocq theory module '{logicalName}'.")

        m

    // 1) Content-firewall rule for `-vos` (interface/statement compilation).
    //    Hashes the `.vos` file bytes so edits to opaque `Qed` proof bodies that
    //    leave `.vos` unchanged cut off ALL downstream invalidation!
    let mutable vosRuleRef: Rule<string, StepResult> = Unchecked.defaultof<_>

    let vosRule: Rule<string, StepResult> =
        Rule.firewall "rocq.vos" (Retention.Count 512) Hasher.string stepResultHasher (fun logicalName ->
            dag {
                let m = getModule logicalName
                let! srcDigest = inputValue (getSourceInput logicalName).Key
                let! upstream = Computed.traverseArrayParallel (fun dep -> demandValue vosRuleRef dep) m.DirectDeps

                let upstreamParts =
                    upstream
                    |> Array.sortBy (fun u -> u.ModuleName)
                    |> Array.map (fun u -> u.ModuleName + "=" + u.ArtifactDigest)

                let cacheKey =
                    sha256HexOfStrings (
                        seq {
                            yield "vos-v1"
                            yield tc.CoqcDigest
                            yield! tc.CompileFlags
                            yield m.RelSourcePath
                            yield srcDigest
                            yield! upstreamParts
                        }
                    )

                let vosFile = artifactPath m ".vos"
                let rPath = receiptPath repoRoot "vos" logicalName

                let hit =
                    if bypassDiskCache || not (File.Exists vosFile) then
                        None
                    else
                        match tryReadReceipt rPath with
                        | Some (k, digest, _) when k = cacheKey && sha256HexOfFile vosFile = digest ->
                            Some { ModuleName = logicalName; ArtifactDigest = digest; CacheHit = true; Assumptions = Array.empty }
                        | _ -> None

                match hit with
                | Some cached ->
                    logLine ($"  [vos CACHED] {m.QualifiedName}")
                    return cached
                | None ->
                    let! res =
                        Computed.ofTask (fun ct ->
                            task {
                                let args = [ "-vos" ] @ tc.CompileFlags @ [ m.RelSourcePath ]
                                let! exec = runProcessAsync tc.CoqcPath args repoRoot tc ct

                                if exec.ExitCode <> 0 then
                                    return failwith ($"coqc -vos failed for {m.RelSourcePath}:\n{exec.StdErr}\n{exec.StdOut}")
                                else
                                    let digest = sha256HexOfFile vosFile
                                    writeReceipt rPath cacheKey digest Array.empty
                                    logLine ($"  [vos BUILT ] {m.QualifiedName}")
                                    return { ModuleName = logicalName; ArtifactDigest = digest; CacheHit = false; Assumptions = Array.empty }
                            })

                    return res
            })

    do vosRuleRef <- vosRule

    // 2) Derived rule for `-vok` (parallel opaque proof-body checking against `.vos`).
    let vokRule: Rule<string, StepResult> =
        Rule.derived "rocq.vok" (Retention.Count 512) Hasher.string (fun logicalName ->
            dag {
                let m = getModule logicalName
                let! srcDigest = inputValue (getSourceInput logicalName).Key
                let! ownVos = demandValue vosRule logicalName
                let! upstream = Computed.traverseArrayParallel (fun dep -> demandValue vosRule dep) m.DirectDeps

                let upstreamParts =
                    upstream
                    |> Array.sortBy (fun u -> u.ModuleName)
                    |> Array.map (fun u -> u.ModuleName + "=" + u.ArtifactDigest)

                let cacheKey =
                    sha256HexOfStrings (
                        seq {
                            yield "vok-v1"
                            yield tc.CoqcDigest
                            yield! tc.CompileFlags
                            yield m.RelSourcePath
                            yield srcDigest
                            yield ownVos.ArtifactDigest
                            yield! upstreamParts
                        }
                    )

                let vokFile = artifactPath m ".vok"
                let rPath = receiptPath repoRoot "vok" logicalName

                let hit =
                    if bypassDiskCache || not (File.Exists vokFile) then
                        None
                    else
                        match tryReadReceipt rPath with
                        | Some (k, digest, _) when k = cacheKey ->
                            Some { ModuleName = logicalName; ArtifactDigest = digest; CacheHit = true; Assumptions = Array.empty }
                        | _ -> None

                match hit with
                | Some cached ->
                    logLine ($"  [vok CACHED] {m.QualifiedName}")
                    return cached
                | None ->
                    let! res =
                        Computed.ofTask (fun ct ->
                            task {
                                let args = [ "-vok" ] @ tc.CompileFlags @ [ m.RelSourcePath ]
                                let! exec = runProcessAsync tc.CoqcPath args repoRoot tc ct

                                if exec.ExitCode <> 0 then
                                    return failwith ($"coqc -vok failed for {m.RelSourcePath}:\n{exec.StdErr}\n{exec.StdOut}")
                                else
                                    writeReceipt rPath cacheKey cacheKey Array.empty
                                    logLine ($"  [vok PASSED] {m.QualifiedName}")
                                    return { ModuleName = logicalName; ArtifactDigest = cacheKey; CacheHit = false; Assumptions = Array.empty }
                            })

                    return res
            })

    // 3) Full `.vo` + incremental `rocqchk -norec -o` content-addressed verified proof gate.
    //    Zero-ms cache hit whenever source, upstream `.vo` digests, flags, and rocqchk binary are unchanged.
    let mutable verifyRuleRef: Rule<string, StepResult> = Unchecked.defaultof<_>

    let verifyRule: Rule<string, StepResult> =
        Rule.firewall "rocq.verify" (Retention.Count 512) Hasher.string stepResultHasher (fun logicalName ->
            dag {
                let m = getModule logicalName
                let! srcDigest = inputValue (getSourceInput logicalName).Key
                let! upstream = Computed.traverseArrayParallel (fun dep -> demandValue verifyRuleRef dep) m.DirectDeps

                let upstreamParts =
                    upstream
                    |> Array.sortBy (fun u -> u.ModuleName)
                    |> Array.map (fun u -> u.ModuleName + "=" + u.ArtifactDigest)

                let cacheKey =
                    sha256HexOfStrings (
                        seq {
                            yield "verify-v1"
                            yield tc.CoqcDigest
                            yield tc.RocqchkDigest
                            yield! tc.CompileFlags
                            yield! tc.CheckerFlags
                            yield m.RelSourcePath
                            yield srcDigest
                            yield! upstreamParts
                        }
                    )

                let voFile = artifactPath m ".vo"
                let rPath = receiptPath repoRoot "verified" logicalName

                let hit =
                    if bypassDiskCache || not (File.Exists voFile) then
                        None
                    else
                        match tryReadReceipt rPath with
                        | Some (k, voDigest, assumptions) when k = cacheKey && sha256HexOfFile voFile = voDigest && assumptions.Length = 0 ->
                            Some { ModuleName = logicalName; ArtifactDigest = voDigest; CacheHit = true; Assumptions = assumptions }
                        | _ -> None

                match hit with
                | Some cached ->
                    logLine ($"  [rocqchk CACHED] {m.QualifiedName} (0 axioms)")
                    return cached
                | None ->
                    let! res =
                        Computed.ofTask (fun ct ->
                            task {
                                let compileArgs = tc.CompileFlags @ [ m.RelSourcePath ]
                                let! compileExec = runProcessAsync tc.CoqcPath compileArgs repoRoot tc ct

                                if compileExec.ExitCode <> 0 then
                                    return failwith ($"coqc failed for {m.RelSourcePath}:\n{compileExec.StdErr}\n{compileExec.StdOut}")
                                else
                                    let voDigest = sha256HexOfFile voFile
                                    let chkArgs = tc.CheckerFlags @ [ "-norec"; m.QualifiedName; "-o"; "-silent" ]
                                    let! chkExec = runProcessAsync tc.RocqchkPath chkArgs repoRoot tc ct

                                    if chkExec.ExitCode <> 0 then
                                        return failwith ($"rocqchk -norec {m.QualifiedName} failed:\n{chkExec.StdErr}\n{chkExec.StdOut}")
                                    else
                                        let combined = chkExec.StdOut + "\n" + chkExec.StdErr
                                        let assumptions = parseAssumptions combined

                                        if assumptions.Length > 0 then
                                            let joined = String.Join ("; ", assumptions)
                                            return failwith ($"Axiom/Admitted gate failed for {m.QualifiedName}: {joined}")
                                        else
                                            writeReceipt rPath cacheKey voDigest assumptions
                                            logLine ($"  [rocqchk VERIFIED] {m.QualifiedName} (0 axioms, sha256={voDigest.Substring(0, 12)})")
                                            return { ModuleName = logicalName; ArtifactDigest = voDigest; CacheHit = false; Assumptions = assumptions }
                            })

                    return res
            })

    do verifyRuleRef <- verifyRule

    member _.VosRuns = engine.RunsOf vosRule
    member _.VokRuns = engine.RunsOf vokRule
    member _.VerifyRuns = engine.RunsOf verifyRule
    member _.Toolchain = tc

    member _.RefreshSnapshotAsync(noCache: bool, writeLine: string -> unit, ct: CancellationToken) : Task<Result<Snapshot * string[], string>> =
        task {
            bypassDiskCache <- noCache
            logLine <- writeLine
            let theoriesDir = Path.Combine (repoRoot, "theories")

            if not (Directory.Exists theoriesDir) then
                return Error ($"Theories directory not found: {theoriesDir}")
            else
                let files =
                    Directory.GetFiles (theoriesDir, "*.v", SearchOption.AllDirectories)
                    |> sortStrings

                let topoKey = computeImportTopologyKey repoRoot tc files
                let mutable discoveryErr: string option = None

                if currentModules.Count = 0 || topoKey <> lastTopologyKey || noCache then
                    let! discovered = discoverModulesAsync repoRoot tc ct

                    match discovered with
                    | Error err -> discoveryErr <- Some err
                    | Ok mods ->
                        currentModules <- mods
                        lastTopologyKey <- topoKey

                match discoveryErr with
                | Some err -> return Error err
                | None ->
                    let names =
                        currentModules.Keys
                        |> Seq.toArray
                        |> sortStrings

                    for name in names do
                        let m = currentModules[name]
                        let digest = if noCache then sha256HexOfFile m.AbsSourcePath else cachedFileDigest m.AbsSourcePath
                        builder.Set (getSourceInput name, digest)

                    return Ok (builder.ToSnapshot (), names)
        }

    member this.CheckModulesAsync(modules: string[], noCache: bool, writeLine: string -> unit, ct: CancellationToken) : Task<Result<StepResult[], string>> =
        task {
            let! snapRes = this.RefreshSnapshotAsync (noCache, writeLine, ct)

            match snapRes with
            | Error err -> return Error err
            | Ok (snap, allNames) ->
                let targets =
                    if modules.Length = 0 then
                        allNames
                    else
                        modules
                        |> Array.map (fun name ->
                            let n = name.Trim ()
                            if n.StartsWith (LogicalRoot + ".", StringComparison.Ordinal) then n.Substring (LogicalRoot.Length + 1) else n)
                        |> Array.filter (fun n -> not (String.IsNullOrWhiteSpace n))

                if targets.Length = 0 then
                    writeLine "[proofs check] No .v theory modules found under theories/."
                    return Ok Array.empty
                else
                    try
                        let session = engine.NewSession (snap, ct)
                        let! results = session.Run (Computed.traverseArrayParallel (fun n -> demandValue vokRule n) targets)
                        return Ok results
                    with ex ->
                        return Error ex.Message
        }

    member this.VerifyModulesAsync(modules: string[], noCache: bool, writeLine: string -> unit, ct: CancellationToken) : Task<Result<StepResult[], string>> =
        task {
            let! snapRes = this.RefreshSnapshotAsync (noCache, writeLine, ct)

            match snapRes with
            | Error err -> return Error err
            | Ok (snap, allNames) ->
                let targets =
                    if modules.Length = 0 then
                        allNames
                    else
                        modules
                        |> Array.map (fun name ->
                            let n = name.Trim ()
                            if n.StartsWith (LogicalRoot + ".", StringComparison.Ordinal) then n.Substring (LogicalRoot.Length + 1) else n)
                        |> Array.filter (fun n -> not (String.IsNullOrWhiteSpace n))

                if targets.Length = 0 then
                    writeLine "[proofs verify] No .v theory modules found under theories/."
                    return Ok Array.empty
                else
                    try
                        let session = engine.NewSession (snap, ct)
                        let! results = session.Run (Computed.traverseArrayParallel (fun n -> demandValue verifyRule n) targets)
                        return Ok results
                    with ex ->
                        return Error ex.Message
        }

    member this.CheckIncrementalAsync(targetModOpt: string option, noCache: bool, writeLine: string -> unit, ct: CancellationToken) : Task<Result<StepResult[], string>> =
        let mods =
            match targetModOpt with
            | Some name when not (String.IsNullOrWhiteSpace name) -> [| name |]
            | _ -> Array.empty

        this.CheckModulesAsync (mods, noCache, writeLine, ct)

    member this.VerifyIncrementalAsync(targetModOpt: string option, noCache: bool, writeLine: string -> unit, ct: CancellationToken) : Task<Result<StepResult[], string>> =
        let mods =
            match targetModOpt with
            | Some name when not (String.IsNullOrWhiteSpace name) -> [| name |]
            | _ -> Array.empty

        this.VerifyModulesAsync (mods, noCache, writeLine, ct)

    /// Verifies upstream ClefSpec modules via Ranvier.Dag and runs a Rocq extraction script
    /// with content-addressed receipt caching (zero direct rocq invocations outside Build).
    member this.ExtractScriptAsync
        (scriptPath: string, workDirOpt: string option, explicitModules: string[], expectedOutputs: string[], noCache: bool, writeLine: string -> unit, ct: CancellationToken)
        : Task<Result<string * bool, string>> =
        task {
            let absScript =
                if Path.IsPathRooted scriptPath then Path.GetFullPath scriptPath
                else Path.GetFullPath (Path.Combine (repoRoot, scriptPath))

            if not (File.Exists absScript) then
                return Error ($"Extraction script not found: {absScript}")
            else
                let parsedDeps = parseScriptClefSpecDeps absScript

                let allDeps =
                    Array.append explicitModules parsedDeps
                    |> Array.map (fun s ->
                        let t = s.Trim ()
                        if t.StartsWith (LogicalRoot + ".", StringComparison.Ordinal) then t.Substring (LogicalRoot.Length + 1) else t)
                    |> Array.filter (fun s -> not (String.IsNullOrWhiteSpace s))
                    |> Array.distinct
                    |> sortStrings

                let! verifyRes =
                    if allDeps.Length = 0 then
                        Task.FromResult (Ok Array.empty)
                    else
                        this.VerifyModulesAsync (allDeps, noCache, writeLine, ct)

                match verifyRes with
                | Error err -> return Error err
                | Ok depResults ->
                    let workDir =
                        match workDirOpt with
                        | Some wd when not (String.IsNullOrWhiteSpace wd) ->
                            if Path.IsPathRooted wd then Path.GetFullPath wd
                            else Path.GetFullPath (Path.Combine (repoRoot, wd))
                        | _ -> Path.GetDirectoryName absScript

                    Directory.CreateDirectory workDir |> ignore
                    let scriptDigest = sha256HexOfFile absScript
                    let absFlags = absolutizeCompileFlags repoRoot tc.CompileFlags

                    let depParts =
                        depResults
                        |> Array.sortBy (fun r -> r.ModuleName)
                        |> Array.map (fun r -> r.ModuleName + "=" + r.ArtifactDigest)

                    let cacheKey =
                        sha256HexOfStrings (
                            seq {
                                yield "extract-v1"
                                yield tc.CoqcDigest
                                yield! absFlags
                                yield absScript.ToLowerInvariant ()
                                yield workDir.ToLowerInvariant ()
                                yield scriptDigest
                                yield! depParts
                                yield! expectedOutputs
                            }
                        )

                    let receiptId = "ext_" + (sha256HexOfStrings [| absScript.ToLowerInvariant (); workDir.ToLowerInvariant () |]).Substring(0, 16)
                    let rPath = receiptPath repoRoot "extract" receiptId

                    let outputsMatch (expectedDigest: string) : bool =
                        if expectedOutputs.Length = 0 then
                            true
                        else
                            let outDigests = ResizeArray<string>()
                            let mutable allExist = true

                            for relOut in expectedOutputs do
                                let absOut =
                                    if Path.IsPathRooted relOut then relOut
                                    else Path.Combine (workDir, relOut)

                                if File.Exists absOut then
                                    outDigests.Add (relOut + "=" + sha256HexOfFile absOut)
                                else
                                    allExist <- false

                            allExist && sha256HexOfStrings outDigests = expectedDigest

                    let hit =
                        if noCache then
                            None
                        else
                            match tryReadReceipt rPath with
                            | Some (k, outDigest, _) when k = cacheKey && outputsMatch outDigest -> Some outDigest
                            | _ -> None

                    match hit with
                    | Some digest ->
                        writeLine ($"  [extract CACHED] {Path.GetFileName absScript} (sha256={digest.Substring(0, 12)})")
                        return Ok (digest, true)
                    | None ->
                        let args = absFlags @ [ absScript ]
                        let! exec = runProcessAsync tc.CoqcPath args workDir tc ct

                        if exec.ExitCode <> 0 then
                            return Error ($"coqc extraction failed for {absScript}:\n{exec.StdErr}\n{exec.StdOut}")
                        else
                            // Clean transient .vo/.glob/.aux created next to external extract scripts
                            let stem = Path.GetFileNameWithoutExtension absScript
                            let scriptDir = Path.GetDirectoryName absScript

                            for ext in [| ".vo"; ".vos"; ".vok"; ".glob"; ".aux" |] do
                                let p = Path.Combine (scriptDir, stem + ext)
                                if File.Exists p then
                                    try File.Delete p with _ -> ()

                            let auxDot = Path.Combine (scriptDir, "." + stem + ".aux")
                            if File.Exists auxDot then
                                try File.Delete auxDot with _ -> ()

                            let outDigests = ResizeArray<string>()
                            let mutable missingOutput: string option = None

                            for relOut in expectedOutputs do
                                let absOut =
                                    if Path.IsPathRooted relOut then relOut
                                    else Path.Combine (workDir, relOut)

                                if File.Exists absOut then
                                    outDigests.Add (relOut + "=" + sha256HexOfFile absOut)
                                else
                                    missingOutput <- Some absOut

                            match missingOutput with
                            | Some missing ->
                                return Error ($"Extraction succeeded but expected output was not produced: {missing}")
                            | None ->
                                let outDigest =
                                    if outDigests.Count = 0 then cacheKey
                                    else sha256HexOfStrings outDigests

                                writeReceipt rPath cacheKey outDigest Array.empty
                                writeLine ($"  [extract BUILT ] {Path.GetFileName absScript} -> {workDir} (sha256={outDigest.Substring(0, 12)})")
                                return Ok (outDigest, false)
        }

    interface IDisposable with
        member _.Dispose() = engine.Dispose ()

/// Process-wide hot IncrementalRocqEngine pool (kept alive across TUI actions & IPC requests).
let private engineGate = new SemaphoreSlim (1, 1)
let private sharedEngines = Dictionary<string, IncrementalRocqEngine>(StringComparer.OrdinalIgnoreCase)

let withSharedEngineAsync
    (repoRoot: string)
    (action: IncrementalRocqEngine -> Task<Result<'T, string>>)
    (ct: CancellationToken)
    : Task<Result<'T, string>> =
    task {
        do! engineGate.WaitAsync ct

        try
            let fullRoot = Path.GetFullPath repoRoot
            let mutable eng = Unchecked.defaultof<IncrementalRocqEngine>

            if sharedEngines.TryGetValue (fullRoot, &eng) then
                return! action eng
            else
                match discoverToolchain fullRoot with
                | Error err -> return Error err
                | Ok tc ->
                    let created = new IncrementalRocqEngine (fullRoot, tc)
                    sharedEngines[fullRoot] <- created
                    return! action created
        finally
            engineGate.Release () |> ignore
    }

let invalidateSharedEngines () : unit =
    engineGate.Wait ()

    try
        for KeyValue (_, eng) in sharedEngines do
            (eng :> IDisposable).Dispose ()

        sharedEngines.Clear ()
    finally
        engineGate.Release () |> ignore

let runCheckDirectAsync (repoRoot: string) (moduleOpt: string option) (noCache: bool) (writeLine: string -> unit) (ct: CancellationToken) : Task<Result<unit, string>> =
    withSharedEngineAsync
        repoRoot
        (fun rocqEngine ->
            task {
                writeLine ($"[proofs check] Rocq toolchain: {rocqEngine.Toolchain.BinDir}")
                let! res = rocqEngine.CheckIncrementalAsync (moduleOpt, noCache, writeLine, ct)

                match res with
                | Error err -> return Error err
                | Ok results ->
                    let cached = results |> Array.filter (fun r -> r.CacheHit) |> Array.length
                    let built = results.Length - cached
                    writeLine ($"[proofs check] PASS: {results.Length} module(s) checked ({built} built, {cached} cached; Ranvier.Dag vosRuns={rocqEngine.VosRuns}, vokRuns={rocqEngine.VokRuns})")
                    return Ok ()
            })
        ct

let runVerifyDirectAsync (repoRoot: string) (moduleOpt: string option) (noCache: bool) (writeLine: string -> unit) (ct: CancellationToken) : Task<Result<unit, string>> =
    withSharedEngineAsync
        repoRoot
        (fun rocqEngine ->
            task {
                writeLine ($"[proofs verify] Rocq toolchain: {rocqEngine.Toolchain.BinDir}")
                let! res = rocqEngine.VerifyIncrementalAsync (moduleOpt, noCache, writeLine, ct)

                match res with
                | Error err -> return Error err
                | Ok results ->
                    let cached = results |> Array.filter (fun r -> r.CacheHit) |> Array.length
                    let verified = results.Length - cached
                    writeLine ($"[proofs verify] PASS: {results.Length} module(s) kernel-verified with rocqchk -norec -o ({verified} freshly verified, {cached} cached receipts, 0 axioms)")
                    return Ok ()
            })
        ct

let runExtractDirectAsync
    (repoRoot: string)
    (scriptPath: string)
    (workDirOpt: string option)
    (moduleOpt: string option)
    (noCache: bool)
    (writeLine: string -> unit)
    (ct: CancellationToken)
    : Task<Result<unit, string>> =
    withSharedEngineAsync
        repoRoot
        (fun rocqEngine ->
            task {
                let explicitMods =
                    match moduleOpt with
                    | Some m when not (String.IsNullOrWhiteSpace m) -> [| m |]
                    | _ -> Array.empty

                let! res = rocqEngine.ExtractScriptAsync (scriptPath, workDirOpt, explicitMods, Array.empty, noCache, writeLine, ct)

                match res with
                | Error err -> return Error err
                | Ok (digest, cached) ->
                    let mode = if cached then "cached" else "freshly extracted"
                    writeLine ($"[proofs extract] PASS ({mode}, sha256={digest.Substring(0, 12)})")
                    return Ok ()
            })
        ct

let runCheck (repoRoot: string) (moduleOpt: string option) (noCache: bool) : Proc<unit> =
    proc {
        let! ctx = Proc.context
        let! res = Proc.ofTask (fun ct -> runCheckDirectAsync repoRoot moduleOpt noCache ctx.WriteLine ct)

        match res with
        | Error err -> return! Proc.fail err
        | Ok () -> return ()
    }

let runVerify (repoRoot: string) (moduleOpt: string option) (noCache: bool) : Proc<unit> =
    proc {
        let! ctx = Proc.context
        let! res = Proc.ofTask (fun ct -> runVerifyDirectAsync repoRoot moduleOpt noCache ctx.WriteLine ct)

        match res with
        | Error err -> return! Proc.fail err
        | Ok () -> return ()
    }

let runExtract (repoRoot: string) (scriptPath: string) (workDirOpt: string option) (moduleOpt: string option) (noCache: bool) : Proc<unit> =
    proc {
        let! ctx = Proc.context
        let! res = Proc.ofTask (fun ct -> runExtractDirectAsync repoRoot scriptPath workDirOpt moduleOpt noCache ctx.WriteLine ct)

        match res with
        | Error err -> return! Proc.fail err
        | Ok () -> return ()
    }

let runGraph (repoRoot: string) : Proc<unit> =
    proc {
        let! ctx = Proc.context

        match discoverToolchain repoRoot with
        | Error err -> return! Proc.fail err
        | Ok tc ->
            let! modRes = Proc.ofTask (fun ct -> discoverModulesAsync repoRoot tc ct)

            match modRes with
            | Error err -> return! Proc.fail err
            | Ok mods ->
                let names = mods.Keys |> Seq.toArray |> sortStrings
                ctx.WriteLine ($"[proofs graph] {names.Length} theory module(s) under {LogicalRoot}:")

                for name in names do
                    let m = mods[name]
                    let deps = if m.DirectDeps.Length = 0 then "(root)" else String.Join (", ", m.DirectDeps)
                    let rPath = receiptPath repoRoot "verified" name
                    let voFile = artifactPath m ".vo"
                    let status =
                        if File.Exists voFile && (tryReadReceipt rPath).IsSome then
                            "VERIFIED-RECEIPT"
                        else
                            "UNVERIFIED"
                    ctx.WriteLine ($"  {m.QualifiedName} <- [{deps}]  ({status})")
    }

let runAxioms (repoRoot: string) : Proc<unit> =
    proc {
        let! ctx = Proc.context
        do! runVerify repoRoot None false
        let verifiedDir = Path.Combine (cacheRoot repoRoot, "verified")

        if Directory.Exists verifiedDir then
            let receipts = Directory.GetFiles (verifiedDir, "*.receipt") |> sortStrings
            ctx.WriteLine ($"[proofs axioms] Verified receipts audited: {receipts.Length}")

            for r in receipts do
                let name = Path.GetFileNameWithoutExtension r

                match tryReadReceipt r with
                | Some (_, voDigest, assumptions) ->
                    let summary = if assumptions.Length = 0 then "Closed under the global context (0 axioms)" else String.Join (", ", assumptions)
                    ctx.WriteLine ($"  {LogicalRoot}.{name} ({voDigest.Substring(0, 12)}): {summary}")
                | None -> ()
    }

let runWatch (repoRoot: string) : Proc<unit> =
    proc {
        let! ctx = Proc.context

        match discoverToolchain repoRoot with
        | Error err -> return! Proc.fail err
        | Ok tc ->
            ctx.WriteLine ($"[proofs watch] Starting live Ranvier.Dag incremental Rocq engine ({tc.BinDir})...")
            ctx.WriteLine ("[proofs watch] Press Ctrl+C to stop.")
            use rocqEngine = new IncrementalRocqEngine (repoRoot, tc)

            let theoriesDir = Path.Combine (repoRoot, "theories")

            let snapshotHashes () : Dictionary<string, string> =
                let map = Dictionary<string, string>(StringComparer.Ordinal)

                if Directory.Exists theoriesDir then
                    for f in Directory.GetFiles (theoriesDir, "*.v", SearchOption.AllDirectories) do
                        map[f] <- sha256HexOfFile f

                map

            let hasChanged (prev: Dictionary<string, string>) (curr: Dictionary<string, string>) : bool =
                if prev.Count <> curr.Count then
                    true
                else
                    let mutable changed = false

                    for KeyValue (k, v) in curr do
                        let mutable pv = ""

                        if not (prev.TryGetValue (k, &pv)) || pv <> v then
                            changed <- true

                    changed

            let! () =
                Proc.ofTask (fun ct ->
                    task {
                        let mutable lastHashes = snapshotHashes ()
                        let! initial = rocqEngine.CheckIncrementalAsync (None, false, ctx.WriteLine, ct)

                        match initial with
                        | Ok results ->
                            ctx.WriteLine ($"[proofs watch] Initial check PASS ({results.Length} modules; vosRuns={rocqEngine.VosRuns}, vokRuns={rocqEngine.VokRuns})")
                        | Error e ->
                            ctx.WriteLine ($"[proofs watch] Initial check FAILED:\n{e}")

                        while not ct.IsCancellationRequested do
                            try
                                do! Task.Delay (500, ct)
                            with :? OperationCanceledException -> ()

                            if not ct.IsCancellationRequested then
                                let current = snapshotHashes ()

                                if hasChanged lastHashes current then
                                    lastHashes <- current
                                    ctx.WriteLine ("[proofs watch] Change detected -> running Ranvier.Dag incremental pass...")
                                    let prevVos = rocqEngine.VosRuns
                                    let prevVok = rocqEngine.VokRuns
                                    let! pass = rocqEngine.CheckIncrementalAsync (None, false, ctx.WriteLine, ct)

                                    match pass with
                                    | Ok results ->
                                        let dVos = rocqEngine.VosRuns - prevVos
                                        let dVok = rocqEngine.VokRuns - prevVok
                                        ctx.WriteLine ($"[proofs watch] PASS ({results.Length} modules; delta vosRuns={dVos}, vokRuns={dVok})")
                                    | Error e ->
                                        ctx.WriteLine ($"[proofs watch] FAILED:\n{e}")
                    })

            return ()
    }

let runClean (repoRoot: string) : Proc<unit> =
    proc {
        let! ctx = Proc.context
        invalidateSharedEngines ()
        let theoriesDir = Path.Combine (repoRoot, "theories")
        let mutable removed = 0

        if Directory.Exists theoriesDir then
            let exts = [| "*.vo"; "*.vos"; "*.vok"; "*.glob"; "*.aux"; ".*.aux" |]

            for pat in exts do
                for f in Directory.GetFiles (theoriesDir, pat, SearchOption.AllDirectories) do
                    File.Delete f
                    removed <- removed + 1

        let cRoot = cacheRoot repoRoot

        if Directory.Exists cRoot then
            Directory.Delete (cRoot, true)
            ctx.WriteLine ($"[proofs clean] Removed cache directory: {cRoot}")

        ctx.WriteLine ($"[proofs clean] Removed {removed} compiled Rocq artifact(s).")
    }
