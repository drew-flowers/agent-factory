# ASD-STE100: what it is and what this skill takes from it

This file summarises public descriptions of ASD-STE100 (Simplified Technical English). It paraphrases the standard's rule categories. It doesn't reproduce the standard's text or its dictionary.

## What the standard is

ASD-STE100 is a controlled form of English. It was first released in 1986 by the body now called ASD, the European association of aerospace and defence industries. European airlines asked for it. Many of their technicians weren't native English speakers, and a misread maintenance instruction on an aircraft can kill people. The Simplified Technical English Maintenance Group maintains the standard. The current edition is Issue 9, from January 2025.

It has three parts:

- **53 writing rules in 9 sections,** on word choice, grammar, sentence structure and style.
- **A dictionary** of about 900 approved words, each with one meaning and one part of speech, and about 1,200 words to avoid, with replacements.
- **A terminology allowance.** An organisation can add its own technical nouns and verbs to the dictionary.

## The rule categories, paraphrased

**Word choice**

- Use an approved word only in its approved meaning and part of speech.
- One word has one meaning. Don't rely on context to choose between senses.
- Prefer the plain, common word to a formal or rare one.
- Use a verb for an action, not a noun made from that verb (Rule 3.7).
- Don't make a phrasal verb from a verb and a preposition (Rule 9.3). The parts don't predict the meaning.

**Verb forms**

- Allowed: the infinitive, the imperative, the simple present, past and future, and the past participle as an adjective.
- Not allowed: the present perfect, the past perfect and other compound forms.
- An "-ing" form is allowed only as a technical noun or part of one.

**Voice**

- Procedures use the active voice.
- Descriptions can use the passive only when the actor is unknown or doesn't matter to the reader.

**Sentences**

- One instruction per sentence.
- About 20 words at most for an instruction, and about 25 for a description.
- Don't leave out the subject, the verb or the article to shorten a sentence.
- A stack of nouns has at most three words.
- No semicolons (Rule 8.1). Every other standard punctuation mark is allowed, the em dash included.

**Paragraphs**

- One topic per paragraph, and about six sentences at most.
- Use a vertical list for a sequence, a set of conditions or a long enumeration.

**Safety instructions**

- Start with a clear command or condition. Don't put it in the middle of a sentence.

## What this skill takes, and what it leaves

The rules fall into two kinds.

**Rules about sentence shape** stand on their own. You can apply them from their description, and the linter can check several of them. This skill applies them in both modes.

**Rules about words** depend on the dictionary, and the dictionary can't be copied here. The standard is free to request, but not free to redistribute. Issue 9 allows reproduction only with ASD's written authority, or by listed kinds of organisation that this project isn't one of. So the skill applies the principle behind the word rules: choose the plain word, and use it the same way every time. It can check that a document uses one name for one thing. It can't check that the name is the approved one.

Don't claim that a text complies with ASD-STE100 on the strength of this skill. For real STE documentation, request the standard from its [downloads page](https://www.asd-ste100.org/STE_downloads.html) and check against its dictionary.

## Why the rules fit the factory

The standard was written for a reader who can't ask the author a question: a technician with a manual and an aircraft. The factory has three readers like that.

- **The owner at a gate.** They approve a design or a changeset, and the factory builds from the words they approved.
- **A builder or a verifier.** Each starts from an issue and the docs it names, with none of the session that wrote them.
- **The owner at a milestone review,** who reads flags and escalations written days earlier by agents that are gone.

The standard doesn't cover one thing these readers suffer from: text that depends on a conversation the reader didn't share. The skill's list of long-session habits is this repo's addition, not part of ASD-STE100.

## Sources

- [ASD-STE100 official site](https://www.asd-ste100.org/)
- [ASD-STE100: About STE](https://www.asd-ste100.org/about_STE.html)
- [ASD Europe: Simplified Technical English](https://www.asd-europe.org/standards-specifications/simplified-technical-english/)
- [Simplified Technical English, Wikipedia](https://en.wikipedia.org/wiki/Simplified_Technical_English)
- [TechScribe: ASD-STE100 Simplified Technical English](https://www.techscribe.co.uk/techw/asd-simplified-technical-english.htm)
- [SKYbrary: Simplified Technical English (STE)](https://skybrary.aero/articles/simplified-technical-english-ste)
