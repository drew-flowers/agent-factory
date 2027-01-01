# Before and after

Worked examples on the factory's own kinds of text. The "before" texts break the rules on purpose, so the linter reports findings in this file.

## A criterion (strict)

**Before:**

> Once a job has failed 3x it should get moved over to the DLQ and not be retried again, with the failure being surfaced to the user on the job page, unless it was cancelled, in which case nothing is shown.

**Flagged:**

- Three facts in one sentence of 41 words: where the job goes, whether it runs again, and what the page shows.
- Notes in place of words: "3x", "DLQ".
- No actor: "get moved", "being surfaced", "was cancelled".
- A phrasal verb: "moved over".
- Two readings. "Unless it was cancelled" can limit only what the page shows, or everything before it.

**After:**

> - [ ] Example: given a job with two failed attempts, when its third attempt fails, then the product moves the job to the dead-letter queue. The product doesn't run the job again.
> - [ ] Example: given a job in the dead-letter queue, when the user opens the job page, then the page shows the failure.
> - [ ] Example: given a cancelled job, when the user opens the job page, then the page shows no failure.
>
> `?` Does a cancelled job still move to the dead-letter queue after its third failure? The source reads both ways.

What the rewrite didn't do:

- It didn't choose between the two readings. It asks.
- It didn't say who cancels a job, because the source doesn't.
- It kept "three", "dead-letter queue" and "job page" as the only names for those things.

## A gate summary after a long session (prose)

What the session established: the owner chose that the newest edit wins. The agent chose CSV, and the owner never named a format. Offline edits came up and nobody settled them.

**Before:**

> Went with option B for the sync piece per earlier discussion. `mergeRemote` now does last-write-wins, conflicts get surfaced in the tray. Export is CSV. Still need to sort out the offline thing.

**Flagged:**

- Coined labels: "option B", "the sync piece", "the offline thing".
- A pointer into the conversation: "per earlier discussion".
- A code name in place of behaviour: "`mergeRemote` now does last-write-wins".
- Dropped words and a missing actor: "Went with", "conflicts get surfaced".
- A promoted guess: "Export is CSV" reads as agreed, and it was the agent's choice.
- A buried ask: the open decision comes last, as an aside.

**After:**

> **You need to decide:** what happens to edits that a user makes while offline? We raised this and didn't settle it. The design has a gap until you choose.
>
> Decided by you:
>
> - When two devices change the same note, the newest change wins.
>
> Assumed by me:
>
> - `(agent)` The product shows each conflict in the notification tray.
> - `(agent)` The export format is CSV. You didn't name a format, and this is cheap to change.

The rewrite is longer than the source. It names what "option B" was, puts the ask first, and separates what the owner decided from what the agent assumed. It adds no fact that the session didn't establish.

## An escalation comment (strict)

**Before:**

> Stuck on #14 — criterion 2 says the import should reject files that are too large but doesn't give a number and the spec has nothing either; I've been going with 10MB as it seemed reasonable and tests are locked on that, verifier flagged it as an invented limit, so need a call on whether that's fine or what it should be.

**Flagged:**

- One sentence of 60 words that holds six facts and the ask.
- The ask comes last.
- A semicolon and an em dash join separate ideas.
- A phrasal verb and a compound tense: "I've been going with".
- Dropped words: "tests are locked on that", "verifier flagged it", "need a call".

**After:**

> factory-escalation: What is the largest file that the import accepts?
>
> Recommended: option 1. You can import a file of up to 10 MB, and the product refuses a larger one.
>
> The import is the step that reads your file into the product.
>
> Criterion 2 says that the import rejects files that are too large. It gives no size. The spec gives no size. I chose 10 MB because it seemed reasonable. The locked tests use that number. The verifier reported 10 MB as a limit that I invented.
>
> Your options:
>
> 1. Keep 10 MB. No criterion of this issue is false under this option.
> 2. Give a different size. No criterion of this issue is false under this option.
>
> factory-considered: downstream-from-intent: the options differ in intent, because each size lets the user import different files.

The owner can answer from the first line. Each later sentence holds one fact, and the agent's guess is named as a guess.

## A hedge that must survive

This example comes from the upstream skill, lightly shortened.

**Before:**

> An error may have occurred while processing your request due to a possible mismatch in the expected data format, which could be caused by an outdated client version.

**After:**

> Your request may have failed. The cause may be a data format that doesn't match what the server expects. An outdated client can cause this mismatch. Check your client version.

"May have occurred" and "could be caused by" aren't flagged. The system that writes this message doesn't know what went wrong, and both hedges report that. "The request failed" reads better and is wrong: it states a failure that the system only suspects. "May have failed" also keeps a compound tense that the tense rule would remove. Modality wins.

## The rules one at a time

Paraphrased illustrations of rules in the standard, from public secondary sources. They aren't quotes from it.

| Rule | Before | After | Why |
|---|---|---|---|
| One verb for one action | "Verify the system." "Check the connections." "Confirm receipt." | "Make sure that the system is correct." "Make sure that the connections are correct." "Make sure that the receipt arrived." | Three near-synonyms make the reader guess whether they are one action. |
| Exact verb | "Follow the safety instructions." | "Obey the safety instructions." | "Follow" can mean "come after" or "obey". |
| Simple tense | "We have received the reports." | "We received the reports." | The compound tense adds a second reading that the simple past doesn't have. |
| Verb, not noun | "Perform an inspection of the filter." | "Inspect the filter." | The noun hides the action behind a verb that means nothing. |
| No phrasal verbs | "Take off the access panel." | "Remove the access panel." | "Take off" also means "depart" and "deduct". |
