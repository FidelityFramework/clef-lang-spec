#load "Gates.fs"

match fsi.CommandLineArgs with
| [| _; mode |] -> exit (PhgSaturation.run mode)
| _ -> failwith "Expected one argument, conformance or drift"
