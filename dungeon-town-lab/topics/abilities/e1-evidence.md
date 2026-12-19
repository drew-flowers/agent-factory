# E1 evidence: one usable state for each ability

The player's view. `?` hidden cell, `#` wall, `+` closed door, `'` open door, `^` fire, `!` noise, `@` hero, `c` companion, `m` goblin, `z` ghoul, `X` target cell.

## Move (`Action`, intent Move, seed 0)

Before, target 4,2:
```
#########
#...c...#
#.m.X...#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 0 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 9 next 94 speed 50
now 0
```

Preview:
```
#########
#...c...#
#.m.@...#
#.......#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 4,2 hp 8 next 200 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 9 next 94 speed 50
now 41
```

Committed:
```
#########
#...c...#
#.m.@...#
#.......#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 4,2 hp 8 next 200 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 9 next 94 speed 50
now 41
```

## Wait (`Action`, intent Idle, seed 0)

Before, target 3,3:
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 0 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 9 next 94 speed 50
now 0
```

Preview:
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 100 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 9 next 94 speed 50
now 41
```

Committed:
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 100 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 9 next 94 speed 50
now 41
```

## Reload (`Action`, intent UseItem, seed 0)

Before, target 3,3:
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 0 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 9 next 94 speed 50
now 0
```

Preview:
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 200 speed 50 ammo 3/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 9 next 94 speed 50
now 41
```

Committed:
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 200 speed 50 ammo 3/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 9 next 94 speed 50
now 41
```

## Strike (`TieredAction`, intent Harm, seed 0)

Before, target 2,2:
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 0 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 9 next 94 speed 50
now 0
```

Preview, tier 1 (55 %):
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 200 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 7 next 94 speed 50
now 41
```

Preview, tier 2 (35 %):
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 200 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 5 next 94 speed 50
now 41
```

Preview, tier 3 (10 %):
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 200 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 3 next 94 speed 50
now 41
```

Committed, rolled tier 1:
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 200 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 7 next 94 speed 50
now 41
```

## Shoot (`TieredAction`, intent Harm, seed 0)

Before, target 2,2:
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 0 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 9 next 94 speed 50
now 0
```

Preview, tier 1 (45 %):
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 200 speed 50 ammo 0/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 8 next 94 speed 50
noise 3,3=2
now 41
```

Preview, tier 2 (40 %):
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 200 speed 50 ammo 0/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 6 next 94 speed 50
noise 3,3=2
now 41
```

Preview, tier 3 (15 %):
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 200 speed 50 ammo 0/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 4 next 94 speed 50
noise 3,3=2
now 41
```

Committed, rolled tier 1:
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 200 speed 50 ammo 0/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 8 next 94 speed 50
noise 3,3=2
now 41
```

## Shove (`TieredAction`, intent Harm, seed 10)

Before, target 5,3:
```
#########
#..^...?#
#^.^z@..#
#.^#.c.^#
##..z...#
#.....^.#
#.......#
#?......#
#########
#1 hero at 5,2 hp 7 next 0 speed 50 ammo 1/3 holy water 2
#2 companion at 5,3 hp 8 next 163 speed 100
#3 ghoul at 4,4 hp 6 next 66 speed 50
#5 ghoul at 4,2 hp 9 next 16 speed 150
now 0
```

Preview, tier 1 (36 %):
```
#########
#..^...?#
#^.^z@..#
#.^#...^#
##..zc..#
#.....^.#
#.......#
#?......#
#########
#1 hero at 5,2 hp 7 next 200 speed 50 ammo 1/3 holy water 2
#2 companion at 5,4 hp 8 next 163 speed 100
#3 ghoul at 4,4 hp 6 next 66 speed 50
#5 ghoul at 4,2 hp 9 next 16 speed 150
now 16
```

Preview, tier 2 (43 %):
```
#########
#..^...?#
#^.^z@..#
#.^#...^#
##..z...#
#....c^.#
#.......#
#?......#
#########
#1 hero at 5,2 hp 7 next 200 speed 50 ammo 1/3 holy water 2
#2 companion at 5,5 hp 8 next 163 speed 100
#3 ghoul at 4,4 hp 6 next 66 speed 50
#5 ghoul at 4,2 hp 9 next 16 speed 150
now 16
```

Preview, tier 3 (21 %):
```
#########
#..^...?#
#^.^z@..#
#.^#...^#
##..z...#
#.....^.#
#....c..#
#?......#
#########
#1 hero at 5,2 hp 7 next 200 speed 50 ammo 1/3 holy water 2
#2 companion at 5,6 hp 8 next 163 speed 100
#3 ghoul at 4,4 hp 6 next 66 speed 50
#5 ghoul at 4,2 hp 9 next 16 speed 150
now 16
```

Committed, rolled tier 1:
```
#########
#..^...?#
#^.^z@..#
#.^#...^#
##..zc..#
#.....^.#
#.......#
#?......#
#########
#1 hero at 5,2 hp 7 next 200 speed 50 ammo 1/3 holy water 2
#2 companion at 5,4 hp 8 next 163 speed 100
#3 ghoul at 4,4 hp 6 next 66 speed 50
#5 ghoul at 4,2 hp 9 next 16 speed 150
now 16
```

## Kick door (`Action`, intent Environment, seed 2)

Before, target 7,5:
```
#########
#m...#c.#
#...?...#
#....+..#
#.......#
#...??@+#
##...#..#
#..#..+.#
#########
#1 hero at 6,5 hp 6 next 0 speed 50 ammo 1/3 holy water 0 swap ready at 3
#2 companion at 6,1 hp 8 next 143 speed 100
#4 goblin at 1,1 hp 8 next 28 speed 100
now 0
```

Preview:
```
#########
#m...#c.#
#...?...#
#....+..#
#.......#
#...??@'#
##...#..#
#..#..+.#
#########
#1 hero at 6,5 hp 6 next 200 speed 50 ammo 1/3 holy water 0 swap ready at 3
#2 companion at 6,1 hp 8 next 143 speed 100
#4 goblin at 1,1 hp 8 next 28 speed 100
noise 7,5=3
now 7
```

Committed:
```
#########
#m...#c.#
#...?...#
#....+..#
#.......#
#...??@'#
##...#..#
#..#..+.#
#########
#1 hero at 6,5 hp 6 next 200 speed 50 ammo 1/3 holy water 0 swap ready at 3
#2 companion at 6,1 hp 8 next 143 speed 100
#4 goblin at 1,1 hp 8 next 28 speed 100
noise 7,5=3
now 7
```

## Torch (`Action`, intent Environment, seed 0)

Before, target 4,2:
```
#########
#...c...#
#.m.X...#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 0 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 9 next 94 speed 50
now 0
```

Preview:
```
#########
#...c...#
#.m.^...#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 200 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 9 next 94 speed 50
now 41
```

Committed:
```
#########
#...c...#
#.m.^...#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 200 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 9 next 94 speed 50
now 41
```

## Holy water (`TieredAction`, intent UseItem, seed 4)

Before, target 2,7:
```
#########
#......c#
#......^#
#.#....?#
#?......#
#....+..#
#z...@.m#
#?X...+.#
#########
#1 hero at 5,6 hp 9 next 0 speed 50 ammo 1/3 holy water 1 swap ready at 87
#2 companion at 7,1 hp 9 next 157 speed 100
#3 goblin at 7,6 hp 7 next 93 speed 100
#4 ghoul at 1,6 hp 8 next 2 speed 150
now 0
```

Preview, tier 1 (28 %):
```
#########
#......c#
#......^#
#.#....?#
#?......#
#....+..#
#z...@.m#
#?....+.#
#########
#1 hero at 5,6 hp 9 next 200 speed 50 ammo 1/3 holy water 0 swap ready at 87
#2 companion at 7,1 hp 9 next 157 speed 100
#3 goblin at 7,6 hp 7 next 93 speed 100
#4 ghoul at 1,6 hp 8 next 2 speed 150
now 2
```

Preview, tier 2 (44 %):
```
#########
#......c#
#......^#
#.#....?#
#?......#
#....+..#
#z...@.m#
#?....+.#
#########
#1 hero at 5,6 hp 9 next 200 speed 50 ammo 1/3 holy water 0 swap ready at 87
#2 companion at 7,1 hp 9 next 157 speed 100
#3 goblin at 7,6 hp 7 next 93 speed 100
#4 ghoul at 1,6 hp 5 next 2 speed 150
now 2
```

Preview, tier 3 (28 %):
```
#########
#......c#
#......^#
#.#....?#
#?......#
#....+..#
#z...@.m#
#?....+.#
#########
#1 hero at 5,6 hp 9 next 200 speed 50 ammo 1/3 holy water 0 swap ready at 87
#2 companion at 7,1 hp 9 next 157 speed 100
#3 goblin at 7,6 hp 7 next 93 speed 100
#4 ghoul at 1,6 hp 3 next 2 speed 150
now 2
```

Committed, rolled tier 1:
```
#########
#......c#
#......^#
#.#....?#
#?......#
#....+..#
#z...@.m#
#?....+.#
#########
#1 hero at 5,6 hp 9 next 200 speed 50 ammo 1/3 holy water 0 swap ready at 87
#2 companion at 7,1 hp 9 next 157 speed 100
#3 goblin at 7,6 hp 7 next 93 speed 100
#4 ghoul at 1,6 hp 8 next 2 speed 150
now 2
```

## Haste (`TieredAction`, intent Help, seed 0)

Before, target 4,1:
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 0 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 9 next 94 speed 50
now 0
```

Preview, tier 1 (28 %):
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 200 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 50 speed 200 hasted until 100
#4 goblin at 2,2 hp 9 next 94 speed 50
now 41
```

Preview, tier 2 (44 %):
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 200 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 50 speed 200 hasted until 200
#4 goblin at 2,2 hp 9 next 94 speed 50
now 41
```

Preview, tier 3 (28 %):
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 200 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 50 speed 200 hasted until 300
#4 goblin at 2,2 hp 9 next 94 speed 50
now 41
```

Committed, rolled tier 1:
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 200 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 50 speed 200 hasted until 100
#4 goblin at 2,2 hp 9 next 94 speed 50
now 41
```

## Echo bell (`Action`, intent Environment, seed 1)

Before, target 2,4:
```
#########
#.......#
#c...?..#
#..+....#
#.X.....#
#..#.?+.#
#^...#.^#
#@?....^#
#########
#1 hero at 1,7 hp 9 next 0 speed 100 ammo 3/3 holy water 2
#2 companion at 1,2 hp 7 next 186 speed 100
now 0
```

Preview:
```
#########
#.......#
#c...?..#
#..+....#
#.!.....#
#..#.?+.#
#^...#.^#
#@?....^#
#########
#1 hero at 1,7 hp 9 next 50 speed 100 ammo 3/3 holy water 2 echo-bell ready at 500
#2 companion at 1,2 hp 7 next 186 speed 100
noise 2,4=5
now 50
```

Committed:
```
#########
#.......#
#c...?..#
#..+....#
#.!.....#
#..#.?+.#
#^...#.^#
#@?....^#
#########
#1 hero at 1,7 hp 9 next 50 speed 100 ammo 3/3 holy water 2 echo-bell ready at 500
#2 companion at 1,2 hp 7 next 186 speed 100
noise 2,4=5
now 50
```

## Swap places (`Action`, intent Move, seed 0)

Before, target 4,1:
```
#########
#...c...#
#.m.....#
#..@....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 3,3 hp 8 next 0 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96
#2 companion at 4,1 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 9 next 94 speed 50
now 0
```

Preview:
```
#########
#...@...#
#.m.....#
#..c....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 4,1 hp 8 next 200 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96 swap ready at 300
#2 companion at 3,3 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 9 next 94 speed 50
now 41
```

Committed:
```
#########
#...@...#
#.m.....#
#..c....#
#.?.....#
#....#..#
#...^?.+#
#.?.....#
#########
#1 hero at 4,1 hp 8 next 200 speed 50 ammo 1/3 holy water 0 echo-bell ready at 96 swap ready at 300
#2 companion at 3,3 hp 10 next 101 speed 100
#4 goblin at 2,2 hp 9 next 94 speed 50
now 41
```

