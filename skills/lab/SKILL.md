---
name: lab
description: Explore a design with the owner before it's ready for /shape. Enumerate the things involved and how they interact, choose how deep each interaction goes, then agree, build and review small throwaway experiments until the design can be written as testable criteria. The lab keeps a system catalog, an interaction matrix and a journal per topic, so the work builds up across sessions. Use when the owner wants to explore, whiteboard, spike, prototype or try out an idea, a mechanic or how systems interact, or when /shape finds a question it can't settle on paper.
disable-model-invocation: true
argument-hint: "[topic or question]"
---

# Lab

The factory can only build what someone can describe. Some designs can't be described yet: nobody knows how fire and water should interact until they've seen it, or which of three approaches holds up under load until it's been measured. The lab is where the owner and you find out, in experiments cheap enough to throw away.

You work together. The owner leads the thinking and decides; you widen it, build the experiments and show the evidence. Two things go wrong without care. Topics snowball, because every interaction pulls in another system. And your defaults look like the owner's decisions. So surface every expansion, mark everything you contributed, and let the owner's intent set the depth.

Topic: $ARGUMENTS

## Where the lab lives

The lab is the directory holding `LAB.md`: this repo's root, or the path in the `## Lab` section of the product's `CLAUDE.md`. If that path is missing on this machine, clone the lab from the remote the section names, or ask the owner where it is.

```
<lab>/
  LAB.md                intent, system catalog, interaction matrix, feedback loops, topics
  topics/<slug>.md      one journal per topic
  topics/<slug>/        the evidence its decisions rest on
  sandbox/              shared model code that grows as systems are adopted
  experiments/<slug>/   one small runner per experiment, using the sandbox
  out/                  generated evidence: regenerable, not committed
```

If there's no lab, ask the owner where it goes: a directory in the product repo, or its own repo or folder beside it. A separate repo suits a lab that will outgrow the product's tooling, or a `main` that refuses direct pushes. Then run `bash ${CLAUDE_SKILL_DIR}/tools/setup.sh <lab-dir> [product-repo]`, and set up the firewall.

### The firewall

Lab code is evidence, not product code. It never reaches the product except as decisions, invariants and reference material carried by `/shape`. Make sure the product can't pick it up by accident:

- The product build must not compile it. For example, .NET projects compile every `.cs` file below them, so exclude the lab (`<Compile Remove="lab/**" />`) or keep it outside the project folder. Godot scans everything under `res://`, so put an empty `.gdignore` in the lab directory.
- If the product has `.factory/config`, add the lab path to `PROTECTED`, so factory PRs that touch it wait for the owner.

The setup script adds a `## Lab` section to the product's `CLAUDE.md` that tells every agent the same.

## Workflow

Keep the topic's journal current after every step, not at the end, so a session can stop anywhere and resume. Commit and push lab changes as you go.

1. **Read** `LAB.md`, the topic's journal if one exists (then resume where it stopped), the journals of topics that share its systems, and `SPEC.md`'s intent if the product has one. Start a new journal from `${CLAUDE_SKILL_DIR}/templates/topic.md`.
2. **Frame it.** Agree the topic and the question in one or two sentences. Anchor it to intent: what kind of product this is and how much depth it wants. If `LAB.md` has no intent yet, get it now in the owner's words, because every later choice is judged against it.
3. **Diverge.** Enumerate the properties of each thing involved, then how each pair interacts. The owner leads. Add breadth: how the real-world thing behaves, how other designs have handled it, edge cases, and how a user could abuse it. Write it in the journal, marking each item you added with `(agent)`, so the owner can see what's theirs.
4. **Watch for expansion.** When an interaction pulls in a new system (water and fire pull in temperature, then steam, then weather), name it and ask the owner to **adopt** it, **defer** it, or **stub** it as a fixed rule for now. Record the answer in `LAB.md`'s catalog. Never let a topic grow silently.
5. **Set the fidelity** of each interaction with the owner. This is intent, not yours to choose:
   - **Scripted:** a fixed outcome. "The bucket puts out the fire." It needs a decision, not an experiment.
   - **Rule-based:** local rules on simple state. "A wet cell can't ignite."
   - **Simulated:** quantities and thresholds. "Enough water volume removes the fire's oxygen."

   Record each in the matrix. Deeper isn't better. Only rule-based and simulated interactions that raise a question need an experiment.
6. **Agree an experiment card** (see [Experiment cards](#experiment-cards)) before building anything. One question per card. Offer variants whenever the owner is choosing rather than checking.
7. **Build and run it.** Build the smallest model that answers the card, putting reusable model code in `sandbox/` and the runner in `experiments/<slug>/`. Keep it seeded and deterministic, run the card's sanity checks and controls before trusting anything, and produce the evidence the card names. See `${CLAUDE_SKILL_DIR}/references/evidence.md` and, for simulations, `${CLAUDE_SKILL_DIR}/references/systems.md`. Stay within the card. If the card turns out to be wrong, stop and agree a new one.
8. **Review together.** Show the evidence (Read images yourself, and point the owner to files they can open), then say what you saw against the hypothesis. Lead with surprises. The owner decides: answered, revise and rerun, a new card, or drop it. Record the result and decision on the card, copy the evidence the decision rests on into `topics/<slug>/`, and update the catalog, matrix and loops.
9. **Graduate** when the topic is ready (below). Write its handoff, set its status to `ready`, and tell the owner to run `/shape <topic>`. Shape sets it to `handed off`.

Not every topic reaches step 9. A topic that answers "no, keep it simple" is a good result: record the decision and close it.

## Ready for shape

A topic is ready when:

- its behaviour can be written as observable criteria, including the invariants an experiment confirmed;
- its key parameters are known within a range;
- every open question is cheap to change, or marked as judged by feel, which shape will label `risk:high`.

Write the handoff in the journal:

- **Intent:** the owner's words, quoted.
- **Decisions:** including fidelity per interaction, and what was deferred or stubbed.
- **Invariants:** testable properties with bounds and how to measure them. "Across 500 seeds, no single fire burns more than 60% of a forest."
- **Parameters:** the ranges that worked, and what broke outside them.
- **Judged by feel:** what tests can't prove.
- **Reference:** for hard-won results only, the algorithm as pseudocode or a short spec, with the lab path and commit. It informs the issues and never replaces their criteria.
- **Open:** anything left, each cheap to change.

## Experiment cards

```markdown
### E3: Does a bucket of water put out a burning cell?
- **Question:** one question, answerable by this experiment alone.
- **Expect:** if the idea holds, we'll see …; if not, we'll see ….
- **Model:** what's in, what's faked, what's left out.
- **Variants:** what's compared side by side, if anything.
- **Evidence:** what gets produced, e.g. 20 seeds × 3 variants as a contact sheet, a chart of burning cells per tick.
- **Checks:** what must always hold (water volume is conserved), and the control (the same run without water).
- **Time-box:** when to stop and report, answered or not.
- **Result:** after the run, what we saw, linking the evidence.
- **Decision:** the owner's call.
```

## LAB.md

`LAB.md` holds what every topic shares. Keep it short, because every session reads it.

- **Intent:** what the product is and how deep it wants to go, in the owner's words.
- **Systems:** each system with its state, status (adopted, deferred, stubbed) and the topic that owns it.
- **Interaction matrix:** row acts on column. Each cell holds a short rule and its fidelity, `—` for no interaction by decision, or `?` for not yet explored. A `?` is a question for a future topic. A row or column of `—` is a system nothing interacts with, which is worth asking about when emergence is the goal.
- **Feedback loops:** each loop as a chain of effects, marked reinforcing or balancing, with the experiment that confirmed it. A reinforcing loop with nothing to balance it is a runaway.
- **Topics:** each topic's status: open, ready or handed off.

Sketch diagrams in ASCII during the conversation, because a terminal shows Mermaid as source. Use Mermaid in the files. If the session can publish a private page the owner can comment on, offer it for a dense matrix or a contact sheet, but don't depend on it.
