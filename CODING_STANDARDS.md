# Coding standards

- Units are visible. Calculations use SI units. Other units appear only in inputs and plots, and then the name carries a suffix (`_deg`, `_db`, `_dbm`). A tool cannot tell whether `angle` is in degrees or radians.
- Each function's help text states the units of every input and output. Inputs are validated in an `arguments` block.
- Calculation is kept separate from plotting. Functions in `src/` only return results. Plotting, printing and saving happen in scripts in `scripts/`, so all calculation can be tested.
- Reference values are independent. A test's expected value is calculated a different way or taken from a source named in a comment, and the tolerance is justified. Never copy an expected value from the function's own output: such a test can never fail.
- Each parameter value cites its source, so every number in the link budget can be traced. Reviewer: open every new source and check that it contains the number. Report any you cannot open.
- Commit messages: English, imperative ("Add fspl_db with unit tests").
- Tests are built one at a time. Each commit adds one new test, together with any code that test needs. Reviewer: check commit by commit, because the combined diff hides this. Run `git log --reverse --oneline -p <fixed-point>..HEAD | grep -E '^[0-9a-f]{7,} |^\+ *function +test[A-Za-z0-9_]*\('` to list each commit and its new tests. Report every commit that adds more than one new test, and any new behaviour that has no test.
- Every promise in a function's help text has a test: what it returns in special cases (such as "", NaN or a cap of 255) and which errors it raises. Reviewer: read each new or changed help text and report every promise that no test checks.
