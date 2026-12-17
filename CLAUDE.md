## Project conventions

- Run tests with `bash scripts/run_tests.sh`. For one file, use `bash scripts/run_tests.sh tests/<file>.m`. You can commit only after a run of all the tests has passed. Start one MATLAB run per command, with a timeout of 300000 ms. On MATLAB error 5001, stop and tell me.
- Code rules: CODING_STANDARDS.md.
- Code review: start both review sub-agents (Standards and Spec) with model "opus" and effort "high". Tell the Standards sub-agent to open every newly cited source itself and check the number against it, not just against docs/references.md.
- New domain terms: ask me before adding them to GLOSSARY.md.
- Guardrails: ask me before every `git push`. The repo is public: keep organiser material (rules, Mars Yard model, coordinates) and personal data out of it. Exception: single numbers from the rules, such as a power limit, are allowed when the source is cited. Never copy text from the rules.

## Agent skills

### Issue tracker

Issues live in GitHub Issues (`ERC27-COM/erc-digital-twin`). See `docs/agents/issue-tracker.md`.

### Triage labels

Default five-label vocabulary (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` at repo root + `docs/adr/`. See `docs/agents/domain.md`.
