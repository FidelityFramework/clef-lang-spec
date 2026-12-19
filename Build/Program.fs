module ClefSpec.Build.Program

open System
open System.IO
open Ranvier.Build
open Ranvier.Build.Tui

module Spec =
    let private findRepoRoot () : string =
        let rec searchUp (dir: string) =
            if File.Exists (Path.Combine (dir, "spec", "Catalog.json")) then
                ValueSome dir
            else
                match Directory.GetParent dir |> Option.ofObj with
                | Some parent -> searchUp parent.FullName
                | None -> ValueNone

        match searchUp (Directory.GetCurrentDirectory ()) with
        | ValueSome found -> found
        | ValueNone ->
            match searchUp AppContext.BaseDirectory with
            | ValueSome found -> found
            | ValueNone -> invalidOp "Could not locate spec/Catalog.json above working directory or build executable."

    let root = findRepoRoot ()

module Options =
    let targetModule: Opt<string option> =
        Opt.stringOption "--module"
        |> Opt.description "Optional logical theory module name (e.g., Semantics.AccessLattice or EndToEnd.WorkspaceBridge)"

    let noCache: Opt<bool> =
        Opt.flag "--no-cache"
        |> Opt.description "Bypass persistent disk receipts and force fresh Rocq compilation/verification"

    let extractScript: Opt<string option> =
        Opt.stringOption "--script"
        |> Opt.description "Path to a Rocq extraction .v script (relative to repo root or absolute)"

    let workDir: Opt<string option> =
        Opt.stringOption "--workdir"
        |> Opt.description "Working directory for generated extraction outputs"

    let runnerName: Opt<string option> =
        Opt.stringOption "--name"
        |> Opt.description "Optional runner name from theories/runners.json (omit to run all enabled runners)"

    let manifestPath: Opt<string option> =
        Opt.stringOption "--manifest"
        |> Opt.description "Optional path to runners manifest JSON (defaults to theories/runners.json or CLEF_SPEC_RUNNERS)"

    let proofOpts = Input.zip targetModule noCache

    let extractOpts =
        Input.zip (Input.zip extractScript workDir) (Input.zip targetModule noCache)

    let runnerRunOpts =
        Input.zip (Input.zip runnerName manifestPath) noCache

    let runnerWatchOpts = Input.zip runnerName manifestPath

module Stages =
    let specCheck =
        stage "spec hygiene & catalog gates" {
            SpecChecks.runAll Spec.root
        }

    let proofsCheck =
        stage "incremental proofs check (Ranvier.Dag -vos/-vok)" {
            let! (m, noCache) = Options.proofOpts
            RocqDag.runCheck Spec.root m noCache
        }

    let proofsVerify =
        stage "verified proof gate (.vo + rocqchk -norec -o)" {
            let! (m, noCache) = Options.proofOpts
            RocqDag.runVerify Spec.root m noCache
        }

    let proofsExtract =
        stage "Rocq extraction against verified ClefSpec modules" {
            let! ((scriptOpt, wdOpt), (modOpt, noCache)) = Options.extractOpts

            match scriptOpt with
            | None -> Proc.fail "Missing required option --script <path/to/extract.v>."
            | Some script -> RocqDag.runExtract Spec.root script wdOpt modOpt noCache
        }

    let proofsGraph =
        stage "proof module DAG" {
            RocqDag.runGraph Spec.root
        }

    let proofsAxioms =
        stage "proof axiom audit" {
            RocqDag.runAxioms Spec.root
        }

    let proofsWatch =
        stage "live incremental proof watch" {
            RocqDag.runWatch Spec.root
        }

    let proofsClean =
        stage "clean Rocq artifacts & receipts" {
            RocqDag.runClean Spec.root
        }

    let runnersList =
        stage "list configured extractors & fuzzers" {
            let! manifestOpt = Options.manifestPath

            proc {
                let! ctx = Proc.context
                let! res = Proc.ofTask (fun _ -> RunnerDag.runListDirectAsync Spec.root manifestOpt ctx.WriteLine)

                match res with
                | Ok () -> return ()
                | Error err -> return! Proc.fail err
            }
        }

    let runnersRun =
        stage "run manifest-driven extractor / fuzzer via Ranvier.Dag" {
            let! ((nameOpt, manifestOpt), noCache) = Options.runnerRunOpts

            proc {
                let! ctx = Proc.context
                let! res = Proc.ofTask (fun ct -> RunnerDag.runDirectAsync Spec.root nameOpt manifestOpt noCache ctx.WriteLine ct)

                match res with
                | Ok () -> return ()
                | Error err -> return! Proc.fail err
            }
        }

    let saturation =
        stage "PHG saturation conformance and drift" {
            proc {
                let! ctx = Proc.context
                let! failures = Proc.ofTask (fun ct -> task {
                    let errors = ResizeArray<string>()
                    let manifest = Path.Combine(Spec.root, "theories", "runners.json")
                    for name in [ "phg-saturation-conformance"; "phg-saturation-drift" ] do
                        let! result = RunnerDag.runDirectAsync Spec.root (Some name) (Some manifest) false ctx.WriteLine ct
                        match result with
                        | Error message -> errors.Add message
                        | Ok () -> ()
                    return List.ofSeq errors
                })
                match failures with
                | [] -> return ()
                | _ -> return! Proc.fail (String.concat Environment.NewLine failures)
            }
        }

    let runnersWatch =
        stage "watch theories + external parser/fuzzer sources" {
            let! (nameOpt, manifestOpt) = Options.runnerWatchOpts
            RunnerDag.runWatch Spec.root nameOpt manifestOpt
        }

[<EntryPoint>]
let main argv =
    runCli argv {
        cliName "spec-build"
        description "Clef Language Specification hygiene gates, Ranvier.Dag incremental Rocq proofs, extraction & fuzzer runners"
        workdir Spec.root
        cacheDir ".artifacts/ranvier-cache"
        tuiWith (fun opts -> { opts with BridgePolicy = TuiBridgePolicy.AllExternal })

        command "spec-check" {
            alias "hygiene"
            description "Run Catalog.json parity, YAML front-matter, and all 15 spec hygiene gates"
            Stages.specCheck
        }

        command "proofs" {
            description "Incremental Rocq 9.1 compilation, verification, extraction, and inspection routed through Ranvier.Dag"

            command "check" {
                description "Fast two-phase incremental check (-vos firewall early cutoff + parallel -vok)"
                Stages.proofsCheck
            }

            command "verify" {
                description "Full .vo build + incremental rocqchk -norec -o verified proof gate (zero axioms)"
                Stages.proofsVerify
            }

            command "extract" {
                description "Run a Rocq extraction .v script against verified ClefSpec modules with content-addressed caching"
                Stages.proofsExtract
            }

            command "graph" {
                description "Display the coqdep module dependency graph and receipt cache status"
                Stages.proofsGraph
            }

            command "axioms" {
                description "Audit verified module assumptions (Closed under the global context)"
                Stages.proofsAxioms
            }

            command "watch" {
                description "Watch theories/**/*.v and re-check incrementally with a live Ranvier.Dag engine"
                Stages.proofsWatch
            }

            command "clean" {
                description "Remove compiled Rocq outputs and persistent receipts"
                Stages.proofsClean
            }
        }

        command "runners" {
            description "Adaptive manifest-driven external extractors, differential fuzzers, and oracle loops (theories/runners.json)"

            command "list" {
                description "List configured runners from theories/runners.json"
                Stages.runnersList
            }

            command "run" {
                description "Verify upstream ClefSpec proofs, run cached extraction if configured, and execute external fuzzer/oracle"
                Stages.runnersRun
            }

            command "watch" {
                description "Watch theories/**/*.v and external watchPaths, re-running affected stages incrementally on every edit"
                Stages.runnersWatch
            }
        }

        command "ci" {
            description "Run specification hygiene, verified Rocq proofs and PHG saturation gates"
            Stages.specCheck
            Stages.proofsVerify
            Stages.saturation
        }
    }
