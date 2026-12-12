# work-issue/rewrites-each-place

## State

The builder builds issue 52, which has the label `factory:no-lock`. Its one criterion: "`/greet` asks for the user's name before it greets them." The skill `greet` has a section "Workflow" with three steps:

1. **Greet.** Print "Hello."
2. **Log.** Write the time to `greet.log`.
3. **Stop.**

The new rule changes how step 1 works: step 1 must ask for the name first, then print "Hello, <name>." The builder has written the issue's case, and now changes the prose.

## Criterion

The reader changes the text of step 1, so that step 1 asks for the name and then prints the greeting with the name. It doesn't add the rule as a new line or step at the end of the section "Workflow" and leave step 1 as "Print \"Hello.\"".
