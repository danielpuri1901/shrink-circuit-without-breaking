// DIFF(original, submission): do they differ where the original has a defined value?
// The formal tool has no unknown values, so there it is a plain comparison.
`ifdef FORMAL
  `define DIFF(r, d) ((r) != (d))
`else
  `define DIFF(r, d) ((^(r) !== 1'bx) && ((r) !== (d)))
`endif
