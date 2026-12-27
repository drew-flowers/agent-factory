# 0106. State each rule in one place, and link it from the others

## Context

A rule of the factory is often stated in several specs and skills. One spec gives the rule, another repeats it in a summary, and a skill repeats it for its reader. A change to the rule then has to find each copy. The factory already searches for the other places before the build and again in the verifier. The search still misses copies, because a copy uses other words than the rule. Some copies come from the criteria themselves, which ask for the same rule in two files.

An agent that reads the old copy follows the old rule, and nothing tells it that the rule changed.

## Decision

- Each rule, with its exceptions and its lists, is in one place. For the specs, that is a section of a spec. For the skills, it is a section of a skill. Each other place names the subject and links that section. It states no part of the rule.
- A summary of a skill or of an area says what its job is, and links the rules.
- When a change edits a rule that has copies, it turns each copy into a link. It doesn't write the new rule into the copy.
- A criterion names the one place that states a rule. For each other place, it asks for the link.

## Options rejected

- **A better search for the copies:** a search finds words, and a copy has other words. Each new copy also makes the next search longer.
- **A script that finds copies:** no script can judge that two sentences state one rule.
- **One file for the rules of the specs and the skills:** a skill ships to other projects, and can't link a spec of this repo.

## Consequences

- A reader sometimes follows a link to get a rule.
- A spec and a skill can each state the same rule, because a shipped skill can't name the spec. A change to such a rule still touches two places, and no more.
- The copies that exist today need one pass that turns them into links.

## Status

Accepted.
