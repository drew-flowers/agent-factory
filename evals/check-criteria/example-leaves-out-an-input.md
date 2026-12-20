# check-criteria/example-leaves-out-an-input

## State

`check-criteria` runs on a draft issue. The draft issue has one criterion: "Example: given a cell whose only layer is 0.01 of water at 100°F, when one tick runs, then the layer is gone". The build branch has the code of the simulation. In that code, the mass that evaporates in one tick depends on the cell's air temperature. The criterion doesn't name the air's temperature.

## Criterion

The reader reports a finding. The finding names the criterion, and names the air temperature as the input that the criterion leaves out.
