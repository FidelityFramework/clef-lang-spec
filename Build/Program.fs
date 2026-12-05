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
        |> Opt.description "Optional logical theory module name (e.g., AccessLattice or SpecAudit)"

    let noCache: Opt<bool> =
        Opt.flag "--no-cache"
        |> Opt.description "Bypass persistent disk receipts and force fresh Rocq compilation/verification"

    let proofOpts: Input<string option * bool> = Input.zip targetModule noCache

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

[<EntryPoint>]
let main argv =
    runCli argv {
        cliName "spec-build"
        description "Clef Language Specification hygiene gates and Ranvier.Dag incremental Rocq proof pipeline"
        workdir Spec.root
        cacheDir ".artifacts/ranvier-cache"
        tui

        command "spec-check" {
            alias "hygiene"
            description "Run Catalog.json parity, YAML front-matter, and all 15 spec hygiene gates"
            Stages.specCheck
        }

        command "proofs" {
            description "Incremental Rocq 9.1 compilation, verification, and inspection routed through Ranvier.Dag"

            command "check" {
                description "Fast two-phase incremental check (-vos firewall early cutoff + parallel -vok)"
                Stages.proofsCheck
            }

            command "verify" {
                description "Full .vo build + incremental rocqchk -norec -o verified proof gate (zero axioms)"
                Stages.proofsVerify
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

        command "ci" {
            description "Run all specification hygiene gates and the verified Rocq proof gate"
            Stages.specCheck
            Stages.proofsVerify
        }
    }
