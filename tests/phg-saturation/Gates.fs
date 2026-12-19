module PhgSaturation

open System
open System.Collections.Generic
open System.Diagnostics
open System.IO
open System.Text.Json
open System.Text.RegularExpressions

let root = Path.GetFullPath(Path.Combine(__SOURCE_DIRECTORY__, "../.."))
let read path = File.ReadAllText(Path.Combine(root, path))
let require condition message = if not condition then failwith message
let field (key: string) (item: JsonElement) =
    match item.TryGetProperty(key) with
    | true, value -> value
    | _ -> failwithf "Missing JSON property '%s'" key
let number key item = (field key item).GetInt32()
let label key item =
    let value = (field key item).GetString()
    require (not (String.IsNullOrWhiteSpace value)) $"Empty {key}"
    value

let invoke work args =
    let start = ProcessStartInfo("clef", WorkingDirectory = work, UseShellExecute = false,
                                 RedirectStandardOutput = true, RedirectStandardError = true)
    for arg in args do start.ArgumentList.Add arg
    use child = Process.Start start
    let output, errors = child.StandardOutput.ReadToEndAsync(), child.StandardError.ReadToEndAsync()
    child.WaitForExit()
    child.ExitCode, output.Result, errors.Result

let source body main =
    $"module Probe\n{body}\n[<EntryPoint>]\nlet main (_argv: string array) : int =\n    {main}\n"

type Outcome =
    { Accepted: bool
      Contracts: int
      Proved: int
      Refuted: int
      Unsettled: int
      Obligations: int
      Discharged: int
      Pending: int
      Violated: int
      Errors: (string * int) list }

let compileWith work cache (program: string) =
    let path = Path.Combine(work, "Probe.clef")
    File.WriteAllText(path, program)
    let rc, output, errors =
        invoke work (["compile"; path; "--check-only"; "--analysis"; "--diag-format"; "json"] @ cache)
    require (rc = 0 || rc = 1) $"compiler exited {rc} {errors}"
    if String.IsNullOrWhiteSpace output then failwithf "No analysis JSON. %s" errors
    use doc = JsonDocument.Parse output
    let json = doc.RootElement
    let summary = field "summary" json
    let contracts = field "contracts" summary
    let obs = field "obligations" summary
    let diagnostics =
        [ for d in (field "diagnostics" json).EnumerateArray() do
              if label "severity" d = "error" then yield label "code" d, number "line" d ] |> List.sort
    let ok = (field "ok" json).GetBoolean()
    require (ok = (rc = 0) && ok = diagnostics.IsEmpty && number "errors" summary = diagnostics.Length)
        "inconsistent exit status, diagnostics or error count"
    require (number "satCount" (field "proofTables" summary) = 0) "proof table exhausted"
    let result =
        { Accepted = ok
          Contracts = number "total" contracts
          Proved = number "proved" contracts
          Refuted = number "refuted" contracts
          Unsettled = number "unsettled" contracts
          Obligations = number "total" obs
          Discharged = number "discharged" obs
          Pending = number "pending" obs
          Violated = number "violated" obs
          Errors = diagnostics }
    result, json.Clone()

let compile work = compileWith work ["--no-cache"]

let accepted contracts obligations result =
    require (result.Accepted && result.Contracts >= contracts && result.Proved = result.Contracts
             && result.Refuted = 0 && result.Unsettled = 0 && result.Obligations >= obligations
             && result.Discharged = result.Obligations && result.Pending = 0 && result.Violated = 0)
        $"expected all sites proved (at least {contracts} contracts and {obligations} obligations), got {result}"

let rejected line result =
    require (not result.Accepted && result.Refuted + result.Unsettled > 0 &&
             result.Errors |> List.forall (fun (code, site) ->
                 (code = "CCS8482" || code = "CCS8483") && site = line))
        $"expected contract rejection at line {line}, got {result}"

let rec permutations = function
    | [] -> [[]]
    | xs -> [for x in xs do
                 for rest in permutations (List.except [x] xs) do yield x :: rest]

/// @spec-test: rule.saturation.equivalence@0239, rule.saturation.closure@0239
let products check run =
    // Keep the product within the carrier in every ordering.
    let cases = permutations ["0 <= x"; "x <= y"; "0 <= z"; "z <= w"]
    require (cases.Length = 24) "incomplete permutation set"
    for order in cases do
        let premises = order |> List.map (sprintf "    require (%s)") |> String.concat "\n"
        let body = $"prove test (x: int) (y: int) (z: int) (w: int) =\n{premises}\n    require (y <= 100 && w <= 100)\n    ensure (x * z <= y * w)\n    ()"
        check (String.concat ", " order) (fun () -> run (source body "0") |> accepted 6 0)

let positive = "let pos (x: int) : int =\n    require (x > 0)\n    x"

/// @spec-test: rule.saturation.dependencies@0239, rule.saturation.projection@0239
let calls check run =
    for effect in ["write a"; "transitive a"; "let b = a in write b"; "let g = write in g a"; "a.[0] <- 3"; "let _ = read a"] do
        check $"snapshot helper and {effect}" (fun () ->
            let body = $"let write (a: int array) : unit = a.[0] <- 3\nlet transitive (a: int array) : unit = write a\nlet read (a: int array) : int = a.[0]\nlet test (x: int) : int =\n    let a : int array = Array.create 1 x\n    require let r = read a\n    {effect}\n    check (r > 0) then 1 else 0"
            let result = run (source body "test 0")
            if effect = "let _ = read a" then require (result.Accepted && result.Contracts = 1) $"Read-only call invalidated snapshot {result}"
            else require (result.Errors = [("CCS8484", 9)]) $"Missed invalidation {result}")
    for count in [2; 64; 68] do
        for linked in [false; true] do
            check $"check snapshot {count} linked={linked}" (fun () ->
                let entries =
                    [for i in 1 .. count do
                        let prev = if linked && i > 1 then $"r{i-1}" else "m"
                        yield $"    require let r{i} = {prev} + 1"]
                    |> String.concat "\n"
                let body = $"let test (x: int) : int =\n    let mutable m = x\n{entries}\n    m <- 999\n    check (r{count} > 0) then 1 else 0"
                let result = run (source body "test 0")
                require (result.Errors = [("CCS8484", count + 5)]) $"Unprotected check snapshot {result}")
    for guard, valid in
        ["cnt > capacity b.Left ||", true
         "capacity b.Left < cnt ||", true
         "cnt <= capacity b.Left &&", true
         "cnt > capacity b.Right ||", false
         "cnt < capacity b.Left ||", false] do
        check $"resolved guard {guard}" (fun () ->
            let body = $"type Bag = {{ Left: int array; Right: int array }}\nlet capacity (a: int array) : int =\n    if a.Length > 0 then a.[0] else 0\nlet useIt (b: Bag) (cnt: int) : bool =\n    require (cnt <= capacity b.Left)\n    cnt > 0\nlet read (b: Bag) (cnt: int) : bool =\n    {guard} not (useIt b cnt)"
            let program = source body "let b = { Left = [ 1 ]; Right = [ 3 ] }\n    if read b 2 then 0 else 1"
            let outcome = run program
            require (outcome.Contracts = 2) $"Missing guarded call {outcome}"
            if valid then accepted 2 0 outcome else rejected 9 outcome)
    for name, nested in
        ["tuple", "let (x,y) = (pos VALUE, 1)\n    x + y"
         "literal", "let a = [ pos VALUE; 1 ]\n    a.[0]"
         "negation", "-(pos VALUE)"
         "array length", "(Array.create (pos VALUE) 0).Length"] do
        for value in [0; 2] do
            check $"nested precondition {name} {value}" (fun () ->
                let result = run (source positive (nested.Replace("VALUE", string value)))
                require (result.Contracts = 2) $"Call site missing or repeated in {name}, got {result}"
                if value = 0 then rejected 7 result else accepted 2 0 result)
    for name, predicate, value, bindings, valid in
        [ "shadowed unsafe", "Some i -> i > 0 | None -> true", "1", "let r = good 1\n    let r = bad 0", false
          "shadowed safe", "Some i -> i > 0 | None -> true", "1", "let r = bad 0\n    let r = good 1", true
          "immutable chain", "None -> true | Some i -> i > 0", "1", "let a = good 1\n    let b = a\n    let r = b", true
          "preceding wildcard", "_ -> true | Some i -> i > 0", "0", "let r = good 1", false
          "saved actual", "Some i -> i = x | None -> true", "x", "let mutable k = 0\n    let r = good k\n    k <- 2", false
          "stable actual", "Some i -> i = x | None -> true", "x", "let k = 2\n    let r = good k", true ] do
        check ("match result " + name) (fun () ->
            let body = $"let good (x: int) : int option =\n    ensure (fun r -> match r with | {predicate})\n    Some {value}\nlet bad (x: int) : int option = Some 0\n{positive}"
            let program = source body $"{bindings}\n    match r with\n    | Some v -> pos v\n    | None -> 0"
            let outcome = run program
            if valid then accepted 3 0 outcome
            else rejected (program.Split('\n') |> Array.findIndex (_.Contains("pos v")) |> (+) 1) outcome)
    for alias in [false; true] do
        for n in [0; 1] do
            let call = if alias then $"let g = pos\n    g {n}" else $"pos {n}"
            check $"call alias={alias} argument={n}" (fun () ->
                let result = run (source positive call)
                if n = 0 then rejected (if alias then 8 else 7) result
                else accepted 2 0 result)

/// @spec-test: rule.saturation.identity@0239, rule.saturation.dependencies@0239
let contexts check run =
    for pattern, valid in ["Some x when x > 0", false; "Some 1", false; "Some x", true] do
        check $"constructor payload and guard {pattern}" (fun () ->
            let body = $"let yes (v: int option) : bool =\n    match v with\n    | {pattern} -> true\n    | _ -> false\nprove claim =\n    ensure (yes (Some 0))\n    ()"
            let r = run (source body "0")
            if valid then accepted 1 0 r else rejected 7 r)
    let array = "let a : int array = Array.create 4 1\n    "
    let cases =
        [ "record replacement",
          "type Cursor = { Pos: int; Line: int }\nlet skip (c: Cursor) : Cursor = { Pos = c.Pos + 500; Line = c.Line }\nlet read (a: int array) (c: Cursor) : int =\n    if c.Pos >= 0 && c.Pos < a.Length then\n        let c = skip c\n        a.[c.Pos]\n    else 0",
          "read a { Pos = 1; Line = 1 }"
          "match pattern",
          "let pick (a: int array) (o: int option) (i: int) : int =\n    if i >= 0 && i < a.Length then\n        match o with\n        | Some i -> a.[i]\n        | None -> 0\n    else 0",
          "pick a (Some 500) 1"
          "local shadow",
          "let read (a: int array) (i: int) (j: int) : int =\n    let k =\n        let i = 0\n        if j >= 0 then i else i\n    if a.Length > 0 then a.[i] else k",
          "read a 500 1"
          "callback changes index",
          "let read (a: int array) : int =\n    require (a.Length = 4)\n    let mutable i = 0\n    let m = Array.map (fun x -> (i <- 500; x)) a\n    a.[i]",
          "read a" ]
    for name, body, call in cases do
        check ("pending analysis after " + name) (fun () ->
            let r = run (source body (array + call))
            require (r.Accepted && r.Violated = 0 && r.Pending = 1 && r.Discharged + 1 = r.Obligations)
                $"Stale proof or missing obligation after {name}, got {r}")
    for binder in ["x"; "y"] do
        check $"postcondition before local {binder}" (fun () ->
            let body = $"let f (x: int) : int =\n    ensure fun r -> r = x\n    let {binder} = x + 1\n    {binder}"
            run (source body "0") |> rejected 3)
    for coefficient in [257; 65537] do
        check $"distinct coefficients 1 and {coefficient}" (fun () ->
            let body = $"let f (x: int) : int =\n    require (x %% 4 = 0)\n    require (({coefficient} * x) %% 4 = 0)\n    ensure fun r -> r = 0\n    x"
            run (source body "f 4") |> rejected 5)
    check "callback write invalidates entry value" (fun () ->
        let body = "let f (a: int array) : int =\n    ensure fun r -> r = 0\n    let mutable n = 0\n    let b = Array.map (fun x -> (n <- n + 1; x)) a\n    n"
        run (source body "f (Array.create 2 3)") |> rejected 3)

/// @spec-test: rule.saturation.equivalence@0239, rule.saturation.projection@0239
let quantified check run =
    for domain in ["1 .. n"; "a"] do
        for predicate in ["false"; "i <> i"] do
            check $"possibly empty domain {domain} {predicate}" (fun () ->
                let body = $"prove bad (n: int) (a: int array) =\n    ensure (not (for i in {domain} -> {predicate}))\n    ()"
                run (source body "0") |> rejected 3)
        check $"inhabited domain {domain}" (fun () ->
            let body = $"prove good (n: int) (a: int array) =\n    require (n > 0 && a.Length > 0)\n    ensure (not (for i in {domain} -> false))\n    ()"
            run (source body "0") |> accepted 2 0)
    let items = [1 .. 45] |> List.map string |> String.concat "; "
    for name, domain, predicate, valid in
        ["finite range", "0 .. 300", "(i % 2 = 0 || i % 2 = 1)", true
         "last range member", "0 .. 300", "i * i <> 90000", false
         "wide literal", $"[ {items} ]", "i > 0", true
         "last literal member", $"[ {items}; 0 ]", "i > 0", false
         "empty collection", "Array.create 0 1", "i < 0", true
         "nonempty collection", "Array.create 1 1", "i < 0", false] do
        check $"quantifier over {name}" (fun () ->
            let result = run (source $"prove test () =\n    ensure (for i in {domain} -> {predicate})\n    ()" "0")
            if valid then accepted 1 0 result else rejected 3 result)
    for a, b in ["a", "b"; "b", "a"] do
        check $"quantified conjuncts {a}, {b}" (fun () ->
            let body = $"prove test (a: int array) (b: int array) (k: int) =\n    require (a.Length = 8 && b.Length = 8 && 0 <= k && k < 8)\n    require (for i in 0 .. 7 -> {a}.[i] >= 0 && {b}.[i] >= 0)\n    ensure (b.[k] >= 0)\n    ()"
            run (source body "0") |> accepted 3 3)

/// @spec-test: rule.saturation.closure@0239, rule.saturation.unbounded@0239, rule.saturation.dependencies@0239
let reachability work check =
    for size, allowed in ["4", true; "n", false] do
        check $"MCU borrowed buffer {size}" (fun () ->
            let path = Path.Combine(work, "Probe.clef")
            let body = $"let read (xs: inref<int array>) : int = xs.[0]\nlet useBuffer (n: int) : int =\n    let a : int array = Array.zeroCreate {size}\n    read &a"
            File.WriteAllText(path, source body "useBuffer 4")
            let rc, output, errors = invoke work ["compile"; path; "--target"; "mcu"; "--check-only"; "--no-cache"]
            require (if allowed then rc = 0 else rc = 1 && (output + errors).Contains("error[CLEF7027]"))
                $"Wrong borrowed buffer placement {size}, exit {rc} {output} {errors}")
    let leak = "let leak0 (n: int) : int array = Array.create n 0"
    let chain =
        [for i in 1 .. 65 -> $"let leak{i} (n: int) : int array = leak{i-1} n"]
        |> String.concat "\n"
    for name, body, call in
        [ "direct", leak, "leak0 8"
          "deep", leak + "\n" + chain, "leak65 8"
          "indirect", leak + "\nlet apply (f: int -> int array) (n: int) : int array = f n", "apply leak0 8" ] do
        check ("MCU heap reachability " + name) (fun () ->
            let path = Path.Combine(work, "Probe.clef")
            File.WriteAllText(path, source body $"let a = {call}\n    a.Length - 8")
            let rc, output, errors = invoke work ["compile"; path; "--target"; "mcu"; "--check-only"; "--no-cache"]
            require (rc = 1 && (output + errors).Contains("error[CLEF7027]"))
                $"Missing no-heap rejection for {call}, exit {rc} {output} {errors}")

/// @spec-test: rule.saturation.closure@0239, rule.saturation.equivalence@0239
let schedules work check =
    for guarded in [false; true] do
        check $"index sign on all paths, guarded={guarded}" (fun () ->
            let value = if guarded then "if i >= 0 && i < limit then a.[i] else 0" else "a.[i]"
            let body = $"let position (i: int) : int = if i > 0 then i else -1\nlet pick (a: int array) (x: int) (limit: int) : int =\n    let i = position x\n    {value}"
            let program = source body "let xs : int array = Array.create 4 1\n    pick xs 0 4"
            let cache = ["--cache-dir"; Path.Combine(work, $"sign-{guarded}")]
            let analyze flags =
                let outcome, doc = compileWith work flags program
                let names =
                    (field "rounds" (field "saturation" doc)).EnumerateArray()
                    |> Seq.collect (fun r -> (field "inferences" r).EnumerateArray())
                    |> Seq.map (label "inference")
                    |> Seq.toList
                let has prefix = names |> List.exists (fun name -> name.StartsWith(prefix: string))
                require (outcome.Accepted && has "extent/" && (has "bounds-conflict/" = not guarded))
                    $"Incorrect path evidence for {flags}, got {names}"
                outcome
            let clean = analyze ["--no-cache"; "--jobs"; "1"]
            for flags in [cache; cache; ["--no-cache"; "--jobs"; "2"]] do
                require (analyze flags = clean) $"Index standing changed with {flags}")
    for arg in [0; 1] do
        for condition in ["x > 0"; "0 < x"] do
            check $"serial and sharded {condition} at {arg}" (fun () ->
                let program = source (positive.Replace("x > 0", condition)) $"pos {arg}"
                let analyze jobs = compileWith work ["--no-cache"; "--jobs"; jobs] program |> fst
                let single, parallelResult = analyze "1", analyze "2"
                if arg = 0 then rejected 7 single else accepted 2 0 single
                require (single = parallelResult) $"shards changed {single} to {parallelResult}")
    check "declaration order and multi-shard schedule independence" (fun () ->
        let fnA = "let stepA (x: int) : int =\n    require (x >= 0 && x <= 1000)\n    ensure fun r -> r >= 1 && r <= 1001\n    x + 1"
        let fnB = "let stepB (x: int) : int =\n    require (x >= 1 && x <= 1001)\n    ensure fun r -> r >= 2 && r <= 1002\n    x + 1"
        let fnC = "let stepC (x: int) : int =\n    require (x >= 0 && x <= 1000)\n    ensure fun r -> r >= 2\n    stepB (stepA x)"
        let fwd = source (String.concat "\n" [fnA; fnB; fnC]) "stepC 0"
        let swp = source (String.concat "\n" [fnB; fnA; fnC]) "stepC 0"
        let baseRes = compileWith work ["--no-cache"; "--jobs"; "1"] fwd |> fst
        require (baseRes.Accepted && baseRes.Refuted = 0 && baseRes.Unsettled = 0 && baseRes.Obligations = 0)
            $"Expected clean schedule baseline, got {baseRes}"
        for text in [fwd; swp] do
            for jobs in ["1"; "2"; "4"] do
                let r = compileWith work ["--no-cache"; "--jobs"; jobs] text |> fst
                require (r = baseRes) $"Schedule/order changed result for jobs={jobs}: {r} vs {baseRes}")
    check "SoA invariant introduction rejects circular length assumption" (fun () ->
        let pairTy = "type Pair : struct = { A: View<int>; B: View<int> } invariant (B.Length = A.Length && View.disjoint A B)\n"
        let good = source (pairTy + "let ok (buf: View<int>) (v: int) : Pair =\n    require (v >= 1 && v <= 10000 && buf.Length = 2 * v)\n    let c0 = View.slice (0 * v) (1 * v - 1) buf\n    let c1 = View.slice (1 * v) (2 * v - 1) buf\n    { A = c0; B = c1 }") "0"
        let badShort = source (pairTy + "let bad (buf: View<int>) (v: int) : Pair =\n    require (v >= 1 && v <= 10000 && buf.Length = v)\n    let c0 = View.slice (0 * v) (1 * v - 1) buf\n    let c1 = View.slice (1 * v) (2 * v - 1) buf\n    { A = c0; B = c1 }") "0"
        let badOverlap = source (pairTy + "let bad (buf: View<int>) (v: int) : Pair =\n    require (v >= 1 && v <= 10000 && buf.Length = 2 * v + 1)\n    let c0 = View.slice (0 * v) (1 * v) buf\n    let c1 = View.slice (1 * v) (2 * v) buf\n    { A = c0; B = c1 }") "0"
        compile work good |> fst |> accepted 2 0
        compile work badShort |> fst |> rejected 7
        compile work badOverlap |> fst |> rejected 7)

/// @spec-test: rule.saturation.revision@0239
let revisions work =
    let cache = Path.Combine(work, "cache")
    for argument in [1; 1; 0; 1] do
        let program = source positive $"pos {argument}"
        let warm = compileWith work ["--cache-dir"; cache] program |> fst
        let cold = compile work program |> fst
        if argument = 0 then rejected 7 cold else accepted 2 0 cold
        require (cold = warm) $"cached and clean disagree for argument {argument}: {warm} vs {cold}"
        require (Directory.Exists cache && Directory.EnumerateFiles(cache, "*", SearchOption.AllDirectories) |> Seq.isEmpty |> not)
            "No cache artifacts produced for the revision test"
    // Configuration / target change on the same cache directory must invalidate and match clean analysis.
    let cfgCache = Path.Combine(work, "cfg-cache")
    let cfgProg = source "let mk (n: int) : int array =\n    require (n >= 0 && n <= 16)\n    Array.create n 0" "let xs = mk 4\n    xs.Length"
    let warmCpu = compileWith work ["--cache-dir"; cfgCache; "--target"; "cpu"] cfgProg |> fst
    accepted 2 0 warmCpu
    let cfgPath = Path.Combine(work, "Probe.clef")
    File.WriteAllText(cfgPath, cfgProg)
    let rcCold, outCold, errCold = invoke work ["compile"; cfgPath; "--check-only"; "--no-cache"; "--target"; "mcu"]
    let rcWarm, outWarm, errWarm = invoke work ["compile"; cfgPath; "--check-only"; "--cache-dir"; cfgCache; "--target"; "mcu"]
    require (rcCold = 1 && rcWarm = 1 && (outCold + errCold).Contains("error[CLEF7027]") && (outWarm + errWarm).Contains("error[CLEF7027]"))
        $"Config change reused stale cache: cold=({rcCold}) warm=({rcWarm})"
    // Removing a call edge invalidates the caller and preserves unrelated siblings cleanly.
    let edgeCache = Path.Combine(work, "edge-cache")
    let keep = "let keep () : int =\n    prove (3 > 1)\n    1\n"
    let v1 = source (keep + positive + "\nlet caller (x: int) : int =\n    require (x > 0)\n    pos x") "keep () + caller 1"
    let v2 = source (keep + positive + "\nlet caller (x: int) : int = x") "keep () + caller 0"
    compileWith work ["--cache-dir"; edgeCache] v1 |> fst |> accepted 4 0
    let warmV2 = compileWith work ["--cache-dir"; edgeCache] v2 |> fst
    let coldV2 = compile work v2 |> fst
    require (warmV2.Accepted && warmV2 = coldV2) $"Removed-edge revision disagreed with clean analysis: warm={warmV2} cold={coldV2}"

/// @spec-test: rule.saturation.identity@0239, rule.saturation.equivalence@0239
/// @spec-test: rule.saturation.dependencies@0239, rule.saturation.unbounded@0239
let adversarial check run =
    let apply = "let apply (f: int -> int) (x: int) : int = f x\n"
    let prefix = "let run (x: int) : int =\n    ensure fun r -> r = 0\n    let mutable n = 0\n    "
    let capture = "let f = fun (k: int) -> (n <- 5; k)\n    "
    for name, call in
        [ "higher-order apply", "let z = apply (fun k -> (n <- 5; k)) x"
          "closure calling closure", capture + "let g = fun (k: int) -> f k\n    let z = g x"
          "collection through closure", capture + "let z = Array.map (fun k -> f k) (Array.create 2 x)"
          "indirect alias", capture + "let g = f\n    let z = g x" ] do
        check ("transitive cell write via " + name) (fun () ->
            run (source (apply + prefix + call + "\n    n") "run 1") |> rejected 4)
    check "write through equal array invalidates original select" (fun () ->
        let body = "let f (a: int array) : int =\n    require (a.Length = 4)\n    require (a.[0] = 0)\n    let b = a\n    b.[0] <- 1\n    prove (a.[0] = 0)\n    0"
        run (source body "0") |> rejected 7)
    check "record field after alias write" (fun () ->
        let body = "type R = { mutable A: int }\nlet f (a: R) : int =\n    require (a.A = 1)\n    let b = a\n    b.A <- 2\n    prove (a.A = 1)\n    0"
        run (source body "0") |> rejected 7)
    check "unrefined callback cannot drop require" (fun () ->
        let body = positive + "\nlet apply (f: int -> int) (n: int) : int = f n"
        run (source body "apply pos 0") |> rejected 8)
    check "mutable function cannot drop require" (fun () ->
        run (source positive "let mutable g = pos\n    g 0") |> rejected 7)
    check "indirect immutable alias chain" (fun () ->
        run (source positive "let g = pos\n    let h = g\n    h 1") |> accepted 2 0)
    check "late precondition" (fun () ->
        let clauses = String.replicate 40 "    require (x >= 0)\n"
        let body = $"let f (x: int) : int =\n{clauses}    require (x > 0)\n    x"
        run (source body "f 0") |> rejected 47)
    for first, second in ["i <> 0", "not (i <> 0 && j <> 0)"; "not (i <> 0 && j <> 0)", "i <> 0"] do
        check $"negative conjunction after {first}" (fun () ->
            let body = $"prove test (i: int) (j: int) =\n    require ({first})\n    require ({second})\n    ensure (j = 0)\n    ()"
            run (source body "0") |> accepted 3 0)
    let prefix = "type L =\n    | Nil\n    | Cons of int * L\nlet rec f (l: L) : int =\n    decreases l\n    match l with\n    | Nil -> 0\n    | Cons (h, t) ->\n        "
    for branch, terminates in ["let u = t\n        f u", true; "let t = l\n        f t", false; "(fun (t: L) -> f t) l", false] do
        check $"structural decrease {branch}" (fun () ->
            let r = run (source (prefix + branch) "0")
            if terminates then accepted 2 0 r
            else require (not r.Accepted && r.Errors |> List.exists (fst >> (=) "CCS8487")) $"unchecked recursive call {r}")

/// @spec-test: rule.saturation.projection@0239
let projection work =
    let program = source "let ok (x: int) : int = x / 1009\nlet read (a: int array) (i: int) : int = a.[i]" "ok 0"
    let result, _ = compile work program
    let path = Path.Combine(work, "probe.doc.json")
    let rc, output, errors = invoke work ["doc"; Path.Combine(work, "Probe.clef"); "--emit-json"; path]
    require (rc = 0) $"doc failed {output} {errors}"
    use doc = JsonDocument.Parse(File.ReadAllText path)
    let rec projections (item: JsonElement) = seq {
        match item.ValueKind with
        | JsonValueKind.Object ->
            for p in item.EnumerateObject() do
                if p.Name = "projection" then yield label "name" item, p.Value
                else yield! projections p.Value
        | JsonValueKind.Array ->
            for child in item.EnumerateArray() do yield! projections child
        | _ -> () }
    let rows = projections doc.RootElement |> Map.ofSeq
    let total = rows |> Map.toSeq |> Seq.sumBy (fun (_, p) -> number "total" (field "obligations" p))
    require (result.Pending = 1 && total = result.Obligations && label "badge" rows.["read"] = "pending"
             && number "discharged" (field "obligations" rows.["ok"]) = 1) $"incorrect obligation ownership {rows}"

/// @spec-test: rule.saturation.identity@0239, rule.saturation.projection@0239, rule.saturation.dependencies@0239
let captures work =
    let body = """let shadow (n: int) : int =
    let x = n + 1
    let g (y: int) : int = x + y
    let h (x: int) : int = g 0 + x * 1000
    h 5
let aliased (seed: int) : int =
    let local = fun (x: int) -> seed + x
    let alias = local
    let next = alias
    next 2
let escaping (x: int) : int -> int =
    let f = if x > 0 then (fun (y: int) -> x + y) else (fun (y: int) -> x - y)
    let h = f
    h
let later (dst: int array) (n: int) : int =
    require (0 <= n && n <= 1000)
    dst.[0] <- n
    let n = 5
    dst.[0] + n
type D =
    | A of int
    | B
let viaMatch (n: int) : D =
    let d = A n
    match d with
    | B -> B
    | o -> o
let get (d: D) : int =
    match d with
    | A k -> k
    | B -> -1"""
    let main = """let first = viaMatch 7
    let second = viaMatch 9
    let a = escaping 20
    let b = escaping 30
    let dst : int array = Array.zeroCreate 1
    if aliased 5 = 7 && shadow 0 = 5001 && a 1 = 21 && b 1 = 31 && later dst 300 = 305 && get first = 7 && get second = 9 then 0 else 1"""
    let path = Path.Combine(work, "Capture.clef")
    let binary = Path.Combine(work, if OperatingSystem.IsWindows() then "Capture.exe" else "capture")
    File.WriteAllText(path, source body main)
    let rc, output, errors = invoke work ["compile"; path; "--no-cache"; "-o"; binary]
    require (rc = 0) $"Closure lowering failed {output} {errors}"
    use child = Process.Start(ProcessStartInfo(binary, WorkingDirectory = work, UseShellExecute = false))
    child.WaitForExit()
    require (child.ExitCode = 0) $"Lost binder identity or closure lifetime at runtime, exit {child.ExitCode}"

/// @spec-test: rule.saturation.dependencies@0239, rule.saturation.closure@0239, rule.saturation.unbounded@0239
let conditionalBounds work check =
    for width in [3; 5; 11] do
        check $"conditional bounds over {width} parameters across workers and cache" (fun () ->
            let parameters = [1 .. width] |> List.map (sprintf "(i%d: int)") |> String.concat " "
            let sum = [1 .. width] |> List.map (sprintf "a.[i%d]") |> String.concat " + "
            let args = [0 .. width-1] |> List.map string |> String.concat " "
            let body = $"let sum (a: int array) {parameters} : int = {sum}\nlet caller (a: int array) : int =\n    require (a.Length > {width-1})\n    sum a {args}"
            let cache = ["--cache-dir"; Path.Combine(work, $"bounds-{width}")]
            for flags in [["--no-cache"]; cache; cache; ["--no-cache"; "--jobs"; "2"]; ["--no-cache"; "--jobs"; "3"]] do
                let result, doc = compileWith work flags (source body "0")
                accepted 1 width result
                let rounds = (field "rounds" (field "saturation" doc)).EnumerateArray()
                let count = rounds |> Seq.collect (fun r -> (field "inferences" r).EnumerateArray())
                                   |> Seq.filter (fun e -> (label "inference" e).StartsWith("bounds/"))
                                   |> Seq.length
                require (count = 1) $"Incorrect closure for {flags}, got {count}")
    let chain =
        [ yield "let hop0 (xs: int array) (i: int) : int = xs.[i]"
          for i in 1 .. 12 do yield $"let hop{i} (xs: int array) (i: int) : int = hop{i-1} xs i" ]
        |> String.concat "\n"
    let recursive = "\nlet rec loop (a: int array) (i: int) : int = if i = 0 then hop12 a i else loop a i"
    for program, call, proved in
        [chain, "hop12 xs 0", true
         chain, "hop12 xs 6", false
         chain + recursive, "loop xs 0", false] do
        check ("conditional bounds closure " + call) (fun () ->
            let result, doc = compile work (source program $"let xs : int array = Array.create 2 1\n    {call}")
            let promotions =
                (field "rounds" (field "saturation" doc)).EnumerateArray()
                |> Seq.collect (fun round -> (field "inferences" round).EnumerateArray())
                |> Seq.filter (fun step -> (label "inference" step).StartsWith("bounds/"))
                |> Seq.length
            if proved then
                accepted 0 2 result
                require (promotions = 13) $"Expected 13 dependent promotions, got {promotions}"
            else
                require (result.Accepted && result.Pending = 1 && promotions = 0)
                    $"Premature promotion for {call}, got {result} and {promotions} promotions")

/// @spec-test: rule.saturation.closure@0239, rule.saturation.equivalence@0239, rule.index.required@0062
let recursiveBounds work check =
    for index, safe in ["i", true; "i + 1", false; "j", false] do
        for early in ["a.[i]"; "0"] do
            check $"recursive argument before {index} after {early}" (fun () ->
                let body =
                    $"let rec loop (a: int array) (i: int) (j: int) (n: int) : int =\n    let x = {early}\n    let b : int array = Array.create 1 0\n    let y = if n > 0 then loop b 0 3 (n - 1) else 0\n    x + y + a.[{index}]"
                let program = source body "let a : int array = Array.create 2 0\n    loop a 0 0 1"
                let cache = ["--cache-dir"; Path.Combine(work, "backedge")]
                for flags in [["--no-cache"]; cache; cache; ["--jobs"; "2"; "--no-cache"]] do
                    let result, _ = compileWith work flags program
                    let output = Path.Combine(work, Guid.NewGuid().ToString() + ".mlir")
                    let rc, stdout, stderr =
                        invoke work (["compile"; Path.Combine(work, "Probe.clef"); "--emit-ir"; "-o"; output] @ flags)
                    if safe then
                        accepted 0 3 result
                        require (rc = 0 && File.Exists output) $"Lost independent extent proof {flags}"
                    else
                        require (result.Accepted && result.Pending > 0 && rc = 1 &&
                                 (stdout + stderr).Contains("[ArrayBoundsUnsettled]") && not (File.Exists output))
                            $"A provisional premise set authorized a recursive call {flags} {result}")

/// @spec-test: rule.division.required@0044, rule.shift.required@0050, rule.array.operations.supplied@0216
/// @spec-test: rule.saturation.projection@0239, rule.saturation.incomplete@0239, rule.index.required@0062
let boundsCommit work check =
    let arithmetic size index = $"let a : int array = Array.zeroCreate ({size})\n    a.[{index}]"
    for name, body, argument, valid in
        ["difference", arithmetic "n - n" "0", 0, false
         "sum", arithmetic "n + 2" "5000", 0, false
         "product", arithmetic "n * 2" "5000", 0, false
         "negative", arithmetic "n + 1" "n - 1", 0, false
         "signed difference", arithmetic "3 - n" "n - 1", 1, true
         "length alias", arithmetic "n * 2" "a.Length - 1", 3, true
         "conditional empty", arithmetic "if n = 0 then n else 1" "0", 0, false
         "conditional positive", arithmetic "if n = 0 then 1 else 2" "0", 0, true
         "conditional index", arithmetic "1" "(if n = 0 then 2 else 0)", 0, false
         "absolute", arithmetic "abs n" "0", 0, false
         "quotient", arithmetic "n / 2" "0", 0, false
         "local array parameter", "let a : int array = Array.zeroCreate (n + 2)\n    let f = fun (xs: int array) -> xs.[10]\n    f a", 0, false
         "closure alias safe", "let a = Array.create 1 0\n    let f = fun (xs: int array) -> xs.[0]\n    let g = f\n    g a", 0, true
         "two caller sizes safe", "let a = Array.create 1 0\n    let f = fun (xs: int array) -> xs.[0]\n    let g = f\n    let y = f (Array.create 20 0)\n    y + g a", 0, true
         "closure return safe", "let a = Array.create 1 0\n    let g = fun (n: int) -> Array.create (n + 1) 0\n    let b = g n\n    b.[0]", 0, true
         "tuple safe", "let a = [1; 2]\n    let t = (a, 1)\n    let (b, i) = t\n    b.[0]", 0, true
         "option safe", "let a = [1; 2]\n    let b = Some a\n    match b with\n    | Some x -> x.[1]\n    | None -> 0", 0, true
         "rebound cell safe", "let a = [1; 2]\n    let mutable b = a\n    b <- [1]\n    b.[0]", 0, true
         "closure alias unsafe", "let a = Array.create 1 0\n    let f = fun (xs: int array) -> xs.[10]\n    let g = f\n    g a", 0, false
         "two caller sizes unsafe", "let a = Array.create 1 0\n    let f = fun (xs: int array) -> xs.[10]\n    let g = f\n    let y = f (Array.create 20 0)\n    y + g a", 0, false
         "closure return unsafe", "let a = Array.create 1 0\n    let g = fun (n: int) -> Array.create (n + 1) 0\n    let b = g n\n    b.[10]", 0, false
         "tuple unsafe", "let a = [1; 2]\n    let t = (a, 1)\n    let (b, i) = t\n    b.[2]", 0, false
         "option unsafe", "let a = [1; 2]\n    let b = Some a\n    match b with\n    | Some x -> x.[2]\n    | None -> 0", 0, false
         "rebound cell unsafe", "let a = [1; 2]\n    let mutable b = a\n    b <- [1]\n    b.[1]", 0, false
         "empty text", "let a = \"\"\n    int a.[n]", 0, false
         "negative shift", "1 >>> (n - 1)", 0, false
         "positive shift", "1 <<< (n + 1)", 1, true
         "negative length", "let a : int array = Array.zeroCreate (n - 1)\n    0", 0, false
         "negative length create", "let a = Array.create (n - 1) 0\n    0", 0, false
         "negative length init", "let a = Array.init (n - 1) (fun i -> i)\n    0", 0, false
         "zero divisor", "1 / n", 0, false
         "divisor", "1 / n", 2, true
         "negative divisor", "1 / (n - 1)", 0, true
         "zero modulus", "1 % (n - n)", 2, false] do
        check $"arithmetic dependencies at commitment {name}" (fun () ->
            let program = source $"let test (n: int) : int =\n    {body}" $"test {argument}"
            let cache = ["--cache-dir"; Path.Combine(work, "arithmetic")]
            let diagnostic =
                if name.Contains "shift" then "[ShiftCountUnsettled]"
                elif name.StartsWith "negative length" then "[ArrayLengthUnsettled]"
                elif body.StartsWith "let" then "[ArrayBoundsUnsettled]"
                else "[DivisorNonZeroUnsettled]"
            for flags in [["--no-cache"]; cache; cache; ["--no-cache"; "--jobs"; "2"]] do
                let outcome, _ = compileWith work flags program
                let output = Path.Combine(work, Guid.NewGuid().ToString() + ".mlir")
                let rc, stdout, stderr =
                    invoke work (["compile"; Path.Combine(work, "Probe.clef"); "--emit-ir"; "-o"; output] @ flags)
                if valid then
                    accepted 0 1 outcome
                    require (rc = 0 && File.Exists output) $"Valid arithmetic refused {stdout} {stderr}"
                else
                    require (outcome.Accepted && outcome.Pending = 1 && rc = 1 && not (File.Exists output)
                             && (stdout + stderr).Contains diagnostic)
                            $"Missing refusal for {flags}, got {outcome} {stdout} {stderr}")
    check "guard refines a mixed caller range" (fun () ->
        let body = "let read (a: int array) (i: int) : int =\n    if i >= 0 && i < 4 then a.[i] else 0"
        let program = source body "let a = Array.create 4 1\n    read a 10 + read a 3"
        let cache = ["--cache-dir"; Path.Combine(work, "ranges")]
        for flags in [cache; cache; ["--no-cache"; "--jobs"; "2"]] do
            let outcome, doc = compileWith work flags program
            accepted 0 2 outcome
            let proof =
                (field "rounds" (field "saturation" doc)).EnumerateArray()
                |> Seq.collect (fun r -> (field "inferences" r).EnumerateArray())
                |> Seq.filter (fun step -> (label "inference" step).StartsWith("range-discharge/"))
                |> Seq.exactlyOne
            require (number "result" proof = 3) "The guarded upper bound was lost")
    for branch, expression in
        ["if", "if flag then Array.create 4 1 else Array.create 8 2"
         "match", "match flag with | true -> Array.create 8 1 | false -> Array.create 4 2"] do
        for index, valid in ["3", true; "4", false; "8", false; "a.Length - 1", true; "a.Length - 5", false] do
            check $"minimum extent {branch} {index}" (fun () ->
                let body = $"let read (flag: bool) : int =\n    let a = {expression}\n    a.[{index}]"
                let program = source body "read true + read false"
                let cache = ["--cache-dir"; Path.Combine(work, "minimum-" + branch)]
                for flags in [cache; cache; ["--no-cache"; "--jobs"; "2"]] do
                    let outcome, doc = compileWith work flags program
                    let extent =
                        (field "rounds" (field "saturation" doc)).EnumerateArray()
                        |> Seq.collect (fun r -> (field "inferences" r).EnumerateArray())
                        |> Seq.filter (fun step -> (label "inference" step).StartsWith("extent/"))
                        |> Seq.exactlyOne
                    require ((field "minimum" extent).GetBoolean() && number "result" extent = 4)
                            "The shortest branch must supply a lower bound on length"
                    let output = Path.Combine(work, $"minimum-{branch}-{index}.mlir")
                    let rc, stdout, stderr =
                        invoke work (["compile"; Path.Combine(work, "Probe.clef"); "--emit-ir"; "-o"; output] @ flags)
                    if valid then
                        accepted 0 3 outcome
                        require (rc = 0 && File.Exists output) $"Safe joined index refused {stdout} {stderr}"
                    else
                        require (outcome.Accepted && outcome.Pending = 1 && rc = 1 && not (File.Exists output)
                                 && (stdout + stderr).Contains("[ArrayBoundsUnsettled]"))
                                $"Unsafe joined index published {outcome} {stdout} {stderr}")
    let twice = "let count (n: int) : int =\n    ensure fun r -> r >= 0\n    let mutable i = 9223372036854775806\n    let mutable cont = true\n    while cont && i < n do\n        i <- i + 1\n        if i < n then i <- i + 1\n        cont <- false\n    i"
    let bindings = [for i in 1 .. 68 -> $"    let mutable x{i} = 0"] |> String.concat "\n"
    let writes = [for i in 1 .. 68 -> $"        x{i} <- x{i} + 1"] |> String.concat "\n"
    let wide = $"let count (n: int) : int =\n    ensure fun r -> r >= 0\n{bindings}\n    while x68 < n do\n{writes}\n    x68"
    let loopCache = ["--cache-dir"; Path.Combine(work, "loop-revision")]
    for name, body, valid in
        ["individually guarded", twice, true
         "unguarded second increment", twice.Replace("if i < n then ", ""), false
         "wrapping guard", twice.Replace("cont && i < n", "cont && i + 2 < n"), false
         "wide loop", wide, true
         "last binder overwritten", wide.Replace("x68 <- x68 + 1", "x68 <- -1"), false] do
        check $"loop write coverage {name}" (fun () ->
            let program = source body "count 9223372036854775807"
            for flags in [loopCache; loopCache; ["--no-cache"; "--jobs"; "2"]] do
                let outcome, _ = compileWith work flags program
                if valid then accepted 1 0 outcome
                else rejected 3 outcome)
    let stride = "let sum (a: int array) : int =\n    let mutable w = 0\n    let mutable s = 0\n    while w < a.Length do\n        let mutable lane = 0\n        while lane < 4 do\n            s <- s + a.[w + lane]\n            lane <- lane + 1\n        w <- w + 4\n    s"
    let tail = "let sum (a: int array) (n: int) : int =\n    let mutable i = 0\n    let mutable s = 0\n    while i + 4 <= n do\n        i <- i + 4\n    while i < n do\n        s <- s + a.[i]\n        i <- i + 1\n    s"
    let mixed = "sum a 2 + sum a 7"
    for name, body, call, upper in
        ["stride", stride, "sum a", Some 7
         "extra-lane", stride.Replace("lane < 4", "lane < 5"), "sum a", None
         "overlap", stride.Replace("w + 4", "w + 3"), "sum a", None
         "shifted", stride.Replace("w + lane", "w + lane + 1"), "sum a", None
         "extra-write", stride.Replace("let mutable lane", "w <- 8\n        let mutable lane"), "sum a", None
         "tail", tail, mixed, Some 6
         "oversize", tail, mixed.Replace("a 7", "a 9"), None
         "overflow", tail.Replace("i + 4 <= n", "i + 4 <= 9223372036854775807"), mixed, None] do
        check $"inductive range {name}" (fun () ->
            let program = source body $"let a : int array = Array.create 8 1\n    {call}"
            let cache = ["--cache-dir"; Path.Combine(work, name)]
            for flags in [cache; cache; ["--no-cache"; "--jobs"; "2"]] do
                let outcome, doc = compileWith work flags program
                let output = Path.Combine(work, name + ".mlir")
                let rc, stdout, stderr =
                    invoke work (["compile"; Path.Combine(work, "Probe.clef"); "--emit-ir"; "-o"; output] @ flags)
                match upper with
                | Some expected ->
                    accepted 0 2 outcome
                    let bounds =
                        (field "rounds" (field "saturation" doc)).EnumerateArray()
                        |> Seq.collect (fun r -> (field "inferences" r).EnumerateArray())
                        |> Seq.filter (fun step -> (label "inference" step).StartsWith("range-discharge/"))
                        |> Seq.map (number "result")
                        |> Seq.toList
                    require (bounds = [expected]) $"Expected upper bound {expected}, got {bounds}"
                    require (rc = 0 && File.Exists output) $"Valid induction refused {stdout} {stderr}"
                | None ->
                    require (outcome.Accepted && outcome.Pending = 1) $"Unsound induction {outcome}"
                    require (rc = 1 && (stdout + stderr).Contains("[ArrayBoundsUnsettled]") && not (File.Exists output))
                            $"Unproved induction published {rc} {stdout} {stderr}")
    for secret in [false; true] do
        check $"trace through 80 bindings secret={secret}" (fun () ->
            let chain =
                [for i in 1 .. 80 -> $"    let x{i} = x{i - 1}"]
                |> String.concat "\n"
            let arg = if secret then "x80" else "p"
            let body = $"let read (p: int) (x0: int) : int =\n{chain}\n    if {arg} = 1 then 5 else 6\nprove secure (p: int) (a: int) (b: int) =\n    (Trace.of (read p a), Trace.of (read p b))\n    |> Trace.ensureSameBranches"
            let result, _ = compile work (source body "read 2 3")
            if secret then rejected 86 result else accepted 1 0 result)
    for loop in ["while i < 1"; "for k = 0 to 1"] do
        for valid in [true; false] do
            check $"all invariant steps {loop} valid={valid}" (fun () ->
                let predicates =
                    [for i in 0 .. 12 ->
                        if i = 12 && not valid then "        invariant (i = 0)"
                        else $"        invariant (0 >= -{i})"]
                    |> String.concat "\n"
                let program = source "" $"let mutable i = 0\n    {loop} do\n{predicates}\n        i <- i + 1\n    i"
                let outcome = compile work program |> fst
                if valid then accepted 13 0 outcome
                else rejected 19 outcome)
    for write in [true; false] do
        for limit in [4; 5] do
            check $"loop access write={write} limit={limit}" (fun () ->
                let statement = if write then "a.[i] <- i" else "total <- total + a.[i]"
                let program = source "" $"let a : int array = Array.create 4 1\n    let mutable total = 0\n    let mutable i = 0\n    while i < {limit} do\n        decreases ({limit} - i)\n        {statement}\n        i <- i + 1\n    total"
                let cache = ["--cache-dir"; Path.Combine(work, $"loop-{write}-{limit}")]
                for flags in [cache; cache; ["--no-cache"; "--jobs"; "2"]] do
                    let outcome, _ = compileWith work flags program
                    if limit = 4 then accepted 1 2 outcome
                    else require (outcome.Accepted && outcome.Pending = 1) $"Unsound loop proof {outcome}"
                    let output = Path.Combine(work, $"loop-{write}-{limit}.mlir")
                    let path = Path.Combine(work, "Probe.clef")
                    let rc, stdout, stderr = invoke work (["compile"; path; "--emit-ir"; "-o"; output] @ flags)
                    if limit = 4 then require (rc = 0 && File.Exists output) $"Valid loop refused {stdout} {stderr}"
                    else require (rc = 1 && (stdout + stderr).Contains("[ArrayBoundsUnsettled]") && not (File.Exists output))
                                 $"Unproved loop published {rc} {stdout} {stderr}")
    let alternatives first second =
        $"type Cursor = {{ Pos: int }}\nlet pick (a: int array) (flag: bool) : int =\n    let mutable c = {{ Pos = 0 }}\n    if flag then c <- {{ Pos = {first} }} else c <- {{ Pos = {second} }}\n    a.[c.Pos]"
    for effect, body, call in
        [ "read", "let get (a: int array) (i: int) : int = a.[i]", "get a 500000000"
          "write", "let put (a: int array) (i: int) : unit = a.[i] <- 7", "put a 500000000\n    0"
          "bug094b", "let f (a: int array) : int =\n    require (a.Length = 4)\n    let mutable i = 0\n    let m = Array.map (fun x -> (i <- 5000; x)) a\n    a.[i]", "f a"
          "bug116", "type Cursor = { Pos: int; Line: int }\n\nlet skip (c: Cursor) : Cursor = { Pos = c.Pos + 500000000; Line = c.Line }\n\nlet read (a: int array) (c: Cursor) : int =\n    if c.Pos >= 0 && c.Pos < a.Length then\n        let c = skip c\n        a.[c.Pos]\n    else 0", "read a { Pos = 1; Line = 1 }"
          "bug116b", "type Cursor = { Pos: int; Line: int }\n\nlet skip (c: Cursor) : Cursor = { Pos = c.Pos + 500000000; Line = c.Line }\n\nlet sum (a: int array) (start: Cursor) : int =\n    let mutable c = start\n    let mutable n = 0\n    let mutable s = 0\n    if c.Pos >= 0 && c.Pos < a.Length then\n        while n < 2 do\n            decreases (2 - n)\n            s <- s + a.[c.Pos]\n            c <- skip c\n            n <- n + 1\n    s", "sum a { Pos = 1; Line = 1 }"
          "bug117", "let pick (a: int array) (o: int option) (i: int) : int =\n    if i >= 0 && i < a.Length then\n        match o with\n        | Some i -> a.[i]\n        | None -> 0\n    else 0", "pick a (Some 500000000) 1"
          "bug118", "let f (a: int array) (i: int) (j: int) : int =\n    let k =\n        let i = 0\n        if j >= 0 then i else i\n    if a.Length > 0 then a.[i] else k", "f a 500000000 1"
          "stale-guard", "let pick (a: int array) : int =\n    let mutable i = 0\n    let ok = i >= 0 && i < a.Length\n    i <- 5000\n    if ok then a.[i] else 0", "pick a"
          "array-element", "let pick (a: int array) (i: int) : int = a.[i]", "let inputs : int array = Array.create 1 5000\n    pick a inputs.[0]"
          "computed-element", "let pick (a: int array) (i: int) : int = a.[i]", "let inputs = Array.init 1 (fun i -> i + 5000)\n    pick a inputs.[0]"
          "element-product", "let pick (a: int array) (i: int) : int = a.[i]", "pick a (a.[0] * 10)"
          "element-difference", "let pick (a: int array) (i: int) : int = a.[i]", "pick a (a.[0] - 25)"
          "element-negation", "let pick (a: int array) (i: int) : int = a.[i]", "pick a (-a.[0])"
          "element-assignment", "let pick (a: int array) (i: int) : int = a.[i]", "let mutable i = 0\n    i <- a.[0] * 10\n    pick a i"
          "element-wide-mask", "let pick (a: int array) : int =\n    let j = (a.[0] * 7) &&& 7\n    a.[j]", "pick a"
          "element-stale-mask", "let pick (a: int array) : int =\n    let mutable j = a.[0] &&& 3\n    j <- a.[0] * 10\n    a.[j]", "pick a"
          "element-branch-product", "let pick (a: int array) (i: int) : int = a.[i]", "pick a ((if a.[0] = 1 then 5000 else 0) * 2)"
          "minimum", "let pick (a: int array) (i: int) : int = a.[i]", "pick a (min 5000 5001)"
          "maximum", "let pick (a: int array) (i: int) : int = a.[i]", "pick a (max 0 5000)"
          "match-value", "let pick (a: int array) (i: int) : int = a.[i]", "pick a (match a.[0] with | 1 -> 5000 | _ -> 0)"
          "returned-parameter", "let id (k: int) : int = k\nlet pick (a: int array) : int = a.[id 5000]", "let zero = id 0\n    pick a"
          "element-absolute", "let pick (a: int array) (i: int) : int = a.[i]", "pick a (abs (a.[0] * 5000))"
          "negative-min", "let pick (a: int array) (i: int) : int = a.[i]", "pick a (min (-1) 4)"
          "negative-max", "let pick (a: int array) (i: int) : int = a.[i]", "pick a (max (-1) 5000)"
          "negative-write", "let pick (a: int array) : int =\n    let mutable i = 0\n    let b = Array.map (fun x -> (i <- -1; x)) a\n    a.[i]", "pick a"
          "branch-value", "let pick (a: int array) (i: int) : int = a.[i]", "let i = if a.[0] = 1 then 5000 else 0\n    pick a i"
          "first-write", alternatives 5000 1, "pick a true"
          "last-write", alternatives 1 5000, "pick a false" ] do
        check ("refuse failed bounds before emitting " + effect) (fun () ->
            let program = source body $"let a : int array = Array.create 4 1\n    {call}"
            let path = Path.Combine(work, "Probe.clef")
            let output = Path.Combine(work, effect + ".mlir")
            let cache = ["--cache-dir"; Path.Combine(work, effect + "-cache")]
            let design, doc = compileWith work cache program
            require design.Accepted $"Design-time analysis rejected {effect}"
            let evidenceKind = if effect = "negative-min" || effect = "negative-max" || effect = "computed-element" || effect.StartsWith("element-") then "extent-unsettled/" else "bounds-conflict/"
            let conflict =
                (field "rounds" (field "saturation" doc)).EnumerateArray()
                |> Seq.collect (fun r -> (field "inferences" r).EnumerateArray())
                |> Seq.filter (fun step -> (label "inference" step).StartsWith(evidenceKind))
                |> Seq.exactlyOne
            let value = number "result" conflict
            let invalid =
                match effect with
                | "negative-write" -> value = -1
                | _ when evidenceKind = "extent-unsettled/" -> value >= 0
                | _ -> value >= 4
            require (label "consumer" conflict = "proofKernel" && invalid)
                $"Missing out-of-range evidence for {effect}"
            require (design.Pending = 1 && design.Discharged < design.Obligations)
                $"Missing unresolved {effect} during analysis {design}"
            for flags in [cache; ["--no-cache"]] do
                let rc, stdout, stderr = invoke work (["compile"; path; "--emit-ir"; "-o"; output] @ flags)
                require (rc = 1 && (stdout + stderr).Contains("error[CCS8483] [ArrayBoundsUnsettled]") && not (File.Exists output))
                    $"Failed bound published for {effect} with {flags}, exit {rc} {stdout} {stderr}")
    for expr in ["(a.[0] * 7) &&& 3"; "3 &&& (a.[0] * 7)"] do
        check ("masked index " + expr) (fun () ->
            let body = $"let pick (a: int array) : int =\n    let j = {expr}\n    let k = j\n    a.[k]"
            let result, doc = compile work (source body "let xs : int array = Array.create 4 1\n    pick xs")
            accepted 0 2 result
            let proof =
                (field "rounds" (field "saturation" doc)).EnumerateArray()
                |> Seq.collect (fun r -> (field "inferences" r).EnumerateArray())
                |> Seq.filter (fun step -> (label "inference" step).StartsWith("mask-discharge/"))
                |> Seq.exactlyOne
            let extent = "extent/" + (label "inference" proof).Split('/').[1]
            require (number "result" proof = 3 && label "consumer" proof = "proofKernel" &&
                     ((field "inputs" proof).EnumerateArray() |> Seq.exists (fun x -> x.GetString() = extent)))
                "Missing mask bound or extent dependency")
    check "return dependencies distinguish actuals of the same function" (fun () ->
        let body = "type Slot =\n    | Low = 0\n    | High = 3\nlet asIndex (s: Slot) : int = int s\nlet read (a: int array) : int = a.[asIndex Slot.Low] + a.[asIndex Slot.High]"
        let result, doc = compile work (source body "let a : int array = Array.create 4 1\n    read a")
        accepted 0 2 result
        let indices =
            (field "rounds" (field "saturation" doc)).EnumerateArray()
            |> Seq.collect (fun r -> (field "inferences" r).EnumerateArray())
            |> Seq.filter (fun step -> (label "inference" step).StartsWith("extent-discharge/"))
            |> Seq.map (number "result") |> Set.ofSeq
        require (indices = set [0;3]) $"Lost returned values {indices}")
    check "immutable aliases retain a closed extent" (fun () ->
        let body = "let id (a: int array) : int array = a\nlet get (a: int array) (i: int) : int =\n    let b = id a\n    let j = i\n    b.[j]"
        let result, doc = compile work (source body "let xs : int array = Array.create 4 1\n    get xs 3")
        let steps =
            (field "rounds" (field "saturation" doc)).EnumerateArray()
            |> Seq.collect (fun r -> (field "inferences" r).EnumerateArray())
            |> Seq.toList
        let one prefix = steps |> Seq.filter (fun step -> (label "inference" step).StartsWith(prefix: string)) |> Seq.exactlyOne
        let extent, proof = one "extent/", one "extent-discharge/"
        require (label "consumer" extent = "analysis" && number "result" extent = 4 &&
                 label "consumer" proof = "proofKernel" && number "result" proof = 3 &&
                 ((field "inputs" proof).EnumerateArray() |> Seq.exists (fun x -> x.GetString() = label "inference" extent)))
            "The proof lost the length or the resolved index"
        accepted 0 1 result)
    for guard in
        [ "let ok = i >= 0 && i < a.Length\n    if ok then a.[i] else 0"
          "if (i >= 0 && i < a.Length) = true then a.[i] else 0"
          "if false <> (i >= 0 && i < a.Length) then a.[i] else 0"
          "match i >= 0 && i < a.Length with\n    | true -> a.[i]\n    | false -> 0" ] do
        check ("equivalent guards " + guard) (fun () ->
            let body = $"let get (a: int array) (i: int) : int =\n    {guard}"
            let result, _ = compile work (source body "0")
            accepted 0 1 result)
    check "conjunction beyond the original work vector" (fun () ->
        let predicates = String.concat " && " (List.replicate 150 "i >= 0" @ ["i < a.Length"])
        let body = $"let get (a: int array) (i: int) : int =\n    if {predicates} then a.[i] else 0"
        let result, _ = compile work (source body "0")
        accepted 0 1 result)
    check "transparent helper guards the index" (fun () ->
        let body = "let inRange (i: int) (n: int) : bool = i >= 0 && i < n\nlet get (a: int array) (i: int) : int = if inRange i a.Length then a.[i] else 0"
        let result, _ = compile work (source body "0")
        accepted 0 1 result)

/// @spec-test: rule.contract.pure@0031, rule.saturation.authority@0239, rule.saturation.unbounded@0239
let purityClosure work check =
    let chain =
        [ for i in 1..80 -> $"let test{i} (n: int) : bool = test{i-1} n" ]
        |> String.concat "\n"
    let program effect useSite =
        source $"let test0 (n: int) : bool =\n    {effect}n >= 0\n{chain}\n{useSite}" "0"
    let predicate = "let checked (n: int) : int =\n    require (test80 n)\n    n"
    check "deep pure contract helper" (fun () ->
        compile work (program "" predicate) |> fst |> accepted 1 0)
    check "deep invariant helper" (fun () ->
        compile work (program "" "type R : struct = { N: int } invariant (test80 N)") |> fst |> accepted 0 0)
    check "purity failure invalidates replay before proof" (fun () ->
        let cache = ["--cache-dir"; Path.Combine(work, "purity-cache")]
        let run effect = compileWith work cache (program effect predicate) |> fst
        run "" |> accepted 1 0
        let rejected = run "Console.writeln \"effect\"\n    "
        require (not rejected.Accepted && rejected.Errors = [("CCS8480", 86)] && rejected.Proved = 0)
            $"Wrong standing for effectful helper chain {rejected}"
        run "" |> accepted 1 0)

/// @spec-test: rule.saturation.unbounded@0239, rule.array.zero-create.zero-inhabited@0216
let zeroLayouts work check =
    for condition, holds in ["b.Val >= 0", true; "0 <= b.Val", true; "b.Val <> 0", false; "b.Val = 1", false] do
        check $"logical zero with invariant {condition}" (fun () ->
            let body = $"type Box : struct = {{ Val: int }} invariant fun b -> {condition}"
            let result, _ = compile work (source body "let xs = Array.zeroCreate<Box> 2\n    xs.Length")
            if holds then accepted 1 1 result
            else require (not result.Accepted && result.Refuted = 1 && List.contains ("CCS8530", 5) result.Errors) $"Missing zero proof failure {result}")
    let nest invariant =
        let fields =
            [ for i in 1..30 -> $"type D{i} : struct = {{ Field{i} : D{i-1} }}" ]
            |> String.concat "\n"
        source $"type D0 : struct = {{ N: int }}{invariant}\n{fields}"
               "let items : D30 array = Array.zeroCreate 1\n    items.Length"
    check "nested zero-inhabited layout" (fun () -> compile work (nest "") |> fst |> accepted 0 1)
    check "nested nonzero invariant" (fun () ->
        let result, _ = compile work (nest " invariant (N <> 0)")
        require (not result.Accepted && result.Errors = [("CCS8530", 35)])
            $"Nonzero invariant lost at depth 30 {result}")

/// @spec-test: rule.saturation.identity@0239, rule.saturation.unbounded@0239, rule.saturation.revision@0239
let theoremFrontier work check =
    let chain prefix cut =
        let parameters = [for i in 0..34 -> $"({prefix}{i}: int)"] |> String.concat " "
        let edges =
            [ for i in 0..33 do
                  if i = cut then yield $"{prefix}{i+1} <= {prefix}{i}"
                  else yield $"{prefix}{i} <= {prefix}{i+1}"
              yield $"{prefix}0 >= 0"
              yield $"{prefix}34 <= 100" ]
            |> String.concat " && "
        $"let {prefix} {parameters} : int =\n    require ({edges})\n    prove ({prefix}0 + 1 <= {prefix}34 + 1)\n    0\n"
    let build cut = source (chain "aa" -1 + chain "bb" cut) "0"
    check "replay across a 35-vertex relation component" (fun () ->
        let result, doc = compile work (build -1)
        accepted 4 0 result
        let tables = field "proofTables" (field "summary" doc)
        require (number "cacheHits" tables > 0) "Renamed component lost its proof candidate")
    check "changed bridge invalidates theorem replay" (fun () ->
        let cache = ["--cache-dir"; Path.Combine(work, "bridge")]
        let run cut = compileWith work cache (build cut) |> fst
        run -1 |> accepted 4 0
        run 14 |> rejected 8
        run -1 |> accepted 4 0)

/// @spec-test: rule.saturation.identity@0239, rule.saturation.closure@0239, rule.index.required@0062
let genericExtents work check =
    for expression, length in ["Array.rev xs", 2; "Array.append xs xs", 4] do
        for wrapped in [false; true] do
            check $"specialized return {expression} through wrapper {wrapped}" (fun () ->
                let helper = if wrapped then $"let apply (xs: int array) : int array = {expression}" else ""
                let call = if wrapped then "apply xs" else expression
                let program index = source helper $"let xs = [1; 2]\n    let ys = {call}\n    ys.[{index}]"
                let cache = ["--cache-dir"; Path.Combine(work, "specializations")]
                for flags in [["--no-cache"]; cache; cache; ["--no-cache"; "--jobs"; "2"]] do
                    let commit index =
                        let result, _ = compileWith work flags (program index)
                        let path = Path.Combine(work, Guid.NewGuid().ToString() + ".mlir")
                        let rc, stdout, stderr =
                            invoke work (["compile"; Path.Combine(work, "Probe.clef"); "--emit-ir"; "-o"; path] @ flags)
                        require (result.Accepted && result.Violated = 0 && result.Proved = result.Contracts)
                            $"Unexpected design-time failure {result}"
                        if index < length then
                            require (rc = 0 && File.Exists path) $"Lost the selected branch {stdout} {stderr}"
                        else
                            require (rc = 1 && (stdout + stderr).Contains("[ArrayBoundsUnsettled]") && not (File.Exists path))
                                $"Unproved access to {expression} emitted {flags}"
                        result
                    let good = commit (length - 1)
                    let bad = commit length
                    require (good.Obligations = bad.Obligations && good.Pending + 1 = bad.Pending &&
                             good.Discharged = bad.Discharged + 1) $"Index standing failed to change {good} {bad}")

/// @spec-test: rule.saturation.unbounded@0239, rule.saturation.closure@0239
let autoClosure work check =
    check "proof chain across lemma mask words" (fun () ->
        let indices = [0..69]
        let lemmas =
            indices
            |> List.map (fun i ->
                $"let f{i} (x: int) : int = if x > 0 then x else -1\nprove l{i} (x: int) =\n    require (x > 0)\n    ensure (f{i} x > 0)")
            |> String.concat "\n"
        let goal = indices |> List.fold (fun arg i -> $"f{i} ({arg})") "a"
        let program = source $"{lemmas}\nprove all (a: int) =\n    require (a > 0)\n    ensure ({goal} > 0)" "0"
        let cache = ["--cache-dir"; Path.Combine(work, "lemma-chain")]
        for flags in [["--no-cache"]; cache; cache; ["--no-cache"; "--jobs"; "2"]] do
            compileWith work flags program |> fst |> accepted 142 0)

/// @spec-test: rule.saturation.unbounded@0239, rule.saturation.identity@0239, rule.saturation.revision@0239
let rewriteClosure work check =
    let nest variables =
        List.foldBack (fun x inner -> $"f {x} (g {x} ({inner}))") variables "z"
    let prefix =
        "let h (x: int) : int = if x > 0 then 1 else -1\n" +
        "let g (x: int) (y: int) : int = x + y\nlet f (x: int) (v: int) : int = v - x\n"
    for count, width in [60, 1; 0, 4; 60, 4] do
        check $"rewrite after {count} equalities with {width + 1} binders" (fun () ->
            let padding =
                [1..count] |> List.map (fun i -> $"prove k{i} (x: int) =\n    ensure (x + 0 = x)\n") |> String.concat ""
            let vars = ['a'..'d'] |> List.take width
            let parameters = vars @ ['z'] |> List.map (fun x -> $"({x}: int)") |> String.concat " "
            let rule = $"prove cancel {parameters} =\n    ensure ({nest vars} = z)\n"
            let goal = nest (vars @ vars)
            let program term =
                source (prefix + padding + rule +
                        "let test (a: int) (b: int) (c: int) (d: int) (e: int) (z: int) : int =\n" +
                        $"    prove (h ({term}) = h z)\n    0") "0"
            let cache = ["--cache-dir"; Path.Combine(work, $"rewrite-{count}-{width}")]
            for flags in [["--no-cache"]; cache; cache; ["--no-cache"; "--jobs"; "2"]] do
                compileWith work flags (program goal) |> fst |> accepted (count + 2) 0
                let mismatch = "f e" + goal.Substring(3)
                compileWith work flags (program mismatch) |> fst |> rejected (8 + 2 * count))

/// @spec-test: rule.index.required@0062, rule.saturation.dependencies@0239, rule.enforcement.static.unknown.rejected@0013
let externalExtents work check =
    for name, helper, setup, term, guard in
        [ "entry", "", "", "args.[10].Length", "args.Length > 10"
          "alias", "", "let xs = args\n    ", "xs.[10].Length", "args.Length > 10"
          "call", "let get (xs: string array) (n: int) : int = xs.[n].Length", "", "get args 10", "args.Length > 10"
          "allocation", "", "let xs = Array.create args.Length 0\n    ", "xs.[0]", "args.Length > 0"
          "reverse", "", "", "args.[args.Length - 1].Length", "args.Length > 0" ] do
        check $"external extent via {name}" (fun () ->
            let cache = ["--cache-dir"; Path.Combine(work, $"external-{name}")]
            for flags in [["--no-cache"]; cache; cache; ["--no-cache"; "--jobs"; "2"]] do
                for safe in [true; false] do
                    let access = if safe then $"if {guard} then {term} else 0" else term
                    let program = $"module Probe\n{helper}\n[<EntryPoint>]\nlet main (args: string array) : int =\n    {setup}{access}\n"
                    let result, doc = compileWith work flags program
                    let output = Path.Combine(work, Guid.NewGuid().ToString() + ".mlir")
                    let rc, stdout, stderr =
                        invoke work (["compile"; Path.Combine(work, "Probe.clef"); "--emit-ir"; "-o"; output] @ flags)
                    if safe then
                        accepted 0 1 result
                        require (rc = 0 && File.Exists output) $"Guarded {name} {flags} {stdout} {stderr}"
                    else
                        require (result.Accepted && result.Pending = 1 && result.Violated = 0) $"Lost unknown {name} {result}"
                        require ((field "saturation" doc).GetRawText().Contains("extent-unsettled/"))
                            $"Missing dependency on external input for {name}"
                        require (rc = 1 && (stdout + stderr).Contains("[ArrayBoundsUnsettled]") && not (File.Exists output))
                            $"Unproved {name} reached emission {flags} {stdout} {stderr}")

/// @spec-test: rule.read.evaluated-where-passed@0063, rule.effect.evaluated-where-passed@0064
/// @spec-test: rule.saturation.identity@0239, rule.saturation.revision@0239, rule.require.obligation@0038
let argumentValues work check =
    let need = "let need (x: int) (y: int) : int =\n    require (x > 0)\n    x"
    let give = "let give (x: int) (y: int) : int =\n    ensure fun r -> r = x\n    x"
    let body = "let give (x: int) (y: int) : int = x"
    let item x y = $"let a : int array = Array.zeroCreate 1\n    a.[0] <- {x}\n    need a.[0] (a.[0] <- {y}; 1)"
    let throughAlias x y = $"let mutable n = {x}\n    let f = need\n    f n (n <- {y}; n)"
    let actual x y = $"let mutable n = {x}\n    need n (n <- {y}; n)"
    let returned x = $"let mutable n = 0\n    let k = give n (n <- 1; 1)\n    prove (k = {x})\n    k"
    for name, good, bad, line in
        [ "precondition", source need (actual 1 0), source need (actual 0 1), 8
          "element", source need (item 1 0), source need (item 0 1), 9
          "alias", source need (throughAlias 1 0), source need (throughAlias 0 1), 9
          "unfolding", source body (returned 0), source body (returned 1), 7
          "postcondition", source give (returned 0), source give (returned 1), 9 ] do
        check $"argument read before write in {name}" (fun () ->
            let cache = ["--cache-dir"; Path.Combine(work, $"argument-{name}")]
            for flags in [["--no-cache"]; cache; cache; ["--no-cache"; "--jobs"; "2"]] do
                let result, doc = compileWith work flags good
                accepted (if name = "unfolding" then 1 else 2) 0 result
                require ((field "saturation" doc).GetRawText().Contains("argument-value/"))
                    $"Missing snapshot evidence for {name}"
                compileWith work flags bad |> fst |> rejected line)
    check "the fill expression cannot change the allocation length" (fun () ->
        let program n = source "" $"let mutable n = {n}\n    let a = Array.create n (n <- 2; 1)\n    a.[1]"
        compile work (program 2) |> fst |> accepted 0 2
        let bad, _ = compile work (program 0)
        require (not bad.Accepted && bad.Errors |> List.contains ("CCS8350", 7)) $"Lost the allocation length {bad}")
    check "store uses the index captured before RHS mutation" (fun () ->
        let program i j = source "" $"let mutable i = {i}\n    let xs : int array = Array.zeroCreate 1\n    xs.[i] <- (i <- {j}; 3)\n    0"
        let cache = ["--cache-dir"; Path.Combine(work, "store-index")]
        for flags in [["--no-cache"]; cache; cache; ["--no-cache"; "--jobs"; "2"]] do
            compileWith work flags (program 0 1) |> fst |> accepted 0 2
            let bad, _ = compileWith work flags (program 1 0)
            require (not bad.Accepted && bad.Violated > 0 && bad.Errors |> List.contains ("CCS8350", 7))
                $"RHS changed the index proof {bad}")
    check "argument value at native execution" (fun () ->
        let binary = Path.Combine(work, if OperatingSystem.IsWindows() then "Argument.exe" else "argument")
        let path = Path.Combine(work, "Argument.clef")
        File.WriteAllText(path, source give (returned 0))
        let rc, output, errors = invoke work ["compile"; path; "--no-cache"; "-o"; binary]
        require (rc = 0) $"Argument lowering failed {output} {errors}"
        use child = Process.Start(ProcessStartInfo(binary, WorkingDirectory = work, UseShellExecute = false))
        child.WaitForExit()
        require (child.ExitCode = 0) $"Result came from the later write, exit {child.ExitCode}")

/// @spec-test: rule.signature.conformance@0162, rule.saturation.dependencies@0239, rule.saturation.equivalence@0239
let signatureClosure work check =
    let program rhs = $"""signature Join<'T> =
    val join : 'T -> 'T -> 'T
    prove law (a: 'T) (b: 'T) (c: 'T)
        ensure (join a (join b c) = {rhs})
end

module Sum : Join<int> =
    let join (x: int) (y: int) : int = x + y
    prove law (x: int) (y: int) (z: int) =
        ensure (join x (join y z) = join (join x y) z)
        ()

let main () : int = 0
"""
    check "signature clauses share resolved effects under binder renaming" (fun () ->
        let cache = ["--cache-dir"; Path.Combine(work, "signature")]
        for flags in [["--no-cache"]; cache; cache; ["--no-cache"; "--jobs"; "2"]] do
            let result, doc = compileWith work flags (program "join (join a b) c")
            accepted 1 0 result
            require (not ((field "saturation" doc).GetRawText().Contains("argument-value/")))
                "Pure nested signature call introduced a write snapshot"
            let bad, _ = compileWith work flags (program "join (join a b) a")
            require (not bad.Accepted && bad.Errors = [("CCS8460", 4)]) $"False signature law {bad}")

/// @spec-test: rule.saturation.equivalence@0239, rule.saturation.delta@0239, rule.saturation.unbounded@0239
let branchClosure work check =
    let names = [for i in 0 .. 11 -> $"a{i}"]
    let parameters = names |> List.map (fun name -> $"({name}: int)") |> String.concat " "
    for op in [">="; "<="] do
        for assignment in [false; true] do
            let binding = if assignment then "let mutable r = 0\n    r <-" else "let r ="
            let program order omit =
                let premises =
                    order |> List.collect (fun name ->
                        [ yield $"x {op} {name}"
                          if not omit || name <> "a11" then yield $"y {op} {name}" ])
                    |> String.concat " && "
                source $"let pick (flag: bool) (x: int) (y: int) {parameters} : int =\n    require ({premises})\n    {binding} if flag then x else y\n    prove (r {op} a11)\n    r" "0"
            check $"branch join {op} with twelve partners and assignment={assignment}" (fun () ->
                for order in [names; List.rev names] do
                    compile work (program order false) |> fst |> accepted 2 0
                    compile work (program order true) |> fst |> rejected (if assignment then 6 else 5))

/// @spec-test: rule.mutable-storage.reads-same-value@0040, rule.saturation.dependencies@0239, rule.saturation.unbounded@0239
let zeroStorage work check =
    let program action = source "" $"let a : int array = Array.zeroCreate 100000\n    {action}\n    0"
    for name, action in
        [ "constant", "prove (a.[99999] = 0)"
          "local", "let i = 99999\n    prove (a.[i] = 0)"
          "disjoint", "a.[0] <- 1\n    prove (a.[99999] = 0)" ] do
        check $"sparse initialized array {name}" (fun () ->
            compile work (program action) |> fst |> accepted 1 2)
    for name, write in
        [ "direct", "a.[99999] <- 1"
          "alias", "let b = a\n    b.[99999] <- 1"
          "tuple", "let pair = (a, 0)\n    let (b, n) = pair\n    b.[99999] <- 1"
          "conditional", "let b = if a.Length > 0 then a else Array.zeroCreate 100000\n    b.[99999] <- 1"
          "closure", "let set () = a.[99999] <- 1\n    set ()" ] do
        check $"initialized array after {name} write" (fun () ->
            let line = 6 + write.Split('\n').Length
            compile work (program (write + "\n    prove (a.[99999] = 0)")) |> fst |> rejected line
            compile work (program ("let i = 99999\n    " + write + "\n    prove (a.[i] = 0)")) |> fst |> rejected (line + 1))

/// @spec-test: rule.saturation.delta@0239, rule.saturation.unbounded@0239, rule.width-inference.from-range@0170
let widthClosure work check =
    check "more than 1024 local bindings do not fabricate a view mismatch" (fun () ->
        let locals = [for i in 1 .. 1100 -> $"    let x{i} = {i}"] |> String.concat "\n"
        compile work (source $"let many () : int =\n{locals}\n    x1100" "many ()")
        |> fst |> accepted 0 0)
    check "wide element forces a reverse chain of carriers through closure" (fun () ->
        let functions =
            [ yield "let pass0 (a: int array) : int array = a"
              for i in 1 .. 145 do
                  yield $"let pass{i} (a: int array) : int array = pass{i - 1} a" ]
            |> String.concat "\n"
        let program = source functions "let a : int array = Array.zeroCreate 2\n    let b = pass145 a\n    b.[1] <- 65537\n    if b.[1] = 65537 then 0 else 1"
        let outcome, json = compile work program
        accepted 0 4 outcome
        let depths = Dictionary<string,int>()
        for round in (field "rounds" (field "saturation" json)).EnumerateArray() do
            let step = (field "inferences" round).[0]
            let id = label "inference" step
            if id.StartsWith("wide-carrier/") then
                let depth =
                    match (field "inputs" step).EnumerateArray() |> Seq.map _.GetString() |> Seq.tryFind depths.ContainsKey with
                    | Some parent -> depths.[parent] + 1
                    | None -> 1
                depths.Add(id, depth)
        require (depths.Count > 0 && Seq.max depths.Values > 128) "Missing propagation through the chain"
        let path = Path.Combine(work, "Width.clef")
        let binary = Path.Combine(work, if OperatingSystem.IsWindows() then "Width.exe" else "width")
        File.WriteAllText(path, program)
        let rc, output, errors = invoke work ["compile"; path; "--no-cache"; "-o"; binary]
        require (rc = 0) $"Carrier lowering failed {output} {errors}"
        use child = Process.Start(ProcessStartInfo(binary, WorkingDirectory = work, UseShellExecute = false))
        child.WaitForExit()
        require (child.ExitCode = 0) "The wide element was truncated")

/// @spec-test: rule.saturation.dependencies@0239, rule.saturation.identity@0239, rule.saturation.projection@0239
/// @spec-test: rule.index.required@0062, rule.enforcement.static.unknown.rejected@0013
let recordBounds work check =
    let helper = "type Box = { A: int array }\nlet read (b: Box) (i: int) : int = b.A.[i]"
    let first = "read { A = Array.zeroCreate 1 } 0"
    let snapshot = helper.Replace("b.A.[i]", "\n    let a = b.A\n    a.[i]")
    let inherited = "type Box = { A: int array; V: int }"
    let changed = helper.Replace("{ A:", "{ mutable A:")
    for name, decl, body in
        [ "local", snapshot, $"{first} + read {{ A = Array.zeroCreate 2 }} 2"
          "inherited", inherited, "let b = { A = Array.zeroCreate 1; V = 0 }\n    let c = { b with V = 2 }\n    c.A.[1]"
          "mutable", changed, "let b = { A = Array.zeroCreate 2 }\n    let c = b\n    c.A <- Array.zeroCreate 1\n    read b 1"
          "direct", changed, "let b = { A = Array.zeroCreate 2 }\n    let c = b\n    c.A <- Array.zeroCreate 1\n    b.A.[1]" ] do
        check $"unsettled record access through {name}" (fun () ->
            let cache = ["--cache-dir"; Path.Combine(work, $"record-{name}")]
            for flags in [["--no-cache"]; cache; cache; ["--no-cache"; "--jobs"; "2"]] do
                let result, _ = compileWith work flags (source decl body)
                require (result.Accepted && result.Pending > 0) $"Missing record obligation {name} {result}"
                let output = Path.Combine(work, Guid.NewGuid().ToString() + ".mlir")
                let rc, stdout, stderr = invoke work (["compile"; Path.Combine(work, "Probe.clef"); "--emit-ir"; "-o"; output] @ flags)
                require (rc = 1 && (stdout + stderr).Contains("[ArrayBoundsUnsettled]") && not (File.Exists output))
                    $"Unproved access emitted {name} {stdout} {stderr}")
    for name, program in
        [ "alias", fun i -> $"let b = {{ A = Array.zeroCreate 2 }}\n    let c = b\n    read c {i}"
          "copy", fun i -> $"let b = {{ A = Array.zeroCreate 3 }}\n    let c = {{ b with A = Array.zeroCreate 2 }}\n    read c {i}"
          "pair", fun i -> $"{first} + read {{ A = Array.zeroCreate 2 }} {i}"
          "reverse", fun i -> $"read {{ A = Array.zeroCreate 2 }} {i} + {first}" ] do
        check $"record array bound through {name}" (fun () ->
            let cache = ["--cache-dir"; Path.Combine(work, $"record-{name}")]
            for flags in [["--no-cache"]; cache; cache; ["--no-cache"; "--jobs"; "2"]] do
                for i in [1;2] do
                    let outcome, doc = compileWith work flags (source helper (program i))
                    let output = Path.Combine(work, Guid.NewGuid().ToString() + ".mlir")
                    let rc, stdout, stderr = invoke work (["compile"; Path.Combine(work, "Probe.clef"); "--emit-ir"; "-o"; output] @ flags)
                    if i = 1 then
                        accepted 0 2 outcome
                        require (rc = 0 && File.Exists output) $"Safe {name} failed {stdout} {stderr}"
                    else
                        require (outcome.Accepted && outcome.Pending = 1) $"Lost unresolved field access {name} {outcome}"
                        require (rc = 1 && (stdout + stderr).Contains("[ArrayBoundsUnsettled]") && not (File.Exists output))
                            $"Field access escaped {name} {stdout} {stderr}"
                    if name = "pair" || name = "reverse" then
                        let trace = (field "saturation" doc).GetRawText()
                        require (Regex.Matches(trace, "\"inference\":\"caller-index/").Count = 2) $"Missing call dependencies {name}")

/// @spec-test: rule.saturation.unbounded@0239, rule.require.obligation@0038, rule.saturation.evidence@0239
let contractGrowth work check =
    check "contract fanout and a late refutation across growth" (fun () ->
        let premises = [for n in 1..120 -> $"    require (x >= {n})"] |> String.concat "\n"
        let helper = $"let pos (x: int) : int =\n{premises}\n    x"
        let calls = [for n in 1..109 -> $"let p{n} = pos 121"] |> String.concat "\n    "
        let program last = source helper $"{calls}\n    pos {last}"
        let cache = ["--cache-dir"; Path.Combine(work, "growth")]
        for flags in [["--no-cache"]; cache; cache; ["--no-cache"; "--jobs"; "2"]] do
            let result, doc = compileWith work flags (program 121)
            let expected = 111 * 120
            accepted expected 0 result
            let events =
                (field "rounds" (field "saturation" doc)).EnumerateArray()
                |> Seq.collect (fun round -> (field "inferences" round).EnumerateArray())
                |> Seq.filter (fun step -> (label "inference" step).StartsWith("contract/"))
                |> Seq.map (fun step -> (field "inputs" step).GetRawText())
                |> Set.ofSeq
            require (events.Count = expected && result.Contracts = expected) $"Incomplete contract evidence {events.Count} {result}"
            let bad, _ = compileWith work flags (program 119)
            rejected 235 bad
            require (bad.Contracts = expected && bad.Refuted = 1) $"Lost final premise {bad}")

/// @spec-test: rule.access-kind.narrowing-only@0145, rule.access-kind.transitive-projection@0145
/// @spec-test: rule.saturation.unbounded@0239, rule.saturation.dependencies@0239
let accessClosure work check =
    // A read-only alias must retain its permission past the old local table boundary.
    for count in [1; 300] do
        check $"read-only projection after {count} unrelated bindings" (fun () ->
            let locals = [for n in 1..count -> $"    let p{n} = {n}"] |> String.concat "\n"
            let body ty = $"let mutate (a: {ty}) : unit =\n{locals}\n    let alias = a\n    alias.[0] <- 99"
            let bad, _ = compile work (source (body "inref<int array>") "0")
            require (bad.Errors = [("CCS8020", count + 4)]) $"Lost ReadOnly through a local alias {bad}"
            let good, _ = compile work (source (body "int array") "0")
            require good.Accepted $"Writable alias rejected {good}")
    for count in [1;60;65] do
        check $"forwarded write at parameter {count + 1}" (fun () ->
            let args = [for n in 1..count -> string n] |> String.concat " "
            let pars = [for n in 1..count -> $"(p{n}: int)"] |> String.concat " "
            let body rhs =
                $"let setter {pars} (dst: int array) : int =\n    {rhs}\nlet relay (a: int array) : int = setter {args} a\nlet test (a: inref<int array>) : int = relay a"
            let bad, _ = compile work (source (body "dst.[0] <- 1\n    0") "0")
            require (bad.Errors = [("CCS8022", 6)]) $"Missing write effect {bad}"
            let good, _ = compile work (source (body "dst.Length") "0")
            require good.Accepted $"Read-only forwarding rejected {good}")
    for binding, line in
        ["let x = if flag then a else b", 5
         "let mutable x = b\n    if flag then x <- a", 6
         "let x = match flag with | true -> a | false -> b", 5] do
        check $"write through {binding}" (fun () ->
            let body = $"let setter (a: int array) (b: int array) (flag: bool) : unit =\n    {binding}\n    x.[0] <- 1\nlet test (a: inref<int array>) : unit = setter a (Array.zeroCreate 1) true"
            let bad, _ = compile work (source body "0")
            require (bad.Errors = [("CCS8022", line)]) $"Missing joined write {bad}")
    check "indirect write through either conditional target" (fun () ->
        let program left right =
            let body = $"let setter (x: int array) : int =\n    x.[0] <- 5\n    0\nlet reader (x: int array) : int = x.Length\nlet test (a: inref<int array>) (f: bool) : int =\n    let g = if f then {left} else {right}\n    g a"
            source body "0"
        for left,right in ["setter","reader"; "reader","setter"] do
            let bad, _ = compile work (program left right)
            require (bad.Errors = [("CCS8022", 8)]) $"Lost indirect target {bad}"
        let good, _ = compile work (program "reader" "reader")
        require good.Accepted $"Read-only target set rejected {good}")

/// @spec-test: rule.saturation.identity@0239, rule.saturation.equivalence@0239
let symbolicKeys work check =
    // These literals used to produce exactly the same symbolic keys as x
    // at the corresponding declaration offsets. For y = 0, choose x with
    // a bit set that is absent from the literal.
    for offset, literal in [25, 3220506548234224692L; 27, 4331513271229779306L; 29, 998493102243115464L
                            31, 2109499825238670078L; 33, 7664533440216443148L; 34, 107671487854999261L] do
        check $"absorption rejects a colliding integer at binder {offset}" (fun () ->
            let spaces = String.replicate (offset - 23) " "
            let probe operand = source $"let test{spaces}(x: int) (y: int) : int =\n    prove ((({operand} ||| y) &&& x) = x)\n    0" "0"
            require ((probe "x").IndexOf("x:", StringComparison.Ordinal) + 1 = offset) "shifted collision fixture"
            accepted 1 0 (compile work (probe "x") |> fst)
            rejected 3 (compile work (probe (string literal)) |> fst))
    check "polynomial growth and a late differing coefficient" (fun () ->
        let left = [for n in 1..8 -> $"a{n}"]
        let right = [for n in 1..7 -> $"b{n}"]
        let args = left @ right |> List.map (fun name -> $"({name}: int)") |> String.concat " "
        let sum = String.concat " + "
        let expanded = [for x in left do for y in right -> $"{x} * {y}"] |> sum
        let program extra = source $"let test {args} : int =\n    prove (({sum left}) * ({sum right}) = {expanded}{extra})\n    0" "0"
        accepted 1 0 (compile work (program "") |> fst)
        rejected 3 (compile work (program " + 1") |> fst))

    check "a wide inequality retains every premise term" (fun () ->
        let names = [for i in 1..18 -> $"v{i}"]
        let args = names |> List.map (fun name -> $"({name}: int)") |> String.concat " "
        let sum = String.concat " + " names
        let signature = $"let f {args} (bound: int) (extra: int) : int ="
        let program offset =
            source $"{signature}\n    require (({sum}) + extra <= bound && extra >= 1)\n    prove (({sum}) + {offset} < bound)\n    0" "0"
        accepted 2 0 (compile work (program 0) |> fst)
        rejected 4 (compile work (program 1) |> fst)
        let stale =
            source $"{signature}\n    let mutable z = v18\n    if ({sum}) + z + extra <= bound && extra >= 1 then\n        z <- z + 1\n        prove (({sum}) + z < bound)\n        0\n    else 0" "0"
        rejected 6 (compile work stale |> fst))
    for modulus in [17; 257] do
        check $"nonzero remainder excluded modulo {modulus}" (fun () ->
            let program extra =
                source $"let f (x: int) (y: int) (z: int) : int =\n    require (x %% {modulus} = 0 && y %% {modulus} = 0 && z = x + y)\n    prove ((z + {extra}) %% {modulus} = 0)\n    0" "0"
            accepted 2 3 (compile work (program 0) |> fst)
            rejected 4 (compile work (program 1) |> fst))
    check "correlated rounding across more than eight sites" (fun () ->
        let sum = [1..14] |> List.fold (fun expr _ -> $"({expr} + 0.1)") "x"
        let program epsilon =
            source $"let test (x: float) (y: float) : int =\n    require (0.0 <= x && x <= 1.0 && 0.0 <= y && y <= 1.0)\n    prove (abs ((({sum} + y) - {sum}) - y) <= {epsilon})\n    0" "0"
        accepted 2 0 (compile work (program "1.0e-15") |> fst)
        rejected 4 (compile work (program "0.0") |> fst))
    // @spec-test: rule.width-inference.no-silent-overflow@0234, rule.saturation.equivalence@0239
    for expr, arg, fits in
        [ "x + 1", "9223372036854775807", false
          "x + 1", "9223372036854775806", true
          "x - 2", "(-9223372036854775807)", false
          "x * x", "4294967296", false
          "x * (-2)", "(-4611686018427387904)", false
          "x * (-2)", "4611686018427387904", true
          "x * 2", "(-4611686018427387905)", false
          "x / (-1)", "(-9223372036854775807 - 1)", false
          "if x < 9223372036854775807 then x + 1 else x", "9223372036854775807", true
          "if false then x - 2 else x", "(-9223372036854775807)", true ] do
        check $"signed carrier {expr} at {arg}" (fun () ->
            let result, json = compile work (source $"let f (x: int) : int = {expr}" $"f {arg}")
            if fits then accepted 0 0 result
            else
                require (not result.Accepted && result.Errors = [("CCS8012", 2)]) $"expected range failure {result}"
                require ((field "saturation" json).GetRawText().Contains("carrier-overflow/")) "missing overflow evidence")
    check "a retained overflow check observes the original operand" (fun () ->
        let probe guard =
            let program = source $"let f (x: int) : int = check ({guard}) then 1 else 99" "f 9223372036854775807"
            compile work program |> fst
        for guard in ["x + 1 > x"; "x < 1 + x"] do
            let result = probe guard
            require (result.Accepted && result.Pending = 1 && result.Discharged = 0) $"lost the runtime guard {result}"
        for guard in ["x + 1 > 0"; "x + 1 = x"] do
            let result = probe guard
            require (not result.Accepted && result.Errors = [("CCS8012", 2)]) $"unguarded overflow {result}")
    check "progress after a nested loop requires a live snapshot" (fun () ->
        let program step =
            source $"let test (n: int) (advance: bool) : int =\n    let mutable i = 0\n    while i < n do\n        prove (i >= 0)\n        let s = i\n        while i < n && advance do\n            i <- i + 1\n        let len = i - s\n        if len > 0 then ()\n        else\n            {step}\n    i" "0"
        accepted 1 0 (compile work (program "i <- i + 1") |> fst)
        // At n = Int64.MaxValue, a second unguarded step can wrap.
        rejected 5 (compile work (program "i <- i + 1; i <- i + 1") |> fst))
    check "linear unfolding follows acyclic callees to closure" (fun () ->
        let chain =
            [ yield "let f0 (x: int) : int = x"
              for i in 1..24 -> $"let f{i} (x: int) : int = f{i-1} x" ]
            |> String.concat "\n"
        let program k = source $"{chain}\nlet test (x: int) : int =\n    prove (f24 x = x + {k})\n    0" "0"
        accepted 1 0 (compile work (program 0) |> fst)
        rejected 28 (compile work (program 1) |> fst))
    check "linear growth keeps late coefficients" (fun () ->
        let names = [for i in 1..64 -> $"x{i}"]
        let args = names |> List.map (fun name -> $"({name}: int)") |> String.concat " "
        let lhs = String.concat " + " names
        let rhs = String.concat " + " (List.rev names)
        let program k = source $"let test {args} : int =\n    prove (({lhs}) = ({rhs} + {k}))\n    0" "0"
        accepted 1 0 (compile work (program 0) |> fst)
        let bad, _ = compile work (program 1)
        rejected 3 bad
        require (bad.Refuted = 1) $"The nonzero constant should refute the equality {bad}")
    check "parity cancellation beyond eight independent leaves" (fun () ->
        let names = [for i in 1..18 -> $"v{i}"]
        let args = names |> List.map (fun name -> $"({name}: int)") |> String.concat " "
        let sum = String.concat " + " names
        let xor = String.concat " ^^^ " (List.rev names)
        let program extra = source $"let test {args} : int =\n    prove ((({sum}) &&& 1) = (({xor}{extra}) &&& 1))\n    0" "0"
        accepted 1 0 (compile work (program "") |> fst)
        rejected 3 (compile work (program " ^^^ 1") |> fst))

/// @spec-test: rule.saturation.dependencies@0239, rule.saturation.projection@0239
let branchResult work =
    let probe flag =
        source "let choose (flag: bool) : array<int> = if flag then [] else [1; 2; 3]" $"let a = choose {flag}\n    a.[2]"
    let good, json = compile work (probe "false")
    accepted 0 1 good
    require ((field "saturation" json).GetRawText().Contains("return-branch/")) "Missing return selector dependency"
    let bad, _ = compile work (probe "true")
    require (bad.Accepted && bad.Pending = 1 && bad.Discharged + 1 = bad.Obligations) $"Opposite guard lost the empty branch {bad}"
    let both = source "let choose (flag: bool) : array<int> = if flag then [] else [1; 2; 3]" "let a = choose false\n    let b = choose true\n    a.[2] + b.[2]"
    let mixed, _ = compile work both
    require (mixed.Accepted && mixed.Pending = 1 && mixed.Discharged + 1 = mixed.Obligations) $"Cross-call branch leak {mixed}"

/// @spec-test: rule.saturation.identity@0239, rule.saturation.revision@0239
let cacheIdentity work =
    let cache = Path.Combine(work, "native-cache")
    let path = Path.Combine(work, "Probe.clef")
    File.WriteAllText(path, source positive "pos 1")
    let build () =
        let rc, _, errors = invoke work ["compile"; path; "--cache-dir"; cache; "-o"; Path.Combine(work, "probe.exe")]
        require (rc = 0) $"Cannot compile cached probe {errors}"
    build ()
    for ext in ["*.cac"; "*.fphg"] do
        let file = Directory.GetFiles(cache, ext) |> Array.exactlyOne
        let original = File.ReadAllBytes file
        let altered = Array.copy original
        // Only change the payload. The header, candidate hash and recorded size still agree.
        altered.[altered.Length - 1] <- altered.[altered.Length - 1] ^^^ 1uy
        File.WriteAllBytes(file, altered)
        build ()
        require (File.ReadAllBytes file = original) $"Failed to repair {ext} after payload mismatch"

/// @spec-test: rule.saturation.unbounded@0239, rule.js-boundary.grade-isolation@0180
/// @spec-test: rule.saturation.dependencies@0239, rule.index.required@0062
let extentAndGradeClosure work check =
    check "foreign grade follows resolved uses through a long caller chain" (fun () ->
        let chain ty =
            [ yield $"let call0 (x: option<{ty}>) : int = 1"
              yield "let call1 (x: int) : int = call0 None"
              for i in 2 .. 160 do yield $"let call{i} (x: int) : int = call{i-1} x"
              yield "let gradeZero test (x: int) : int = call160 x" ]
            |> String.concat "\n"
            |> fun body -> source body "test 1"
        let clean, _ = compile work (chain "int")
        accepted 0 0 clean
        let bad, _ = compile work (chain "JsValue")
        require (not bad.Accepted && List.contains ("CCS8090", 163) bad.Errors) $"Lost caller grade {bad}")
    check "a deep foreign signature cannot claim grade zero" (fun () ->
        let nested ty = String.replicate 24 "option<" + ty + String.replicate 24 " >"
        let program ty = source $"let gradeZero read (x: {nested ty}) : int = 1" "0"
        let clean, _ = compile work (program "int")
        accepted 0 0 clean
        let bad, _ = compile work (program "JsValue")
        require (not bad.Accepted && List.contains ("CCS8090", 2) bad.Errors) $"Lost foreign grade {bad}")
    check "clamped allocation retains the original bound only until mutation" (fun () ->
        let call changed =
            let update = if changed then "    n <- 8\n" else ""
            $"module Probe\nlet fill (size: int) : int array =\n    let mutable n = size\n    let xs : int array = Array.zeroCreate (max 0 n)\n{update}    let mutable i = 0\n    while i < n do\n        xs.[i] <- i\n        i <- i + 1\n    xs\n[<EntryPoint>]\nlet main (args: string array) : int = (fill args.Length).Length\n"
        for changed in [false; true; false] do
            let path = Path.Combine(work, "Clamp.clef")
            File.WriteAllText(path, call changed)
            let ir = Path.Combine(work, Guid.NewGuid().ToString() + ".mlir")
            let rc, stdout, stderr =
                invoke work ["compile"; path; "--emit-ir"; "-o"; ir; "--cache-dir"; Path.Combine(work, "clamp")]
            if changed then
                require (rc = 1 && not (File.Exists ir) && (stdout + stderr).Contains "[ArrayBoundsUnsettled]")
                    $"Stale bound reused {stdout} {stderr}"
            else require (rc = 0 && File.Exists ir) $"Missing length relation {stdout} {stderr}")

/// @spec-test: rule.saturation.unbounded@0239, rule.saturation.dependencies@0239, rule.saturation.identity@0239, rule.literal-definition.computed-when-read@0087
let structuralProofs check run =
    check "compound literal operators remain distinct" (fun () ->
        let literal = "let literal MASK = (1 <<< 28) ||| 15\nprove bits =\n    ensure (MASK = "
        run (source (literal + "268435471)") "0") |> accepted 1 0
        run (source (literal + "1)") "0") |> rejected 4)
    check "rounding error survives cancellation" (fun () ->
        let body = "prove rounding (x: float) =\n    require (1000.0 <= x && x <= 2000.0)\n    ensure (abs (((x + 0.1) - x) - 0.1) <= 1e-15)"
        run (source body "0") |> rejected 4)
    check "deep conditional restores siblings" (fun () ->
        let indent n = String.replicate n "    "
        let body otherwise =
            [ yield "let test (a: int array) : int ="
              yield "    require (a.Length >= 160)"
              yield "    ensure fun r -> r > 0"
              for i in 0..149 do yield $"{indent (i+1)}if a.[{i}] > 0 then"
              yield indent 151 + "a.[149]"
              for i in 149 .. -1 .. 0 do yield indent (i+1) + "else " + (if i = 135 then otherwise else "1") ]
            |> String.concat "\n"
        run (source (body "1") "0") |> accepted 2 151
        run (source (body "a.[140]") "0") |> rejected 4)
    check "nested ranges after independent writes" (fun () ->
        let body = "let both (a: int array) (b: int array) : int =\n    require (a.Length >= 2 && b.Length >= 2)\n    require (for i in 0 .. 1 -> for j in 0 .. 1 -> a.[i] + b.[j] >= 0)\n    0"
        let call value = $"let a : int array = Array.zeroCreate 2\n    let b : int array = Array.zeroCreate 2\n    a.[1] <- 10\n    b.[1] <- {value}\n    both a b"
        run (source body (call "5")) |> accepted 4 8
        let bad = run (source body (call "-1"))
        rejected 12 bad
        require (bad.Refuted = 1 && bad.Errors = [("CCS8482", 12)]) "Missing concrete refutation at the call")
    check "quantified prefix defined at the induction step" (fun () ->
        let body = "let fill (a: int array) (n: int) : int =\n    require (n > 0 && a.Length >= n)\n    ensure (for k in 0 .. n - 1 -> a.[k] >= 1)\n    for i = 0 to n - 1 do\n        invariant (for k in 0 .. i - 1 -> a.[k] >= 1)\n        a.[i] <- i + 1\n    a.[0]"
        run (source body "fill (Array.zeroCreate 3) 3") |> accepted 3 4)

/// @spec-test: rule.saturation.dependencies@0239, rule.saturation.unbounded@0239, rule.saturation.closure@0239
let fieldEffects check run =
    for width in [5; 17] do
        let fields = [for i in 1..width -> $"F{i}"]
        let layout = ("Keep" :: fields) |> List.map (sprintf "mutable %s: int") |> String.concat "; "
        let writes = fields |> List.map (sprintf "    a.%s <- 2") |> String.concat "\n"
        let body field =
            let text = $"""type R = {{ {layout} }}
let edit (a: R) : unit =
{writes}
let wrap (a: R) : unit = edit a
let test (a: R) : int =
    require (a.{field} = 1)
    wrap a
    prove (a.{field} = 1)
    0"""
            source text "0"
        check $"preserve unrelated field after {width} writes" (fun () -> run (body "Keep") |> accepted 2 0)
        for name in [fields.Head; List.last fields] do
            check $"invalidate {name} of {width}" (fun () -> run (body name) |> rejected (width + 8))
    for arg in [0; 1] do
        check $"precondition on field assignment receiver ({arg})" (fun () ->
            let text = $"""type R = {{ mutable N: int }}
let get (a: R) (x: int) : R =
    require (x > 0)
    a
let test (a: R) : int =
    (get a {arg}).N <- 1
    0"""
            let result = run (source text "0")
            if arg = 0 then rejected 7 result else accepted 2 0 result)
    check "opaque field receiver may alias its argument" (fun () ->
        let text = """type R = { mutable N: int }
let get (a: R) : R = a
let test (a: R) : int =
    require (a.N = 0)
    (get a).N <- 1
    prove (a.N = 0)
    0"""
        run (source text "0") |> rejected 7)
    check "field replacement invalidates array length" (fun () ->
        let text = """type R = { mutable Data: int array }
let test (a: R) : int =
    require (a.Data.Length = 1)
    let b = a
    b.Data <- Array.zeroCreate 0
    prove (a.Data.Length = 1)
    0"""
        run (source text "0") |> rejected 7)
    check "field update uses the receiver before RHS effects" (fun () ->
        let text = """type R = { mutable N: int }
type Outer = { mutable Inner: R }
let test (a: R) (b: R) : int =
    let r = { Inner = a }
    r.Inner.N <- (r.Inner <- b; 1)
    prove (r.Inner.N = 1)
    0"""
        run (source text "0") |> rejected 7)
    let nested update =
        source ("""type Inner = { Value: int }
type R = { mutable Slot: Inner; mutable Other: Inner }
let edit (a: R) : unit = a.Slot <- { Value = 0 }
let wrap (a: R) : unit = edit a
let test (a: R) : int =
    require (a.Slot.Value = 1)
    let b = a
    """ + update + """
    prove (a.Slot.Value = 1)
    0""") "0"
    for update in ["a.Slot <- { Value = 0 }"; "b.Slot <- { Value = 0 }"; "wrap b"] do
        check $"invalidate a nested projection after {update}" (fun () -> run (nested update) |> rejected 10)
    check "preserve a nested projection across an unrelated write" (fun () ->
        run (nested "b.Other <- { Value = 0 }") |> accepted 2 0)

/// @spec-test: rule.saturation.unbounded@0239, rule.saturation.incomplete@0239
let solverStorage work =
    let dir = Directory.CreateDirectory(Path.Combine(work, "frontier")).FullName
    let service = Path.GetFullPath(Path.Combine(root, "../clef/src/Clef.Compiler.Service/Clef.Compiler.Service.fidproj")).Replace('\\', '/')
    File.Copy(Path.Combine(__SOURCE_DIRECTORY__, "Frontier.clef"), Path.Combine(dir, "Main.clef"))
    let project = Path.Combine(dir, "Frontier.fidproj")
    let manifest = $"""[package]
name = "Frontier"
version = "0.1.0"

[compilation]
target = "cpu"

[platform]
word_size = 64

[dependencies]
Clef.Compiler.Service = {{ path = "{service}" }}

[build]
output_kind = "executable"
sources = ["Main.clef"]
"""
    File.WriteAllText(project, manifest)
    let binary = Path.Combine(dir, if OperatingSystem.IsWindows() then "Frontier.exe" else "frontier")
    let rc, output, errors = invoke dir ["compile"; project; "--no-cache"; "-o"; binary]
    require (rc = 0) $"Frontier test compilation failed {output} {errors}"
    use child = Process.Start(ProcessStartInfo(binary, WorkingDirectory = dir, UseShellExecute = false))
    child.WaitForExit()
    require (child.ExitCode = 0) $"Solver storage or RUP regression at check {child.ExitCode}"

/// @spec-test: rule.saturation.identity@0239, rule.saturation.unbounded@0239, rule.saturation.closure@0239
let relationalClosure check run =
    let compose n reused =
        let ids = [1..n]
        let functions = ids |> List.map (fun i -> $"let m{i} (x: int) (s: int) : int = x") |> String.concat "\n"
        let pairs = ids |> List.map (fun i -> $"    let d{i} = (Distribution.of (m{i} x s), Distribution.of (m{i} y s))") |> String.concat "\n"
        let all =
            if reused then "Distribution.compose b d1"
            else List.fold (fun acc i -> $"Distribution.compose ({acc}) d{i}") "d1" [2..n]
        let budget = List.replicate n "eps" |> String.concat " + "
        source $"""{functions}
prove compose (x: int) (y: int) (eps: int) (s: int) =
    require (s > 0 && eps >= 0)
    require (abs (x - y) <= eps * s)
{pairs}
    let a = d1
    let b = a
    {all}
    |> Distribution.ensureDivergenceAtMost ({budget})""" "0"
    check "composition retains every leaf after eight" (fun () -> compose 10 false |> run |> accepted 3 0)
    check "two aliases cannot hide distribution reuse" (fun () ->
        let result = compose 2 true |> run
        rejected 12 result
        require (result.Refuted = 1) "expected resolved noise reuse")
    let query last =
        let sum = [70..86] |> List.map (fun i -> $"a.[{i}]") |> String.concat " + "
        let bounds =
            [70..last]
            |> List.map (fun i -> $"    require (x.[{i}] <= y.[{i}] + 1 && y.[{i}] <= x.[{i}] + 1)")
            |> String.concat "\n"
        source $"""let m (a: int array) (s: int) : int =
    require (a.Length >= 100)
    {sum}
prove compose (x: int array) (y: int array) =
    require (x.Length >= 100 && y.Length >= 100)
{bounds}
    (Distribution.of (m x 1), Distribution.of (m y 1))
    |> Distribution.ensureDivergenceAtMost 17""" "0"
    check "array coupling uses all seventeen terms above index 64" (fun () ->
        query 86 |> run |> accepted 22 85
        query 85 |> run |> rejected 24)
    check "coupling shares the full difference graph" (fun () ->
        let path = """module Probe
let m (a: int array) (s: int) : int =
    require (a.Length > 0)
    a.[0]
prove transit (x: int array) (y: int array) (a: int) (b: int) (c: int) =
    require (x.Length > 0 && y.Length > 0)
    require (x.[0] <= a && a <= b && b <= c && c <= y.[0] + 1)
    require (y.[0] <= x.[0] + 1)
    (Distribution.of (m x 1), Distribution.of (m y 1))
    |> Distribution.ensureDivergenceAtMost 1
[<EntryPoint>]
let main (_argv: string array) : int = 0
"""
        path |> run |> accepted 7 5
        path.Replace("b <= c", "c <= b") |> run |> rejected 10)

/// @spec-test: rule.saturation.dependencies@0239, rule.saturation.closure@0239, rule.saturation.projection@0239
let traceOperands check run =
    let capture = """module Probe
let pass (f: int -> int) (v: int) : int = f v
let test (a: int array) (p: int) (x: int) : int =
    require (a.Length > 1)
    let choose = fun v -> if x > 0 then v else 0
    a.[0] + pass choose p
prove checkTrace (a: int array) (p: int) (x: int) (y: int) =
    require (a.Length > 1)
    (Trace.of (test a p x), Trace.of (test a p y))
    |> Trace.ensureSameBranches
[<EntryPoint>]
let main (_argv: string array) : int = 0"""
    check "callback has a public capture and array access" (fun () ->
        capture.Replace("if x", "if p") |> run |> accepted 5 1)
    check "callback branches on a captured secret" (fun () ->
        capture |> run |> rejected 10)
    check "callback indexes through a captured secret" (fun () ->
        capture.Replace("if x > 0 then v else 0", "a.[x &&& 1]").Replace("SameBranches", "SameMemoryAddresses")
        |> run |> rejected 10)
    let cases =
        [ "field", 2, """type P = { X: int }
let f (p: int) (x: int) : int = (if x > 0 then { X = 1 } else { X = 2 }).X"""
          "length", 4, """let f (p: int) (x: int) : int =
    let a : int array = Array.zeroCreate 1
    let b : int array = Array.zeroCreate 2
    (if x > 0 then a else b).Length"""
          "step", 1, """let f (p: int) (x: int) : int =
    let mutable r = 0
    for i in 0 .. ((x &&& 1) + 1) .. 8 do
        r <- r + i
    r"""
          "loop", 3, """let f (p: int) (x: int) : int =
    let a : int array = Array.zeroCreate 2
    let mutable i = 0
    while a.[i] > p do
        i <- x &&& 1
    i"""
          "callback", 0, """let apply (f: int -> int) (x: int) : int = f x
let f (p: int) (x: int) : int =
    let step = fun k -> if k > 0 then k else 0
    apply step x"""
          "mem", 4, """let f (p: int) (x: int) : int =
    let a : int array = Array.zeroCreate 2
    if x > 0 then a.[0] else a.[1]""" ]
    for name, obligations, body in cases do
        let property = if name = "loop" || name = "mem" then "MemoryAddresses" else "Branches"
        let program code =
            source $"""{code}
prove checkTrace (p: int) (a: int) (b: int) =
    (Trace.of (f p a), Trace.of (f p b))
    |> Trace.ensureSame{property}""" "f 2 1"
        let publicBody = body.Replace("x > 0", "p > 0").Replace("x &&&", "p &&&").Replace("apply step x", "apply step p")
        check $"trace {name} uses the public operand" (fun () -> program publicBody |> run |> accepted 1 obligations)
        check $"trace {name} tracks the secret operand" (fun () ->
            let line = 4 + body.Split('\n').Length
            program body |> run |> rejected line)

/// @spec-test: rule.premise.arm.earlier-not-selected@0033, rule.require.obligation@0038, rule.ensure.obligation@0038
/// @spec-test: rule.saturation.dependencies@0239, rule.mutable-storage.reads-same-value@0040, rule.index.required@0062, rule.check.backstopped@0034
let guardTransfers work check =
    let run program = compile work program |> fst
    check "changing only the step inside a guard invalidates the proof" (fun () ->
        let program step =
            source $"let f (n: int) : int =\n    ensure fun r -> r >= 0\n    match n with\n    | k when (for i in 0 .. {step} .. 2 do (); false) -> 1\n    | _ -> 0" "f 0"
        let cache = ["--cache-dir"; Path.Combine(work, "guard-step")]
        let warm step = compileWith work cache (program step) |> fst
        for step in [1; 1; 0; 2; 0] do
            let fresh = run (program step)
            if step = 0 then
                require (fresh.Errors = [("CCS8350",5)] && fresh.Violated = 1) $"Missing zero-step rejection {fresh}"
            else accepted 1 1 fresh
            require (warm step = fresh) $"Guard step {step} changed standing on replay")
    let header = "let f (n: int) : int =\n    ensure fun r -> r = 0\n    let mutable x = 0\n    "
    for value, yes, no in ["false", "0", "x"; "true", "x", "0"] do
        check $"guard writes on {value} path" (fun () ->
            let arms = $"match n with\n    | k when (x <- 1; {value}) -> {yes}\n    | _ -> {no}"
            run (source (header + arms) "f 0") |> rejected 3)
    for call, setup, line in ["pos", "", 7; "g", "let g = pos\n    ", 8] do
        for argument in [0; 1] do
            check $"guard application {call} {argument}" (fun () ->
                let program = source $"{positive}\nlet f (n: int) : int =\n    {setup}match n with\n    | k when {call} {argument} = 0 -> 5\n    | _ -> 0" "f 0"
                let result = run program
                if argument = 0 then rejected line result else accepted 2 0 result)
    let after first guard last =
        source $"let f (n: int) : int =\n    {first}\n    let t =\n        match n with\n        | k when ({guard}; false) -> 5\n        | _ -> 0\n    {last}" "f 0"
    check "guard writes reach the continuation" (fun () ->
        run (after "ensure fun r -> r = 0\n    let mutable x = 0" "x <- 1" "x") |> rejected 3)
    check "guard write prevents stale bounds at commitment" (fun () ->
        let program = after "let a = Array.create 1 9\n    let mutable x = 0" "x <- 1" "a.[x]"
        let result = run program
        let rc, stdout, stderr = invoke work ["compile"; Path.Combine(work,"Probe.clef"); "--no-cache"; "--emit-ir"; "-o"; Path.Combine(work,"unsafe-guard.mlir")]
        require (rc = 1 && (stdout + stderr).Contains("Array") && (result.Pending + result.Violated > 0 || result.Errors |> List.contains ("CCS8350", 9)))
            $"Guard lost index write {result} {stdout} {stderr}")
    check "constant guard write cannot authorize check elision" (fun () ->
        let r = run (after "let mutable x = 0" "x <- 1" "check (x = 0) then 0 else 1")
        require (r.Errors = [("CCS8482",8)] || (r.Accepted && r.Pending = 1 && r.Discharged = 0)) $"Stale elision {r}")
    for pattern, expected in ["k", 1; "1", 0] do
        check $"native check after guard on pattern {pattern}" (fun () ->
            let program = (after "let mutable x = 0" "x <- n + 1" "check (x = 0) then 0 else 1").Replace("| k when", $"| {pattern} when")
            let path = Path.Combine(work, "Probe.clef")
            File.WriteAllText(path, program)
            let binary = Path.Combine(work, if OperatingSystem.IsWindows() then "guard.exe" else "guard")
            let rc, stdout, stderr = invoke work ["compile"; path; "--no-cache"; "-o"; binary]
            require (rc = 0) $"Guard check lowering failed {stdout} {stderr}"
            use child = Process.Start(ProcessStartInfo(binary, WorkingDirectory = work, UseShellExecute = false))
            child.WaitForExit()
            require (child.ExitCode = expected) $"Expected {expected}, got {child.ExitCode}")
    for pattern, body in ["guard","match x with\n    | k when k < 0 -> 0\n    | _ -> x"
                          "assignment","let mutable y = 0\n    match x with\n    | 1 -> y <- 3\n    | _ -> y <- 5\n    y"
                          "return-join","let mutable y = 0\n    match x with\n    | 1 when (y <- 1; false) -> 0\n    | _ -> y"] do
        check $"non-negative result after match {pattern}" (fun () ->
            source $"let f (x: int) : int =\n    ensure fun r -> r >= 0\n    {body}" "f 0" |> run |> accepted 1 0)
    check "mutated scrutinee cannot narrow joined match result" (fun () ->
        let body = "let f () : int =\n    ensure fun r -> r = 20\n    let mutable x = 0\n    let t =\n        match x with\n        | 0 when (x <- 1; true) -> 10\n        | _ -> 20\n    t"
        run (source body "f ()") |> rejected 3
        let safeBody = body.Replace("r = 20", "r >= 10 && r <= 20")
        run (source safeBody "f ()") |> accepted 1 0)
    check "mutated condition cannot narrow joined if result" (fun () ->
        let body = "let f () : int =\n    ensure fun r -> r = 20\n    let mutable x = 0\n    let t = if x = 0 then (x <- 1; 10) else 20\n    t"
        run (source body "f ()") |> rejected 3)
    for label, setup, guard in
        [ "assign-idx-index", "", "a.[(x <- 1; 0)] <- 9"
          "assign-idx-receiver", "", "(x <- 1; a).[0] <- 9"
          "for-lo", "", "for i = (x <- 1; 0) to 0 do ()"
          "for-hi", "", "for i = 0 to (x <- 1; 0) do ()"
          "for-step", "let step () : int =\n        ensure fun r -> r = 1\n        x <- 1\n        1\n    ", "for i in 0 .. step () .. 0 do ()" ] do
        check $"guard write inside {label} reaches fallthrough" (fun () ->
            let body = $"let f (n: int) : int =\n    ensure fun r -> r = 0\n    let a = Array.create 1 0\n    let mutable x = 0\n    {setup}match n with\n    | 1 when ({guard}; false) -> 5\n    | _ -> x"
            run (source body "f 1") |> rejected 3)
    check "chained guards close with skipped and transferred entries" (fun () ->
        let body = "let f (n: int) : int =\n    ensure fun r -> r >= 1 && r <= 4\n    match 1 with\n    | 0 when n > 0 -> 1\n    | 1 when n > 0 -> 2\n    | _ when n < 0 -> 3\n    | _ -> 4"
        let res, doc = compile work (source body "f 0")
        accepted 1 0 res
        let raw = (field "saturation" doc).GetRawText()
        require (raw.Contains("\"guard-skipped/")) $"Expected guard-skipped trace entry: {raw}"
        require (raw.Contains("\"guard-transfer/")) $"Expected guard-transfer trace entry: {raw}")

/// @spec-test: rule.saturation.equivalence@0239, rule.saturation.closure@0239, rule.premise.only-what-holds@0033
let premiseOrders work check =
    for fact, expected, wrong in ["b", 7, 8; "b = true", 7, 8; "not b", 8, 7; "b = false", 8, 7] do
        for order in permutations [fact; "y = (if b then 7 else 8)"] do
            let input = String.concat ")\n    require (" order
            check $"Boolean binder {input}" (fun () ->
                let prove value =
                    let body = $"prove test (b: bool) (y: int) =\n    require ({input})\n    ensure (y = {value})\n    ()"
                    compile work (source body "0") |> fst
                prove expected |> accepted 3 0
                let bad = prove wrong
                rejected 5 bad
                require (bad.Refuted = 1) $"Expected a refuted branch value {bad}")
    check "saved Boolean cannot constrain a later mutable read" (fun () ->
        let body = "let test (b: bool) : int =\n    let mutable current = b\n    let saved = current\n    current <- false\n    if saved then\n        prove (current)\n        1\n    else 0"
        compile work (source body "0") |> fst |> rejected 7)
    check "selected affine contradiction is vacuous" (fun () ->
        let body = "prove test (x: int) =\n    require (x >= 0)\n    require (x = (if x >= 0 then x + 1 else 0))\n    ensure (x >= 0)\n    ()"
        let result, _ = compile work (source body "0")
        require (result.Errors = [("CLEF1002", 4)]) $"Expected a contradictory premise {result}")
    check "cyclic numeric transfer through a separate binder" (fun () ->
        let body = "prove test (x: int) (y: int) =\n    require (x >= 0)\n    require (x = y)\n    require (y = (if x >= 0 then (x + 1) * 1 else 0))\n    ensure (x < 0)\n    ()"
        let result, _ = compile work (source body "0")
        require (result.Errors = [("CLEF1002", 5)] || result.Errors = [("CCS8482", 6)]) $"Cyclic bounds supported a false goal {result}")
    check "selected affine value keeps its identity" (fun () ->
        let prove goal =
            let body = $"prove test (x: int) (y: int) (z: int) =\n    require (y = (if x = 0 then z else 8))\n    require (x = 0)\n    ensure ({goal})\n    ()"
            compile work (source body "0") |> fst
        prove "y = z" |> accepted 3 0
        prove "y <> z" |> rejected 5)
    check "unrelated write preserves both conditional paths" (fun () ->
        let body = "let test (x: int) (y: int) : int =\n    require (y = (if x = 0 then 7 else 8))\n    let mutable t = 1\n    t <- 2\n    if x = 0 then\n        prove (y = 7)\n        t\n    else\n        prove (y = 8)\n        0"
        compile work (source body "0") |> fst |> accepted 3 0)
    for order in permutations ["y = x * z"; "x = 2"; "z >= 3"] do
        let input = String.concat ")\n    require (" order
        check $"product equality {input}" (fun () ->
            let prove goal =
                let body = $"prove test (x: int) (y: int) (z: int) =\n    require ({input})\n    ensure ({goal})\n    ()"
                compile work (source body "0") |> fst
            prove "y >= 6" |> accepted 4 0
            prove "y < 6" |> rejected 6)
    for join in [")\n    require ("; ") && ("] do
        check $"partial premise remains ordered {join}" (fun () ->
            let run first second =
                let body = $"prove test (x: int) =\n    require ({first}{join}{second})\n    ensure (x <> 0)\n    ()"
                compile work (source body "0") |> fst
            run "x <> 0" "10 / x >= 0" |> accepted 2 0
            let bad = run "10 / x >= 0" "x <> 0"
            require (bad.Errors = [("CCS8481", 3)]) $"Later facts hid an unguarded division {bad}")
    for guard in
        [ "if (if i >= 0 then i < a.Length else false) then a.[i] else 0"
          "let bad = i < 0 || i >= a.Length\n    if bad then 0 else a.[i]"
          "let lo = i >= 0\n    if lo && i < a.Length then a.[i] else 0" ] do
        check ("conditional guard " + guard) (fun () ->
            let body = $"let test (a: int array) (i: int) : int =\n    {guard}"
            compile work (source body "0") |> fst |> accepted 0 1)
    check "conditional premises propagate through intermediate binders" (fun () ->
        let prove fact =
            let body = $"prove test (x: int) (y: int) (z: int) =\n    require ((y > 0) = (z > 0))\n    require (if x = 0 then y > 0 else true)\n    require ({fact})\n    ensure (z > 0)\n    ()"
            compile work (source body "0") |> fst
        prove "x = 0" |> accepted 4 0
        prove "x <> 0" |> rejected 6)
    for premises, goal, wrong in
        [ ["x = 0"; "y = (if x = 0 then 7 else 8)"], "y = 7", "y = 8"
          ["x <> 0"; "(if x = 0 then 7 else 8) = y"], "y = 8", "y = 7"
          ["x <> 0"; "x = 0 || y = 0"], "y = 0", "y <> 0"
          ["x > 0"; "(x > 0) = (y > 0)"], "y > 0", "y <= 0"
          ["x <> 0"; "if x <> 0 then y = 0 else true"], "y = 0", "y <> 0" ] do
        for order in permutations premises do
            for join in [")\n    require ("; ") && ("] do
                let input = String.concat join order
                check $"pure premises {input}" (fun () ->
                    let prove conclusion =
                        let body = $"prove test (x: int) (y: int) =\n    require ({input})\n    ensure ({conclusion})\n    ()"
                        compile work (source body "0") |> fst
                    let count = if join.Contains '\n' then 3 else 2
                    prove goal |> accepted count 0
                    let bad = prove wrong
                    rejected (count + 2) bad
                    require (bad.Refuted = 1) $"Expected the opposite to be refuted {bad}")

/// @spec-test: rule.saturation.equivalence@0239, rule.saturation.identity@0239, rule.remainder.integer-value@0044
let arithmeticSpelling work check =
    for binding, goal, wrong in
        [ "", "x % y < y", "x % y > y"
          "let m = x % y\n    ", "m < y", "m > y"
          "", "x % y <= y - 1", "x % y <= y - 2"
          "", "x * y < 101 * y", "x * y < 100 * y"
          "", "x * y < y * 101", "x * y < y * 100"
          "let p = x * y\n    ", "p % y = 0", "p % y = 1" ] do
        check $"canonical arithmetic {goal}" (fun () ->
            let prove pred =
                let body = $"prove test (x: int) (y: int) =\n    require (0 <= x && x <= 100 && 1 <= y && y <= 10)\n    {binding}ensure ({pred})\n    ()"
                compile work (source body "0") |> fst
            prove goal |> accepted 2 (if (binding + goal).Contains "%" then 1 else 0)
            prove wrong |> rejected (if binding = "" then 4 else 5))

let conformance work check =
    premiseOrders work check
    arithmeticSpelling work check
    guardTransfers work check
    check "CDCL migrates all live columns and rejects malformed literals" (fun () -> solverStorage work)
    extentAndGradeClosure work check
    contractGrowth work check
    accessClosure work check
    recordBounds work check
    widthClosure work check
    zeroStorage work check
    branchClosure work check
    signatureClosure work check
    let run program = compile work program |> fst
    traceOperands check run
    relationalClosure check run
    structuralProofs check run
    fieldEffects check run
    argumentValues work check
    check "divisibility requires the full modulus in both directions" (fun () ->
        let test m k =
            source $"let test (x: int) : int =\n    require (x %% {m} = 0)\n    ensure fun r -> r %% {k} = 0\n    x" $"test {m}"
        for a,b in [2,16777218; 16777219,3; 3,16777219] do
            compile work (test a a) |> fst |> accepted 2 2
            compile work (test a b) |> fst |> rejected 4)
    autoClosure work check
    rewriteClosure work check
    theoremFrontier work check
    purityClosure work check
    zeroLayouts work check
    symbolicKeys work check
    check "known Boolean at each array return" (fun () -> branchResult work)
    products check run
    calls check run
    contexts check run
    adversarial check run
    check "native capture, alias lifetime and array width" (fun () -> captures work)
    check "documented PHG standings" (fun () -> projection work)
    quantified check run
    conditionalBounds work check
    boundsCommit work check
    recursiveBounds work check
    genericExtents work check
    externalExtents work check
    reachability work check
    schedules work check
    check "exact source and graph checks on native cache hits" (fun () -> cacheIdentity work)
    check "warm, edited, restored" (fun () -> revisions work)

/// @spec-test: rule.saturation.dependencies@0239, rule.saturation.authority@0239
let ownership work =
    let path = Path.Combine(work, "Nested.clef")
    let graph = Path.Combine(work, "Nested.fphg")
    File.WriteAllText(path, source positive "let y = 1\n    pos y")
    let rc, output, errors = invoke work ["phg"; path; "--v4"; "-o"; graph]
    require (rc = 0) $"PHG export failed {output} {errors}"
    let bytes = File.ReadAllBytes graph
    let i32 offset = BitConverter.ToInt32(bytes, offset)
    require (bytes.Length >= 96 && Text.Encoding.ASCII.GetString(bytes, 0, 8) = "FPHGIDX4"
             && BitConverter.ToUInt16(bytes, 92) = 2us && i32 52 = bytes.Length)
        "Expected FPHGIDX4 schema 2 with a complete payload"
    let n = i32 24
    require (n > 1 && n <= (bytes.Length - 96) / 13) "Invalid PHG node count"
    let align size = (size + 7) &&& ~~~7
    let column col = Array.init n (fun i -> i32 (96 + align n + col * align (4*n) + 4*i))
    let parent, scope, target = column 0, column 1, column 2
    let missing =
        [for name, values in ["Parent", parent; "ScopeOwner", scope; "RefTarget", target] do
             if not (values |> Array.exists (fun id -> id > 0 && id < n)) then yield name]
    require missing.IsEmpty $"No nested links in {missing}"
    let legacy = Path.Combine(work, "Nested-v1.fphg")
    let code, stdout, stderr = invoke work ["phg"; path; "-o"; legacy]
    require (code = 0) $"Legacy PHG export failed {stdout} {stderr}"
    let v1 = File.ReadAllBytes legacy
    require (Text.Encoding.ASCII.GetString(v1, 0, 8) = "FPHGIDX1"
             && BitConverter.ToInt32(v1, 24) = n && BitConverter.ToInt32(v1, 32) = i32 32
             && BitConverter.ToInt64(v1, 16) = BitConverter.ToInt64(bytes, 16))
        "Legacy PHG identity or node/edge counts diverged"
    for col, expected in [0, parent; 1, scope; 2, target] do
        let actual = Array.init n (fun i -> BitConverter.ToInt32(v1, 64 + col * align (4*n) + 4*i))
        require (actual = expected) $"Legacy PHG link column {col} diverged"
    let edgeStart = 64 + 3 * align (4*n)
    let v4Start = 96 + 4 * align n + 7 * align (4*n) + 2 * align (8*((n+63)/64)) + align (2*n)
    let seen = HashSet<int>()
    let references = HashSet<int>()
    for e in 0 .. i32 32 - 1 do
        let offset = edgeStart + 16*e
        let word field =
            let value = BitConverter.ToInt32(v1, offset + field)
            require (value = i32 (v4Start + 16*e + field)) $"Edge {e} differs between PHG exports"
            value
        let kind, destination, site, count = word 0 &&& 65535, word 4, word 8, word 12
        require (site > 0 && site < n && count = 1) $"Invalid edge source at {e}"
        if kind = 0 then
            require (seen.Add site && destination = parent.[site]) $"Wrong structural edge at {site}"
        else
            require (references.Add site && destination = target.[site]) $"Wrong reference edge at {site}"
    require (seen.Count = n - 1) "Missing structural edge"
    for i in 1 .. n-1 do
        require (references.Contains i = (target.[i] > 0)) $"Missing or spurious target at {i}"
        let ancestors = HashSet<int>()
        let mutable p = i
        while p > 0 do
            require (p < n && ancestors.Add p) $"Invalid parent chain at {i}"
            p <- parent.[p]
        require (scope.[i] <= 0 || ancestors.Contains(scope.[i])) $"Scope owner outside ancestry at {i}"

/// @spec-test: rule.saturation.unbounded@0239, rule.saturation.projection@0239
let sourceDrift check =
    // Target the audited cutoffs and duplicate reachability walks. Structural array
    // bounds and arithmetic limits elsewhere in these modules are intentional.
    let guards =
        [ "Baker/PhgBuilder.clef", @"\bactiveCnt\s*>\s*0\s*&&\s*rounds\s*<\s*\d+"
          "Verification/Contracts/PolyRingAndGroebner.clef", @"\b(?:kc|cCnt|goalCnt)\s*(?:<|<=)\s*(?:16|32)\b|\bround < 32\b"
          "Verification/ProofKernel/EGraphAndSimp.clef", @"\brwCnt\s*<=?\s*EG_RW_CAP\b|\bpCnt\s*<=\s*4\b"
          "Verification/Contracts/ExprAndPredChecker.clef", @"\brwCnt\d*\s*<=?\s*EG_RW_CAP\b"
          "Verification/Contracts/EMatchAndAuto.clef", @"\brwCnt\d*\s*<=?\s*EG_RW_CAP\b"
          "Verification/Contracts/DefinednessAndEnsures.clef", @"\b(?:ensTot|cpCnt|csc)\s*<=?\s*(?:14|16)\b"
          "Verification/Contracts/TypeInvariants.clef", @"\blimRaw\s*>\s*6\b"
          "Verification/Contracts/ExprAndPredChecker.clef", @"\beffPair0\s*<=\s*16\b"
          "Verification/ProofKernel/CutSat.clef", @"\bsplitDepth\s*<=\s*\d+|\bpkCutSatSolveDepthPooled (?:0 )?cs numVars outCoreMask \d+"
          "Verification/ProofKernel/KernelCore.clef", @"\bPK_MAX_TERMS\b|\bpkAccumLinear\b[^\n]*\bfuel\b"
          "Verification/Contracts/FloatGappa.clef", @"\bCC_AFF_MAX_TERMS\b"
          "Verification/Contracts/EvalAndAssume.clef", @"\baCnt\s*>\s*8\s*then\s*8\b|\bdivisor\s*>\s*16\b|\bmvc\s*<=\s*8\b"
          "Verification/Contracts/DefinednessAndEnsures.clef", @"\bfpi\s*<\s*8\b"
          "Verification/Contracts/EMatchAndAuto.clef", @"\bdB\.\[abSlot ArithBoundSlot\.Lo\]\s*<=\s*16\b"
          "Verification/Contracts/AnfUnfold.clef", @"\bCC_AUTO_CAP\b"
          "Verification/Contracts/EMatchAndAuto.clef", @"\bCC_AUTO_CAP\b|\b1\s*<<<\s*ai\b"
          "Verification/Contracts/EMatchAndAuto.clef", @"\bgCnt < 16\b|\boutCnt\.\[0\] < 16\b"
          "Verification/Contracts/EMatchAndAuto.clef", @"\b(?:rProbes|probes)\s*<\s*\d+"
          "Verification/Contracts/IncrementalCache.clef", @"\blo\s*<\s*hi\s*&&\s*iter\s*<\s*\d+"
          "Diagnostics/Analysis.clef", @"\bdepth\s*<\s*(?:16|32)\b"
          "Verification/Contracts/EvalAndAssume.clef", @"\bsteps\s*<\s*8\b"
          "Verification/Contracts/EvalAndAssume.clef", @"\bmaxPops\b"
          "Verification/Contracts/DefinednessAndEnsures.clef", @"\b(?:qIdx|qCoeff|leaves|eTerms) : int array = Array.zeroCreate \d+"
          "Verification/ProofKernel/RelationalProductPhg.clef", @"\bpreTaintMaskR?\b"
          "Verification/ProofKernel/RelationalProductPhg.clef", @"\biv >= 0 && iv < 64\b"
          "Verification/ProofKernel/SatDpll.clef", @"\bPK_SAT_(?:MAX_VARS|MAX_CLAUSES|DEC_CAP)\b"
          "Verification/Contracts/PolyRingAndGroebner.clef", @"\bCC_GB_MAX_(?:RULES|VARS)\b"
          "Verification/Contracts/PolyRingAndGroebner.clef", @"\bCC_NLGB_MAX_(?:BASIS|PAIRS)\b|\bbasisCnt < 16\b"
          "Verification/Contracts/AlgebraAndDivisor.clef", @"\bCC_POLY_MAX\b"
          "Verification/Contracts/ExprAndPredChecker.clef", @"\bfm(?:In|Out)Cnt < 8\b"
          "Baker/PhgBuilder.clef", @"\bduCtorOverflow\b"
          "Diagnostics/Analysis.clef", @"\bpatOrOverflow\b"
          "Diagnostics/Analysis.clef", @"\bOCT_MAX_(?:SC|ARR|PARAMS|EDGES|RW)\b|\bchanged <> 0 && iter < 128\b"
          "Verification/Contracts/AnfUnfold.clef", @"\bcc(PreTaintLoopMuts|ExprUsesMutHash|ExprHasFieldRead)\b"
          "Verification/Contracts/BoundsModeShift.clef", @"\bCOND_(PREM_PER_FN|FN_CAP|OB_CAP|EDGE_CAP)\b"
          "Verification/Contracts/ExprAndPredChecker.clef", @"\bCallKind\.ArrZero\b.*ArithBoundSlot\.Lo\]\s*<=\s*\d+"
          "Verification/Contracts/EvalAndAssume.clef", @"\baltIdx\s*<\s*0\s*&&\s*hops\s*<\s*\d+"
          "Verification/Contracts/BoundsModeShift.clef", @"\bcc(?:CollectIfLeafVars|ExprRel(?:Lower)?DeltaInBranches|ExprLeSymInBranches)\b|\b(?:cCnt|resCnt)\s*<\s*8\b"
          "Verification/Contracts/ExprAndPredChecker.clef", @"\b(?:asg|let)If(?:Lo)?[UD]\s*:.+Array\.zeroCreate\s+\d+"
          "Verification/Contracts/TypeInvariants.clef", @"\bast\.Kind\.\[invN\]\s*<-"
          "Verification/Contracts/IncrementalCache.clef", @"\bfi\s*%\s*shardCnt"
          "Baker/PhgBuilder.clef", @"\bnid\s*>=\s*0\s*&&\s*depth\s*<\s*\d+"
          "Diagnostics/Analysis.clef", @"\b(retChanged|pwChanged)\s*&&\s*\w+Iter\s*<\s*\d+"
          "Frontend/TypeChecker/TypeResolution.clef", @"\btc(Expr|Fn)IsImpure\b"
          "Frontend/TypeChecker/TypeInvariants.clef", @"\blet rec (tcInvExprHeapIndependent|tcTyContainsInvariant)\b"
          "Verification/Contracts/TypeInvariants.clef", @"\blet (rec )?(ccTyMentionsTarget|ccTyContainsInvariant)\b|\blet rec ccCheckInvStratification\b"
          "Diagnostics/Analysis.clef", @"\bdepth\s*>\s*96\b"
          "Diagnostics/Analysis.clef", @"\bdepth\s*>\s*16\b|gradeExprTouchesBoundary|changed && iter <= fnCnt"
          "Verification/Contracts/EvalAndAssume.clef", @"\bround\s*<\s*\d+\s*&&\s*keepGoing"
          "Verification/Contracts/EvalAndAssume.clef", @"\b(si < subCnt && si|spN|nSc|subCnt)\s*<\s*\d+"
          "Verification/Contracts/EMatchAndAuto.clef", @"\bspN\s*<\s*\d+|phgObs\.Site\.\[mid\]"
          "Verification/Contracts/EnvAndState.clef", @"\bccHavocCalleeFieldWrites(Bounded)?\b|\bif subCnt <= 4 then subCnt else 4"
          "Verification/Contracts/BoundsModeShift.clef", @"\bwhile round < \d+ && changed|\bisDirCallee\b"
          "Verification/ProofKernel/LiaAndTnum.clef", @"\bdepth\s*<\s*\d+|\bpCnt\s*<=\s*8\b"
          "Verification/ProofKernel/EGraphAndSimp.clef", @"\b(?:wlTop|edgeCnt|steps|g)\s*<\s*(?:64|128)\b"
          "Verification/ProofKernel/EGraphAndSimp.clef", @"\begVarSym\b|\bpkHashStep\s+\S+\s+\(nid\s*\+|\bhops\s*<\s*\d+"
          "Verification/ProofKernel/KernelCore.clef", @"\bpkHashDivKey\b"
          "Verification/ProofKernel/ProofWitnessChecker.clef", @"\b(?:rounds|edgeCnt)\s*[<>]\s*PK_AUDIT_MAX_EDGES|\bcurC\s*[<>]=?\s*PK_AUDIT_UF_CAP"
          "Verification/ProofKernel/EGraphAndSimp.clef", @"\bwhile progress && rounds < \d+|\bwhile round < EG_SIMP_MAX_ROUNDS"
          "Verification/ProofKernel/EGraphAndSimp.clef", @"\bpkIsPureExprCore\b|\bwhile si < subCnt && nSc < \d+"
          "Verification/Contracts/IncrementalCache.clef", @"\bdepth\s*(?:>=?|<)\s*\d+|\bpc\s*>\s*4\b"
          "Verification/Contracts/DefinednessAndEnsures.clef", @"\bccScanWhileMutMonotonicity\b|\bccMergeWhileMutDir\b"
          "Verification/Contracts/HoudiniLoops.clef", @"\blet rec cc(CollectAssignedScalarVars|SynthHasAssignVar)\b|\b(?:asgnCnt|vi|n)\s*<\=?\s*(?:6|CC_SYNTH_MAX_\w+)\b"
          "Verification/Contracts/EMatchAndAuto.clef", @"\bCC_OR_SPLIT_MAX\b|\bast\.Kind\.\[nid\]\s*<-|\bpCnt\s*<=\s*8\b|\bsteps\s*<\s*256\b"
          "Verification/Contracts/AnfUnfold.clef", @"\b(?:curRlT?|rlCnt|cEnvCnt|bEnvCnt|mutCntBox\.\[0\])\s*<=?\s*(?:RL_TRACK_CAP|[1-9]\d*)\b|Array\.zeroCreate\s+(?:64|RL_TRACK_CAP)\b"
          "Verification/ProofKernel/KernelCore.clef", @"\bhiV(?:al)?\s*-\s*loV(?:al)?\s*>\s*\d+|\benvCnt\s*<\s*8\b"
          "Verification/Contracts/EMatchAndAuto.clef", @"\bdepth\s*>\s*\d+\s*then\s*\(int ProofOutcome.Unsettled\)" ]
    let service file = read ("../clef/src/Clef.Compiler.Service/" + file)
    for file, pattern in guards do
        check (file + " default cap " + pattern) (fun () ->
            let hits =
                (service file).Split('\n')
                |> Array.mapi (fun i line -> i + 1, line.Split("//").[0])
                |> Array.choose (fun (i, line) ->
                    let m = Regex.Match(line, pattern)
                    if m.Success then Some (sprintf "L%d %s" i m.Value) else None)
            require (hits.Length = 0) (String.concat ", " hits))
    for name in ["ExprAndPredChecker"; "TypeInvariants"; "DefinednessAndEnsures"; "IncrementalCache"; "EMatchAndAuto"; "AnfUnfold"] do
        check $"{name} keeps source nodes immutable during proof" (fun () ->
            let code = service ("Verification/Contracts/" + name + ".clef")
            let mutable fresh = false
            for line in code.Split('\n') do
                if line.StartsWith("let ") then fresh <- line.StartsWith("let ccAnfAllocAst ")
                let assignment = Regex.IsMatch(line, @"^\s*ast\.(Kind|F1)\.\[.+?\]\s*<-")
                require (fresh || not assignment) $"Source node repurposed in {name} at {line.Trim()}")
    check "single reachability authority" (fun () ->
        let walk file pattern = Regex.IsMatch(service file, "(?m)^\\s*" + pattern)
        require (not (walk "Baker/PhgBuilder.clef" @"phgMarkReachableCalls bodyN ast\b"
                      && walk "Diagnostics/Analysis.clef" @"markReachableFunctions ast ex sym st\b"))
            "Baker and diagnostics both traverse syntax for reachability")

/// @spec-test: rule.saturation.authority@0239, rule.saturation.delta@0239, rule.saturation.closure@0239
/// @spec-test: rule.saturation.unbounded@0239, rule.saturation.incomplete@0239, rule.saturation.evidence@0239
let validateEvidence (trace: JsonElement) =
    let revision = label "revision" trace
    for consumer in ["analysis"; "proofKernel"; "projection"] do
        require (label consumer trace = revision) $"Divergent PHG revision for {consumer}"
    require ((field "limits" trace).EnumerateObject() |> Seq.isEmpty) "Unexpected default resource limit"
    require (label "stop" trace = "closure" && number "remaining" trace = 0)
        "Successful proof published without closure"
    let seen = HashSet<string * Set<string>>()
    let available = HashSet<string>()
    let tokens key item =
        let values = (field key item).EnumerateArray() |> Seq.map _.GetString() |> Set.ofSeq
        require (not values.IsEmpty && not (values |> Seq.exists String.IsNullOrWhiteSpace)) $"Invalid {key}"
        values
    let mutable kernel = false
    let mutable analysis = false
    for round in (field "rounds" trace).EnumerateArray() do
        let changes = tokens "changes" round
        for change in changes do
            require (available.Add change) $"Repeated change {change}"
        for step in (field "inferences" round).EnumerateArray() do
            let inference, inputs = label "inference" step, tokens "inputs" step
            if inference.StartsWith("caller-index/") then
                let input = inputs |> Seq.find (fun key -> key.StartsWith(inference + "/"))
                let extent = input.Split('@').[0].Replace("caller-index/", "caller-extent/")
                require (label "consumer" step = "proofKernel" && inputs.Contains extent && not (changes.Contains extent))
                    $"Missing matching caller extent for {inference}"
            if inference.StartsWith("from-end-discharge/") || inference.StartsWith("range-discharge/") || inference.StartsWith("mask-discharge/") || inference.StartsWith("bounds-conflict/") || inference.StartsWith("extent-discharge/") || inference.StartsWith("extent-unsettled/") then
                let extent = "extent/" + inference.Split('/').[1]
                require (label "consumer" step = "proofKernel" && inputs.Contains extent && not (changes.Contains extent))
                    $"Missing earlier analysis evidence for {inference}"
            require (inputs |> Set.forall available.Contains) $"Unavailable input for {inference}"
            require (not (Set.intersect inputs changes).IsEmpty) $"No changed input for {inference}"
            require (seen.Add(inference, inputs)) $"Repeated {inference} with unchanged inputs {inputs}"
            match label "consumer" step with
            | "analysis" -> analysis <- true
            | "proofKernel" -> kernel <- true
            | other -> failwithf "Unexpected inference by %s" other
    require (kernel && analysis) "Missing semantic or ProofKernel inference evidence"

/// @spec-test: rule.saturation.identity@0239, rule.saturation.evidence@0239, rule.saturation.revision@0239
let pathEvidence work =
    let program = source """let mag (x: int) : int =
    ensure fun r -> r >= 0
    if x < 0 then 0 else x
prove branches (x: int) =
    let k = if x < 0 then 0 else x
    prove (k >= 0)
    ()
prove terminal (x: int) =
    let k = if x < 0 then 0 else x
    ensure (k >= 0)""" "mag 1"
    let paths flags =
        let outcome, json = compileWith work flags program
        accepted 6 0 outcome
        let journal = field "saturation" json
        validateEvidence journal
        let inputs =
            (field "rounds" journal).EnumerateArray()
            |> Seq.collect (fun round -> (field "inferences" round).EnumerateArray())
            |> Seq.filter (fun step -> (label "inference" step).StartsWith("contract/"))
            |> Seq.map (fun step -> label "inference" step, (field "inputs" step).GetRawText())
            |> Set.ofSeq
        require (inputs.Count = outcome.Contracts && inputs |> Seq.countBy fst |> Seq.forall (fun (_, count) -> count = 2))
            $"Incomplete contract paths {inputs}"
        inputs
    let cold = paths ["--no-cache"]
    let cache = ["--cache-dir"; Path.Combine(work, "path-cache")]
    require (paths cache = cold && paths cache = cold) "Contract paths changed during cache replay"

/// @spec-test: rule.saturation.revision@0239, rule.saturation.projection@0239
let replayEvidence work =
    let program = source """let limited (x: int) : int =
    require (x >= 0)
    require (x < 20)
    x
let run (x: int) : int =
    check (x >= 0 && x < 20) then limited x else 0""" "run 1"
    let snapshot flags =
        let outcome, json = compileWith work flags program
        require (outcome.Accepted && outcome.Contracts = 5 && outcome.Obligations = 1 && outcome.Pending = 1)
            $"Expected the dynamic check and both call premises, got {outcome}"
        let journal = field "saturation" json
        validateEvidence journal
        let contracts =
            (field "rounds" journal).EnumerateArray()
            |> Seq.collect (fun round -> (field "inferences" round).EnumerateArray())
            |> Seq.filter (fun step -> (label "inference" step).StartsWith("contract/"))
            |> Seq.map (fun step -> step.GetRawText())
            |> Set.ofSeq
        require (contracts.Count = outcome.Contracts) "Lost call premise on replay"
        outcome, contracts
    let cold = snapshot ["--no-cache"]
    let cache = ["--cache-dir"; Path.Combine(work, "replay-cache")]
    require (snapshot cache = cold && snapshot cache = cold) "Warm proof changed a dependency or standing"

let evidence work =
    let outcome, json = compile work (source positive "pos 1")
    accepted 2 0 outcome
    validateEvidence (field "saturation" json)
    let chain = [for i in 1 .. 80 -> $"let hop{i} (n: int) : int = hop{i-1} n"] |> String.concat "\n"
    let deep, doc = compile work (source (positive + "\nlet hop0 (n: int) : int = n\n" + chain) "hop80 (pos 1)")
    accepted 2 0 deep
    let journal = field "saturation" doc
    validateEvidence journal
    let reached =
        (field "rounds" journal).EnumerateArray()
        |> Seq.collect (fun round -> (field "inferences" round).EnumerateArray())
        |> Seq.filter (fun step -> (label "inference" step).StartsWith("reach/"))
        |> Seq.length
    let reachDepth = Dictionary<string,int>()
    for round in (field "rounds" journal).EnumerateArray() do
        for step in (field "inferences" round).EnumerateArray() do
            let name = label "inference" step
            if name.StartsWith("reach/") then
                let inputs = (field "inputs" step).EnumerateArray() |> Seq.map _.GetString() |> Seq.toList
                let depth =
                    match inputs with
                    | [root] when root.StartsWith(name + "/-1@") -> 0
                    | [edge; parent] when reachDepth.ContainsKey parent && edge.StartsWith(name + "/" + parent.Substring(6) + "@") ->
                        reachDepth.[parent] + 1
                    | _ -> failwith $"Missing reachability dependency at {name} with {inputs}"
                require (reachDepth.TryAdd(name, depth)) $"Repeated reachability at {name}"
    require (Seq.max reachDepth.Values >= 80) "Missing transitive path through 80 calls"
    require (reached >= 83) $"Missing reachable functions from saturation trace ({reached})"
    let puritySteps trace =
        (field "rounds" trace).EnumerateArray()
        |> Seq.collect (fun round -> (field "inferences" round).EnumerateArray())
        |> Seq.filter (fun step -> (label "inference" step).StartsWith("purity/"))
    require (puritySteps journal |> Seq.isEmpty) "Spurious effect on a pure call chain"
    let effect = "\nlet hop0 (n: int) : int =\n    Console.writeln (Format.int n)\n    n\n"
    let impure, changed = compile work (source (positive + effect + chain) "hop80 (pos 1)")
    accepted 2 0 impure
    let trace = field "saturation" changed
    validateEvidence trace
    let depths = Dictionary<string,int>()
    for step in puritySteps trace do
        let name = label "inference" step
        let inputs = (field "inputs" step).EnumerateArray() |> Seq.map _.GetString() |> Seq.toList
        let depth =
            match inputs with
            | [_] when depths.Count = 0 -> 0
            | [_; cause] when depths.ContainsKey cause -> depths.[cause] + 1
            | _ -> failwith $"Missing prior effect for {name} with inputs {inputs}"
        require (number "result" step = 0 && depths.TryAdd(name, depth)) $"Invalid purity transfer at {name}"
    require (depths.Count > 0 && Seq.max depths.Values >= 80) "Effect failed to cross 80 dependent calls"

// Exercise the checker independently of compiler support for the trace.
// The live compiler probe above is mandatory even when these controls pass.
let evidenceControls () =
    let sample = """{
        "revision":"r", "analysis":"r", "proofKernel":"r", "projection":"r",
        "limits":{}, "stop":"closure", "remaining":0,
        "rounds":[
            {"changes":["call"], "inferences":[
                {"consumer":"analysis","inference":"resolve","inputs":["call"]}]},
            {"changes":["target"], "inferences":[
                {"consumer":"proofKernel","inference":"require","inputs":["call","target"]}]}
        ]}"""
    let check (text: string) =
        use doc = JsonDocument.Parse text
        validateEvidence doc.RootElement
    check sample
    let duplicate = """{"consumer":"analysis","inference":"resolve","inputs":["call"]}"""
    for before, after in
        [ "\"proofKernel\":\"r\"", "\"proofKernel\":\"s\""
          "\"limits\":{}", "\"limits\":{\"rounds\":32}"
          "\"remaining\":0", "\"remaining\":1"
          "\"closure\"", "\"exhausted\""
          duplicate, duplicate + "," + duplicate
          "[\"call\",\"target\"]", "[\"call\"]"
          "[\"call\",\"target\"]", "[\"missing\",\"target\"]"
          "\"consumer\":\"proofKernel\"", "\"consumer\":\"projection\"" ] do
        let invalid = sample.Replace(before, after)
        let rejected =
            try
                check invalid
                false
            with Failure _ -> true
        require rejected $"Evidence validator accepted mutation {after}"

let coverage () =
    let keys pattern (input: string) =
        Regex.Matches(input, pattern) |> Seq.map (fun m -> m.Groups.[1].Value) |> Set.ofSeq
    let rules = keys @":::add\{key=(rule\.saturation\.[\w-]+) " (read "spine/0239-phg-information-saturation.md")
    let anchors = keys "<a id=\"(rule\\.saturation\\.[\\w-]+)\">" (read "spec/03-operation-placement.md")
    let pins =
        File.ReadAllLines(Path.Combine(__SOURCE_DIRECTORY__, "Gates.fs"))
        |> Array.filter (fun line -> line.StartsWith("/// @spec-test:"))
        |> String.concat "\n" |> keys @"(rule\.saturation\.[\w-]+)@0239\b"
    require (not rules.IsEmpty && rules = anchors && rules = pins)
        $"Saturation spine, rendered anchors and test pins differ. Missing anchors {rules - anchors}, missing tests {rules - pins}, stale tests {pins - rules}"
    use manifest = JsonDocument.Parse(read "theories/runners.json")
    let entries = (field "runners" manifest.RootElement).EnumerateArray()
    for mode in ["conformance"; "drift"] do
        let name = "phg-saturation-" + mode
        let entry = entries |> Seq.filter (fun item -> label "name" item = name) |> Seq.exactlyOne
        let args = (field "args" entry).EnumerateArray() |> Seq.map _.GetString() |> Seq.toList
        require ((field "enabled" entry).GetBoolean() && label "command" entry = "dotnet"
                 && label "verifyMode" entry = "verify"
                 && args = ["fsi"; "--nologo"; "--exec"; "tests/phg-saturation/run.fsx"; mode])
            $"Missing or misdirected {name} runner"

/// @spec-test: rule.saturation.delta@0239, rule.saturation.evidence@0239
let storageEvidence work =
    let body = "let read (a: int array) : int = a.[0]\nlet useIt (a: int array) : int = read a"
    let result, doc = compile work (source body "let xs : int array = Array.create 1 0\n    useIt xs")
    accepted 0 2 result
    let rows = Dictionary<int,int>()
    let mutable propagated = 0
    for round in (field "rounds" (field "saturation" doc)).EnumerateArray() do
        for step in (field "inferences" round).EnumerateArray() do
            if (label "inference" step).StartsWith("storage/") then
                let key = (field "inputs" step).[0].GetString()
                let token = Regex.Match(key, @"^storage/(\d+)/(\d+)@(\d+)$")
                require token.Success $"Malformed storage change {key}"
                let part (i: int) = Int32.Parse(token.Groups.[i].Value)
                let site, cause, delta = part 1, part 2, part 3
                let mutable prev = 0
                rows.TryGetValue(site, &prev) |> ignore
                require (delta > 0 && prev &&& delta = 0 && (prev ||| delta) = number "result" step)
                    $"Storage update was redundant or lost information at {key}"
                if cause <> site then
                    require (rows.ContainsKey cause && rows.[cause] &&& delta = delta) $"Unjustified transfer {key}"
                    if delta &&& 4 <> 0 then propagated <- propagated + 1
                rows.[site] <- prev ||| delta
    require (propagated >= 4) "Read dependency did not propagate through callers"

/// @spec-test: rule.saturation.evidence@0239, rule.saturation.closure@0239
let frontierEvidence work =
    let program = source positive "pos 1"
    let cache = ["--cache-dir"; Path.Combine(work, "frontier")]
    let run flags =
        let outcome, json = compileWith work flags program
        accepted 2 0 outcome
        let trace = field "saturation" json
        validateEvidence trace
        let mutable queued, taken, peak = 0, 0, 0
        let origins = ResizeArray<string>()
        let observe row =
            let q, t = number "scheduled" row, number "taken" row
            require (q >= queued && t >= taken && q >= t && q - t = number "remaining" row)
                $"Invalid frontier transition from {queued}/{taken} to {q}/{t}"
            queued <- q
            taken <- t
            peak <- max peak (q - t)
        for round in (field "rounds" trace).EnumerateArray() do
            observe round
            for step in (field "inferences" round).EnumerateArray() do
                if (label "inference" step).StartsWith("contract/") then origins.Add(label "origin" round)
        observe trace
        require (peak > 0 && queued = taken && origins.Count = outcome.Contracts) "Missing live frontier or contract publications"
        Set.ofSeq origins
    require (run ["--no-cache"] = set ["kernel"]) "Cold result did not originate in the kernel"
    run cache |> ignore
    require ((run cache).Contains "cache") "No replayed contract recorded"

/// @spec-test: rule.saturation.authority@0239, rule.saturation.dependencies@0239, rule.saturation.revision@0239
let writeEvidence work =
    let pars = [for n in 1..65 -> $"(p{n}: int)"] |> String.concat " "
    let args = [for n in 1..65 -> string n] |> String.concat " "
    let program dst =
        source $"let setter {pars} (dst: int array) : unit = dst.[0] <- 7\nlet test () : int =\n    let a : int array = Array.create 1 0\n    let b : int array = Array.create 1 0\n    a.[0] <- 4\n    setter {args} {dst}\n    prove (a.[0] = 4)\n    a.[0]" "test ()"
    let cache = ["--cache-dir"; Path.Combine(work, "formal-write")]
    for flags in [["--no-cache"]; cache; cache; ["--no-cache"; "--jobs"; "2"]] do
        let good, doc = compileWith work flags (program "b")
        accepted 1 8 good
        let trace = field "saturation" doc
        validateEvidence trace
        let depths = Dictionary<string,int>()
        for round in (field "rounds" trace).EnumerateArray() do
            for step in (field "inferences" round).EnumerateArray() do
                let name = label "inference" step
                if name.StartsWith("parameter-write/") then
                    let keys = (field "inputs" step).EnumerateArray() |> Seq.map _.GetString() |> Seq.toList
                    let depth =
                        match keys with
                        | [seed] when seed.EndsWith("@0") -> 0
                        | [edge; parent] when depths.ContainsKey parent && edge.EndsWith("@" + parent.Split('/').[1]) ->
                            depths.[parent] + 1
                        | _ -> failwith $"Missing write dependency for {name} with {keys}"
                    require (number "result" step = 1 && depths.TryAdd(name, depth)) $"Duplicate write {name}"
        require (depths.Count > 0 && Seq.max depths.Values >= 4) "No write path through the formal, argument and local"
        compileWith work flags (program "a") |> fst |> rejected 8

/// @spec-test: rule.saturation.dependencies@0239, rule.saturation.delta@0239, rule.saturation.revision@0239, rule.saturation.evidence@0239
let revisionEvidence work =
    let flags name = ["--cache-dir"; Path.Combine(work, name); "--emit-dossier"; Path.Combine(work, name + ".json")]
    let program k comparison =
        source $"""let leaf (x: int) : int = x + {k}
let independent () : int =
    prove (2 > 1)
    1
let mid (x: int) : int = leaf x
let outer (x: int) : int = mid x
let test () : int =
    prove (outer 1 {comparison} 2)
    0""" "test () + independent ()"
    let cache = flags "revision"
    let snapshot k =
        let result, json = compileWith work cache (program k ">=")
        accepted 2 0 result
        let trace = field "saturation" json
        validateEvidence trace
        [ for round in (field "rounds" trace).EnumerateArray() do
              for step in (field "inferences" round).EnumerateArray() do
                  yield label "inference" step, round, step ]
    let origins rounds =
        [ for (name: string), round, _ in rounds do
              if name.StartsWith("contract/") then yield label "origin" round ]
    require (origins (snapshot 1) = ["kernel"; "kernel"]) "Unprimed results did not come from the kernel"
    let warm = snapshot 1
    require (origins warm = ["cache"; "cache"] && warm |> List.forall (fun (n,_,_) -> not (n.StartsWith("invalidate/"))))
        "Recomputed a settled proof on unchanged inputs"
    let edited = snapshot 2
    require (origins edited = ["cache"; "kernel"]) "Failed to retain the independent proof or replayed an invalid dependent"
    let invalid = [for name, _, step in edited do if name.StartsWith("invalidate/") then yield name, step]
    require (invalid.Length = 5) "Expected exactly the leaf, both intermediaries, the proof and the entry point"
    for (dependency,_), (caller,step) in List.pairwise invalid do
        let inputs = (field "inputs" step).EnumerateArray() |> Seq.map _.GetString()
        require (Seq.contains dependency inputs) $"Missing dependency from {dependency} to {caller}"
    let prime = flags "refuted"
    compileWith work prime (program 1 "=") |> fst |> accepted 2 0
    let changed = program 2 "="
    let fresh = compile work changed |> fst
    rejected 9 fresh
    require (fresh.Refuted = 1 && fst (compileWith work prime changed) = fresh)
        "Reused a false proof across a change three calls away"

/// @spec-test: rule.saturation.identity@0239, rule.saturation.revision@0239, rule.saturation.projection@0239
let relocatedCall work =
    let program extra limit =
        source $"""let bounded (x: int) : int =
    require (x > 0)
    require (x <= {limit})
    x
{extra}
let useBound () : int = bounded 3""" "useBound ()"
    let cache = ["--cache-dir"; Path.Combine(work, "moved-call"); "--emit-dossier"; Path.Combine(work, "moved.json")]
    let moved = "let unrelated (x: int) : int = x + 1"
    let snapshot flags text =
        let result, json = compileWith work flags text
        accepted 4 0 result
        let journal = field "saturation" json
        validateEvidence journal
        [for round in (field "rounds" journal).EnumerateArray() do
             for step in (field "inferences" round).EnumerateArray() do
                 if (label "inference" step).StartsWith("contract/") then
                     yield label "origin" round, step.GetRawText()]
    snapshot cache (program "" 3) |> ignore
    let replay = snapshot cache (program moved 3)
    let clean = snapshot ["--no-cache"] (program moved 3)
    require (replay.Length = 4 && replay |> List.forall (fun (origin,_) -> origin = "cache") &&
             List.map snd clean = List.map snd replay) "Replayed a stale predicate site or discarded an unchanged call"
    let edited = program moved 2
    let cold = compile work edited |> fst
    rejected 7 cold
    require (fst (compileWith work cache edited) = cold) "Changed second precondition did not invalidate the warm caller"

/// @spec-test: rule.saturation.projection@0239, rule.saturation.revision@0239
let bareCallEvidence work =
    let program = source (positive + "\nprove (pos 1 = 1)") "0"
    let cache = ["--cache-dir"; Path.Combine(work, "bare-call"); "--emit-dossier"; Path.Combine(work, "bare.json")]
    let snapshot () =
        let result, json = compileWith work cache program
        accepted 3 0 result
        let trace = field "saturation" json
        validateEvidence trace
        [ for round in (field "rounds" trace).EnumerateArray() do
              for step in (field "inferences" round).EnumerateArray() do
                  if (label "inference" step).StartsWith("contract/") then yield step.GetRawText() ]
    let first = snapshot ()
    require (first.Length = 3 && first = snapshot ()) "Bare proof replay omitted the call precondition"

/// Replay the distance improvements, including coalesced updates. Each dequeue
/// must use the latest path value and every reuse must follow an empty queue.
/// @spec-test: rule.saturation.delta@0239, rule.saturation.closure@0239, rule.saturation.evidence@0239
let distanceEvidence work =
    let program = """module Probe
let m (a: int array) (s: int) : int =
    require (a.Length > 0)
    a.[0]
let k (a: int array) (s: int) : int =
    require (a.Length > 0)
    a.[0] + a.[0]
prove transit (x: int array) (y: int array) (a: int) (b: int) (c: int) =
    require (x.Length > 0 && y.Length > 0)
    require (x.[0] <= a && a <= b && b <= c && c <= y.[0] + 1)
    require (y.[0] <= x.[0] + 1)
    let d = (Distribution.of (m x 1), Distribution.of (m y 1))
    let e = (Distribution.of (k x 1), Distribution.of (k y 1))
    Distribution.compose d e
    |> Distribution.ensureDivergenceAtMost (1 + 2)
[<EntryPoint>]
let main (_argv: string array) : int = 0
"""
    let outcome, doc = compile work program
    accepted 10 0 outcome
    let trace = field "saturation" doc
    validateEvidence trace
    let seeded = HashSet<int * string>()
    let closed = HashSet<int * string>()
    let reused = HashSet<int * string>()
    let pending = HashSet<string>()
    let best = Dictionary<string, int64 * int>()
    let mutable active = None
    let mutable via = ""
    let mutable relaxations = 0
    let mutable lastRound = 0
    let mutable scheduled, taken = 0, 0
    let rounds = (field "rounds" trace).GetArrayLength()
    for step in (field "distanceSteps" trace).EnumerateArray() do
        let round = number "afterRound" step
        let q, t = number "scheduled" step, number "taken" step
        require (round >= lastRound && round <= rounds && q >= scheduled && t >= taken && q >= t && q - t = number "remaining" step)
            $"Invalid relational frontier {step}"
        lastRound <- round
        scheduled <- q
        taken <- t
        let source = label "source" step
        let key = number "graph" step, source
        let v = label "vertex" step
        let d = (field "distance" step).GetInt64()
        let strict = number "strict" step
        match label "action" step with
        | "seed" ->
            require (active.IsNone && seeded.Add key && v = source && d = 0L && strict = 0 && pending.Add v)
                $"Repeated or invalid source {step}"
            active <- Some key
            via <- ""
            best.Clear()
            best.Add(v, (0L, 0))
        | "take" ->
            require (active = Some key && pending.Remove v && best.[v] = (d, strict)) $"Stale dequeue {step}"
            via <- v
        | "improve" ->
            let previous, inherited = best.[via]
            let tag = number "tag" step
            let expected = if tag = 3 || tag = 4 then 1 else inherited
            require (active = Some key && label "via" step = via && expected = strict &&
                     previous + (field "weight" step).GetInt64() = d) $"Unsupported path {step}"
            match best.TryGetValue v with
            | true, (old, prior) -> require (d < old || (d = old && strict > prior)) $"Redundant change {step}"
            | _ -> ()
            best.[v] <- d, strict
            pending.Add v |> ignore
            relaxations <- relaxations + 1
        | "closed" ->
            require (active = Some key && pending.Count = 0 && closed.Add key) $"Premature closure {step}"
            active <- None
        | "reuse" ->
            require (active.IsNone && closed.Contains key) $"Unsupported reuse {step}"
            reused.Add key |> ignore
        | _ -> failwithf "Unsettled path %A" step
    require (active.IsNone && pending.Count = 0 && seeded.Count = 2 && closed.SetEquals seeded &&
             reused.SetEquals closed && relaxations >= 8 && scheduled <= number "scheduled" trace &&
             taken <= number "taken" trace) "Missing path, work, or reuse evidence"

/// @spec-test: rule.saturation.dependencies@0239, rule.saturation.evidence@0239, rule.saturation.closure@0239
/// @spec-test: rule.saturation.projection@0239, rule.saturation.revision@0239, rule.mutable-storage.reads-same-value@0040
let guardEvidence work =
    let program value =
        source $"let f (n: int) : int =\n    ensure fun r -> r >= 0\n    let mutable x = 0\n    match n with\n    | 9 when (x <- 1; false) -> 4\n    | k when (x <- {value}; false) -> 7\n    | _ -> x" "f 0"
    let cache = ["--cache-dir"; Path.Combine(work, "guard-replay")]
    let cold, doc = compile work (program "2")
    accepted 1 0 cold
    let trace = field "saturation" doc
    validateEvidence trace
    require (number "pendingDependencies" trace = 0) "Unfinished guard path"
    let entries =
        [ for round in (field "rounds" trace).EnumerateArray() do
              for step in (field "inferences" round).EnumerateArray() do
                  let rule = label "inference" step
                  if rule.StartsWith "guard-" then
                      let keys = (field "inputs" step).EnumerateArray() |> Seq.map _.GetString() |> Set.ofSeq
                      let input = keys |> Seq.filter (fun key -> key.StartsWith(rule + "/")) |> Seq.exactlyOne
                      let parts = input.Split('/', '@')
                      yield parts.[0], int parts.[1], int parts.[2], int parts.[3], number "result" step, keys ]
    let byKind kind = entries |> List.filter (fun (name,_,_,_,_,_) -> name = kind)
    let flows = byKind "guard-flow"
    require (flows.Length = 2 && (byKind "guard-write").Length = 2) "Missing guard/write incidence"
    let export = Path.Combine(work, "guard.fphg")
    let rc, stdout, stderr = invoke work ["phg"; Path.Combine(work, "Probe.clef"); "--v4"; "-o"; export]
    require (rc = 0) $"Could not export guard control {stdout} {stderr}"
    let graph = File.ReadAllBytes export
    let nodes = BitConverter.ToInt32(graph, 24)
    let align n = (n + 7) &&& ~~~7
    let link col i =
        require (i >= 0 && i < nodes - 1) $"Invalid guard participant {i}"
        BitConverter.ToInt32(graph, 96 + align nodes + col * align (4 * nodes) + 4 * (i + 1))
    let parent i = link 0 i - 1
    let mutable nextArm = -1
    let mutable version = 0
    let mutable binder = -1
    for _,arm,guard,selected,rejected,_ in flows do
        let row kind = byKind kind |> List.filter (fun (_,site,_,_,_,_) -> site = arm) |> List.exactlyOne
        let _,_,site,root,target,_ = row "guard-write"
        let _,_,source,before,after,_ = row "guard-version"
        let _,_,checkedRoot,effects,_,inputs = row "guard-transfer"
        let _,_,joinedRoot,consumed,paths,pathInputs = row "guard-path"
        require (parent guard = arm && parent selected = arm && parent rejected = parent arm
                 && link 1 guard = arm + 1 && (nextArm < 0 || nextArm = arm))
            $"Guard successors disagree with the exported graph at {arm}"
        require (parent site = root && root = guard && target > 0 && link 2 site = target && (binder = -1 || target = binder))
            $"Wrong mutable binder or write at {arm}"
        require (selected <> rejected && source = guard && before = version && after = guard + 1)
            $"Stale storage version at {arm}"
        require (checkedRoot = guard && effects = 8 && inputs.Contains $"guard-version/{arm}"
                 && inputs.Contains $"guard-flow/{arm}" && pathInputs.Contains $"guard-transfer/{arm}"
                 && joinedRoot = guard && consumed = after && paths &&& 2 <> 0)
            $"Incomplete fallthrough at {arm}"
        version <- arm + 1
        binder <- target
        nextArm <- rejected
    for flags in [cache; cache; ["--no-cache"; "--jobs"; "2"]; ["--no-cache"; "--jobs"; "3"]] do
        let result, json = compileWith work flags (program "2")
        let projection = field "saturation" json
        require (result = cold && label "stop" projection = "closure" && number "pendingDependencies" projection = 0)
            $"Guard projection changed with {flags}"
    let bad = program "-1"
    let rejectedFresh, _ = compile work bad
    rejected 3 rejectedFresh
    require (fst (compileWith work cache bad) = rejectedFresh) "Reused a stale guard write"

/// @spec-test: rule.saturation.revision@0239, rule.saturation.delta@0239, rule.saturation.dependencies@0239
let guardRevision work =
    let program limit =
        source $"""let pos (x: int) : int =
    require (x > {limit})
    x
let independent () : int =
    prove (2 > 1)
    1
let f (n: int) : int =
    let g = pos
    match n with
    | k when g 1 = 0 -> 5
    | _ -> 0""" "f 0 + independent ()"
    let flags = ["--cache-dir"; Path.Combine(work, "guard-caller")]
    let snapshot limit =
        let outcome, json = compileWith work flags (program limit)
        let trace = field "saturation" json
        if outcome.Accepted then validateEvidence trace
        else
            require (label "stop" trace = "incomplete" && label "proofKernel" trace = label "revision" trace)
                "Rejected guard published a completed analysis"
        let rounds = (field "rounds" trace).EnumerateArray() |> Seq.toList
        let entries =
            [ for round in rounds do
                  for step in (field "inferences" round).EnumerateArray() do
                      yield label "inference" step, round ]
        let origins = [for name, round in entries do if name.StartsWith("contract/") then yield label "origin" round]
        let changed = [for name, _ in entries do if name.StartsWith("invalidate/") then yield name]
        outcome, origins, changed
    let first, _, _ = snapshot 0
    accepted 3 0 first
    let warm, origins, changed = snapshot 0
    require (warm = first && origins = ["cache"; "cache"; "cache"] && changed.IsEmpty) "Unchanged guard was recomputed"
    for limit in [-1; 1] do
        let edited, editedOrigins, invalid = snapshot limit
        if limit = 1 then rejected 11 edited else accepted 3 0 edited
        require (edited = fst (compile work (program limit)) && editedOrigins = ["kernel"; "cache"; "kernel"]
                 && invalid = ["invalidate/0"; "invalidate/2"; "invalidate/3"])
            $"Stale guard caller or unnecessary sibling invalidation {editedOrigins} {invalid}"

let drift work check =
    check "guard call through an alias invalidates only dependents" (fun () -> guardRevision work)
    check "guard edges, post-state versions and projections" (fun () -> guardEvidence work)
    check "paths close once and replay across consumers" (fun () -> distanceEvidence work)
    check "module proof retains nested calls" (fun () -> bareCallEvidence work)
    check "transitive proof invalidation with a stable sibling" (fun () -> revisionEvidence work)
    check "call preconditions relocated and rechecked" (fun () -> relocatedCall work)
    check "shared parameter write incidence and disjointness" (fun () -> writeEvidence work)
    check "live frontier and contract publication" (fun () -> frontierEvidence work)
    check "spine, rendered anchors and test coverage" coverage
    check "evidence validator controls" evidenceControls
    check "exported PHG ownership" (fun () -> ownership work)
    check "return and proof path evidence" (fun () -> pathEvidence work)
    check "cached call predicates and dynamic obligations" (fun () -> replayEvidence work)
    check "analysis and proof saturation evidence" (fun () -> evidence work)
    check "monotone PHG storage propagation" (fun () -> storageEvidence work)
    sourceDrift check

let run mode =
    let work = Directory.CreateTempSubdirectory("clef-saturation-")
    let mutable failures = 0
    let mutable tests = 0
    let check name test =
        tests <- tests + 1
        try test ()
        with ex ->
            failures <- failures + 1
            eprintfn "FAIL %s — %s" name (Regex.Replace(ex.Message, @"\s+", " "))
    try
        match mode with
        | "conformance" -> conformance work.FullName check
        | "drift" -> drift work.FullName check
        | _ -> invalidArg "mode" "Expected conformance or drift"
        printfn "PHG saturation %s: %d passed, %d failed" mode (tests - failures) failures
        if failures = 0 && tests > 0 then 0 else 1
    finally
        work.Delete(true)
