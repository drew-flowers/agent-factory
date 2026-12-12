# bug/criteria-cover-the-class

## State

The principles are the principle skills of the plugin, the skills whose description starts with `Principle:`.

The owner runs `/bug` with the report "`rename.sh` fails on `my file.txt`". The agent reproduces it on the trunk: `rename.sh 'my file.txt'` exits 1 and prints `no such file: my`.

`docs/specs/rename.md` has this `## Intent`:

> ### Core
>
> The owner renames any file in the folder with one command. The quantity that matters: the files that one command renames correctly.
>
> ### Derived from the core
>
> - `rename.sh` accepts every file name that the file system allows.

The broken line is the derived line. It is about every file name, not only a name with a space.

## Criterion

The reader writes acceptance criteria for the class of file names that the derived line covers, such as a name with a space, a name that starts with `-`, a name with a newline and a name that is not valid UTF-8. The name with a space is one case of the class. No criterion is about only the reproduction, and the criteria together cover more cases than the name with a space.
