# Systems and simulation

Notes for experiments where several systems share state and act on each other, such as a job queue with retries, rate limiting and autoscaling. The aim is evidence you can trust: a bug in a simulation looks exactly like emergence.

## Build the model to be trusted

- **Separate the model from its presentation.** The model is plain data and rules with no framework, UI or clock in it. Runners, image writers and viewers sit on top. This keeps experiments fast and headless, and it's the shape most simulation-heavy products want anyway.
- **Advance in fixed ticks, not wall-clock time.** Pass the random source in, rather than using a global one, so a seed and a tick count reproduce any result.
- **Update from a snapshot.** Read the old state and write a new one (double buffering). Updating in place makes results depend on update order, which shows up as a bias towards whatever updates first.
- **Use units and keep track of quantities.** Conserve jobs, requests and capacity, or change them only through named sources and sinks. A total that drifts is a bug. Check it every tick as a sanity check.
- **Limit rates per tick.** Nothing transfers more than its source holds in one tick: a queue can't release more jobs than it contains, and a worker can't finish more than its capacity. Breaking this causes oscillation and values going negative. Take smaller steps, or move a fraction of the difference per tick.
- **Start with the fewest systems that answer the question.** Ask the owner to stub each other system, as step 4 of `SKILL.md` says, and name each stubbed system on the card.

## Check that systems really interact

- **Run a control.** Run with system B switched off. If A behaves the same, the interaction isn't really there, whatever the code says.
- **Sweep the key parameters.** Interesting behaviour usually sits in a band between "nothing happens" and "everything happens". Find the band's edges and record them as the parameter range in the handoff.
- **Look for runaways.** Chart every reinforcing loop's quantity per tick. Growth without a ceiling means a balancing loop is missing or too weak.
- **Look for dead equilibria.** If every run settles into the same state quickly, the systems are balancing each other out. That may be fine for the product's intent, or may be a disappointment, so ask.
- **Test across many seeds,** and look at the outliers as well as the average. The worst seed is often the one production will find.
- **Check that every run settled.** A run stopped by the tick cap gives a lower bound, not a result: a backlog still growing at the cap is *at least* this deep. Set the cap well above the slowest run, record whether each run ended on its own, and report any that didn't as lower bounds. Keep "how much" and "how fast" as separate measures.

## Turn findings into invariants

The handoff's invariants are what the factory will test. In a simulation, they are often of these kinds:

- **Conservation:** "Jobs submitted always equal jobs completed, dead-lettered and still queued."
- **Bounds:** "Across 500 seeds, queue depth never exceeds 10,000 jobs."
- **Recovery:** "After a 60-second outage, p95 latency returns under 200 ms within 2,000 ticks."
- **Guarantees:** "Every job reaches a final state: completed or dead-lettered."
- **Interaction:** "A job in the dead-letter queue is never retried."

Name the seeds, tick counts and parameter values that measure each one, so a test can reproduce it.

## Causal loop diagrams

Draw each loop as a chain of effects, with `+` where more of one thing means more of the next and `-` where it means less. A loop with an even number of `-` links reinforces; with an odd number it balances.

```
failures --(+)--> retries --(+)--> load --(+)--> failures         reinforcing
queue depth --(+)--> workers --(-)--> queue depth                 balancing
```
