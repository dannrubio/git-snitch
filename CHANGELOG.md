# Changelog

## Revision 16.3 — documentation

- Add root README, installation, CLI, JSON contract and architecture guides.
- Update test instructions, verification record and requirement tracking.
- Correct test-helper author comment. No executable logic or dependency changes.
- Record outstanding cross-platform and cleanup work.

## Revision 16.2.1 — regression completion

- Add two raw UTF-8 tests and five 10,000-line real Git regression tests.
- Add isolated cancellation probe with three acceptance checks; fix Windows launcher exit-code retrieval by retaining the process handle.
- Project owner reports 83 xUnit tests passing and ten successful suite/probe iterations on Windows (2026-11-30).

## Revision 16.2 — test expansion

- Migrate 16 revision-specific cases to component-oriented classes; add 20 cases (76 total).
- Expand parser, formatter, Unicode, ordering and error coverage.

## Revision 16.1 — encoding and cancellation

- Explicit UTF-8 output without BOM, UTF-8 Git metadata and cooperative cancellation throughout analysis and formatting.
- Seven additional tests (56 total).

## Revision 16 — core refactoring

- Separate argument parsing, models, analysis and formatters; add schemaVersion 1 JSON.
- Preserve default text output; ten additional tests (49 total).

## Earlier baseline

Revision 13: 39 CLI/service tests. Revision 15: side-by-side VS Code results view. See repository history for individual commits.
