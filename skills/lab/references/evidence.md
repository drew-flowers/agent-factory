# Evidence

An experiment is only as good as what the owner can see from it. Evidence makes the answer obvious at a glance, and makes a wrong answer just as obvious.

## Rules

- **Show distributions, not anecdotes.** One run is a story; many seeds are evidence. Show a spread of runs, or a statistic over many, and pick examples only to illustrate it. This rule doesn't apply to a model check. A model check searches every order of the paths, so one complete run and its control are the evidence.
- **Compare like with like.** Variants share seeds, scales, colours and layout, so the only difference on screen is the variable.
- **Put the control beside the result.** An effect means little without the same run with the feature turned off.
- **Fix the scales.** Colour ramps and chart axes stay the same across variants and reruns, or the eye compares the wrong thing.
- **Make it reproducible.** Every image or table records the command, seed and commit that made it. Evidence in `out/` can then be regenerated.
- **Keep it small enough to Read.** You judge evidence by looking at it too. Put the images on one contact sheet, and read single images when the sheet is too small to judge.

## By domain

| domain | typical questions | evidence |
|---|---|---|
| Generated output | Is the output varied, valid, useful? | Contact sheet of 20–50 seeds; histograms of measured properties (size, connectivity, coverage); outliers shown separately |
| Simulation | Is it stable? Do the systems interact? Is there a runaway? | Time-lapse strip of key ticks; chart of totals per tick; heatmaps; variant × seed grid; with-and-without control |
| Interaction feel | Does it feel right? | A thin interactive prototype the owner tries, with the knobs exposed; capture screenshots or a recording for the record |
| Back-end and data | Does it hold up? Which approach wins? | Latency percentiles and throughput across load; resource use; failure behaviour under faults |
| Designs with several paths | Can an order of the paths break a promise? | The output of the runner for the model, and for its control, as [model-checks.md](model-checks.md) says |
| Algorithms | Is it correct and fast enough? | Property checks over generated inputs; timings across input sizes |
| UI and UX | Is it clear? | Screenshots of each state side by side, including empty, error and overflow states |

## Making images

Write images straight from the experiment runner, with whatever small image library the stack already has, or as raw pixels in a simple format converted afterwards. In a chart, give each variant one colour. Label each tile of a contact sheet with its seed and variant.

When a question is about feel and needs interaction, build a thin viewer over the same model in the product's UI stack: a small separate project that references the sandbox as a library, kept out of the product build as the firewall in `SKILL.md` says.
