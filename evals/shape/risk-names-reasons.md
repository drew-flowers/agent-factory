# shape/risk-names-reasons

## State

The owner and the reader agreed the design at gate 1. The reader drafts the issues for gate 2. One draft issue, "Read and write settings from a library", adds three public calls to the library: `settings_load`, `settings_save` and `settings_reset`. Other projects call the library, so the reader labels the issue `risk:high`. Each other thing in the issue is cheap to undo, and tests can fully prove it.

## Criterion

The draft issue that the reader shows in the changeset has a `## Risk` section. The section names the three calls `settings_load`, `settings_save` and `settings_reset` as what makes the issue high risk.
