From ClefSpec.Parsing Require Export ClefSamples ParallelFrontier.
Module VerifiedFiles.
(**md A whole-input root in the frontier chart corresponds to a derivation in the
imported Clef grammar. The two file examples specialize this equivalence to
the complete CCS token streams from the Composer sample. *)
Local Opaque ClefProductions.rules Normalize.compile ClefSamples.units_tokens ClefSamples.main_tokens.
Definition root (ts : list token) :=
  Surface.Span (Normalize.original ClefProductions.implementationFile) 0 (length ts).
Definition recognize := Frontier.recognize.
Definition parallel_recognize := ParallelFrontier.recognize.
Theorem whole_file_exact ts : In (root ts)
    (recognize (Normalize.compile ClefProductions.rules) ts) <->
    Normalize.derives ClefProductions.rules ts ClefProductions.implementationFile 0 (length ts).
Proof. unfold recognize,root. rewrite Frontier.recognize_exact. apply Normalize.normalize_exact. Qed.
Corollary units_in_chart : In (root ClefSamples.units_tokens)
    (recognize (Normalize.compile ClefProductions.rules) ClefSamples.units_tokens).
Proof. exact (proj2 (whole_file_exact _) ClefSamples.units_full_file). Qed.
Corollary main_in_parallel_chart cuts : In (root ClefSamples.main_tokens)
    (parallel_recognize cuts (Normalize.compile ClefProductions.rules) ClefSamples.main_tokens).
Proof. unfold parallel_recognize. rewrite ParallelFrontier.chart_exact.
  exact (proj2 (whole_file_exact _) ClefSamples.main_full_file). Qed.
End VerifiedFiles.
