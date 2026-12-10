module ClefSpec.Build.SpecChecks

open System
open System.Collections.Generic
open System.IO
open System.Text.Json
open System.Text.RegularExpressions
open Ranvier.Build

type private GateRule = { Name: string; Pattern: Regex }

let private buildGates () : GateRule[] =
    let compiled (rx: string) (opts: RegexOptions) =
        Regex (rx, opts ||| RegexOptions.Compiled)

    [|
        { Name = "Firefly"; Pattern = compiled @"\bFirefly\b" RegexOptions.None }
        { Name = "Alloy"; Pattern = compiled @"\bAlloy\b" RegexOptions.None }
        { Name = "XParsec"; Pattern = compiled @"\bXParsec\b" RegexOptions.None }
        { Name = "speakeztech"; Pattern = compiled @"speakeztech" RegexOptions.IgnoreCase }
        { Name = "serena"; Pattern = compiled @"serena" RegexOptions.IgnoreCase }
        { Name = "FSharp.Core"; Pattern = compiled @"FSharp\.Core" RegexOptions.None }
        { Name = "FS_code"; Pattern = compiled @"\bFS[0-9]{4}\b" RegexOptions.None }
        { Name = "ShadowTypes"; Pattern = compiled @"\b(NativeStr|NativeArray|voption|ValueOption|ValueSome|ValueNone)\b" RegexOptions.None }
        { Name = "Platform.Bindings"; Pattern = compiled @"Platform\.Bindings" RegexOptions.None }
        { Name = "NotApplicableHeader"; Pattern = compiled @"Attributes Not Applicable|NOT APPLICABLE" RegexOptions.None }
        { Name = "OOP_Headings"; Pattern = compiled @"^#{1,4}\s+(Class Type Definitions|Interface Type Definitions|Delegate Type Definitions|Exception Definitions|Object Expressions|Try-with Expressions|Dynamic Type-test|Auto-implemented Properties|Object-Oriented Programming)" RegexOptions.Multiline }
        { Name = "Ionide_Fable_WS"; Pattern = compiled @"\b(Ionide|Fable|WebSharper)\b" RegexOptions.None }
        { Name = "PtrType"; Pattern = compiled @"\bPtr\s*<" RegexOptions.None }
        { Name = "PtrCall"; Pattern = compiled @"\bPtr\.(read|write|asReadOnly|asWriteOnly|ofAddress|ofArray|field)\b" RegexOptions.None }
        { Name = "PeripheralDescriptor"; Pattern = compiled @"PeripheralDescriptor|\[<Register\b" RegexOptions.None }
        { Name = "Thuja"; Pattern = compiled @"\bThuja\b" RegexOptions.IgnoreCase }
        { Name = "DotFbnd"; Pattern = compiled @"\.fbnd\b" RegexOptions.IgnoreCase }
        { Name = "Fidelity_PSG"; Pattern = compiled @"Fidelity\.PSG\b" RegexOptions.None }
        { Name = "FSharpSymbol"; Pattern = compiled @"\b(FSharpSymbol|SynExpr)\b" RegexOptions.None }
        { Name = "TryWithFinally"; Pattern = compiled @"\b(TryWith|TryFinally)\b" RegexOptions.None }
        { Name = "FarscapeV2"; Pattern = compiled @"\bFarscapeV2\b" RegexOptions.None }
    |]

let private sortStrings (arr: string[]) : string[] =
    Array.sortWith (fun a b -> StringComparer.Ordinal.Compare (a, b)) arr

let private checkCatalogParity (specDir: string) (writeLine: string -> unit) : string list =
    let errors = ResizeArray<string>()
    let catalogPath = Path.Combine (specDir, "Catalog.json")

    if not (File.Exists catalogPath) then
        errors.Add ("Missing spec/Catalog.json")
    else
        use doc = JsonDocument.Parse (File.ReadAllText catalogPath)
        let catSlugs = ResizeArray<string>()

        for prop in doc.RootElement.EnumerateObject () do
            if prop.Name = "MainBody" then
                for item in prop.Value.EnumerateArray () do
                    match item.GetString () with
                    | null -> ()
                    | s -> catSlugs.Add s
            else
                match prop.Value.GetString () with
                | null -> ()
                | s -> catSlugs.Add s

        let diskSlugs =
            Directory.GetFiles (specDir, "*.md")
            |> Array.map Path.GetFileNameWithoutExtension
            |> sortStrings

        let catSet = HashSet<string>(catSlugs, StringComparer.Ordinal)
        let diskSet = HashSet<string>(diskSlugs, StringComparer.Ordinal)

        if catSlugs.Count <> catSet.Count then
            errors.Add ("spec/Catalog.json contains duplicate entries.")

        for s in diskSlugs do
            if not (catSet.Contains s) then
                errors.Add ($"Chapter missing from Catalog.json: {s}")

        for s in catSlugs do
            if not (diskSet.Contains s) then
                errors.Add ($"Dangling Catalog.json entry: {s}")

        if errors.Count = 0 then
            writeLine ($"[spec-check] Catalog parity: PASS ({diskSlugs.Length}/{catSlugs.Count} chapters)")

    List.ofSeq errors

let private checkFrontMatter (specDir: string) (writeLine: string -> unit) : string list =
    let errors = ResizeArray<string>()
    let files = Directory.GetFiles (specDir, "*.md") |> sortStrings
    let required = [| "title:"; "weight:"; "category:"; "status:" |]

    for file in files do
        let text = File.ReadAllText file
        let name = Path.GetFileName file

        if not (text.StartsWith ("---", StringComparison.Ordinal)) then
            errors.Add ($"{name}: missing YAML front matter")
        else
            let endIdx = text.IndexOf ("\n---", 3, StringComparison.Ordinal)

            if endIdx < 0 then
                errors.Add ($"{name}: unterminated YAML front matter")
            else
                let fm = text.Substring (3, endIdx - 3)

                for key in required do
                    if not (fm.Contains (key, StringComparison.Ordinal)) then
                        errors.Add ($"{name}: missing front-matter key '{key}'")

    if errors.Count = 0 then
        writeLine ($"[spec-check] YAML front matter: PASS ({files.Length} files)")

    List.ofSeq errors

let private checkHygieneGates (repoRoot: string) (specDir: string) (writeLine: string -> unit) : string list =
    let errors = ResizeArray<string>()
    let gates = buildGates ()
    let files = ResizeArray<string>()
    let readme = Path.Combine (repoRoot, "README.md")

    if File.Exists readme then
        files.Add readme

    for f in Directory.GetFiles (specDir, "*.md") |> sortStrings do
        files.Add f

    let counts = Array.zeroCreate<int> gates.Length

    for file in files do
        let rel = (Path.GetRelativePath (repoRoot, file)).Replace('\\', '/')
        let lines = File.ReadAllLines file

        for lineIdx = 0 to lines.Length - 1 do
            let line = lines[lineIdx]

            for g = 0 to gates.Length - 1 do
                if gates[g].Pattern.IsMatch line then
                    counts[g] <- counts[g] + 1

                    if counts[g] <= 5 then
                        let preview = if line.Length > 110 then line.Substring (0, 110) else line
                        errors.Add ($"[{gates[g].Name}] {rel}:{lineIdx + 1}: {preview}")

    if errors.Count = 0 then
        writeLine ($"[spec-check] Hygiene gates: PASS ({gates.Length}/{gates.Length} zero-hit gates across {files.Count} files)")

    List.ofSeq errors

let runAll (repoRoot: string) : Proc<unit> =
    proc {
        let! ctx = Proc.context
        let specDir = Path.Combine (repoRoot, "spec")
        let allErrors = ResizeArray<string>()

        for e in checkCatalogParity specDir ctx.WriteLine do
            allErrors.Add e

        for e in checkFrontMatter specDir ctx.WriteLine do
            allErrors.Add e

        for e in checkHygieneGates repoRoot specDir ctx.WriteLine do
            allErrors.Add e

        if allErrors.Count > 0 then
            for err in allErrors do
                do! Proc.error err

            return! Proc.fail ($"Spec checks failed with {allErrors.Count} violation(s).")
    }
