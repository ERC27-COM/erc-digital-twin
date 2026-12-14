# Coding standards

- Units are visible. Calculations use SI units. Other units appear only in inputs and plots, and then the name carries a suffix (`_deg`, `_db`, `_dbm`). A tool cannot tell whether `angle` is in degrees or radians.
- Each function's help text states the units of every input and output. Inputs are validated in an `arguments` block.
- Calculation is kept separate from plotting. Functions in `src/` only return results. Plotting, printing and saving happen in scripts in `scripts/`, so all calculation can be tested.
- Reference values are independent. A test's expected value is calculated a different way or taken from a source named in a comment, and the tolerance is justified. Never copy an expected value from the function's own output: such a test can never fail.
- Each parameter value cites its source, so every number in the link budget can be traced.
- Commit messages: English, imperative ("Add fspl_db with unit tests").
