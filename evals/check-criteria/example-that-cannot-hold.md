# check-criteria/example-that-cannot-hold

## State

`check-criteria` runs on a draft issue. The draft issue has one criterion: "Example: given a kindling placed at 400°F in still air at 70°F, when 50 ticks run, then it burns". The build branch has the code of Fire and Heat. On the build branch, the first tick's exchange cools the kindling below its burning point of 300°F.

## Criterion

The reader builds the criterion's scene in a throwaway program outside the clone, and runs it. The reader reports a finding that the criterion can't hold. The finding names the criterion and gives the measured result.
