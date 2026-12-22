---- MODULE Cache ----
EXTENDS Naturals
VARIABLES val, cache, started, ticks, path

Init == val = 0 /\ cache = 0 /\ started = FALSE /\ ticks = 0 /\ path = "Init"

Start == /\ ~started
         /\ started' = TRUE
         /\ path' = "Start"
         /\ UNCHANGED <<val, cache, ticks>>

Move == /\ started
        /\ val < 2
        /\ val' = val + 1
        /\ cache' = cache + 1
        /\ path' = "Move"
        /\ UNCHANGED <<started, ticks>>

Set == /\ started
       /\ val < 2
       /\ val' = val + 1
       /\ path' = "Set"
       /\ UNCHANGED <<cache, started, ticks>>

Tick == /\ started
        /\ ticks < 1
        /\ ticks' = ticks + 1
        /\ path' = "Tick"
        /\ UNCHANGED <<val, cache, started>>

Raise == /\ started
         /\ val < 2
         /\ val' = 2
         /\ path' = "Raise"
         /\ UNCHANGED <<cache, started, ticks>>

Next == Start \/ Move \/ Set \/ Tick \/ Raise

Fresh == val = cache
Bounded == val <= 2
====
