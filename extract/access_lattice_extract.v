From Stdlib Require Import Extraction ExtrOcamlBasic.
From ClefSpec.Semantics Require Import AccessLattice.

Extraction "access_lattice.ml"
  AccessLattice.accNeither
  AccessLattice.accReadOnly
  AccessLattice.accWriteOnly
  AccessLattice.accReadWrite
  AccessLattice.accJoin
  AccessLattice.accMeet
  AccessLattice.accLe
  AccessLattice.projectPerm
  AccessLattice.canConvert
  AccessLattice.opDemand
  AccessLattice.traceDemand.
