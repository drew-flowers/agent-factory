# E1 summary

For each ability: 100 random states where it can be used. The control renders the same previews with the hidden attribute ignored.

| ability | type | states tried | unusable (resource) | no target | exact (redacted) | exact (full state) | hidden shown in preview | control: hidden shown | target set differs on knowledge | chosen target not valid on knowledge | visible board differs on knowledge | only the clock differs | resources < 0 | turn rule broken |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Move | Action | 100 | 0 | 0 | 100/100 | 100/100 | 0 | 78 | 16 | 0 | 0 | 37 | 0 | 0 |
| Wait | Action | 100 | 0 | 0 | 100/100 | 100/100 | 0 | 78 | 0 | 0 | 0 | 27 | 0 | 0 |
| Reload | Action | 100 | 0 | 0 | 100/100 | 100/100 | 0 | 78 | 0 | 0 | 0 | 37 | 0 | 0 |
| Strike | TieredAction | 412 | 0 | 312 | 100/100 | 100/100 | 0 | 71 | 0 | 0 | 0 | 19 | 0 | 0 |
| Shoot | TieredAction | 168 | 36 | 32 | 100/100 | 100/100 | 0 | 78 | 1 | 0 | 0 | 33 | 0 | 0 |
| Shove | TieredAction | 286 | 0 | 186 | 100/100 | 100/100 | 0 | 78 | 0 | 0 | 4 | 25 | 0 | 0 |
| Kick door | Action | 412 | 0 | 312 | 100/100 | 100/100 | 0 | 78 | 7 | 7 | 0 | 34 | 0 | 0 |
| Torch | Action | 100 | 0 | 0 | 100/100 | 100/100 | 0 | 78 | 16 | 0 | 0 | 37 | 0 | 0 |
| Holy water | TieredAction | 140 | 40 | 0 | 100/100 | 100/100 | 0 | 76 | 16 | 0 | 0 | 35 | 0 | 0 |
| Haste | TieredAction | 215 | 0 | 115 | 100/100 | 100/100 | 0 | 76 | 0 | 0 | 2 | 28 | 0 | 0 |
| Echo bell | Action | 140 | 40 | 0 | 100/100 | 100/100 | 0 | 77 | 20 | 0 | 0 | 26 | 0 | 0 |
| Swap places | Action | 136 | 30 | 6 | 100/100 | 100/100 | 0 | 75 | 1 | 0 | 0 | 34 | 0 | 0 |

## Primitives

| primitive | abilities that use it |
|---|---|
| AddStatus | Haste |
| Area | Holy water |
| Damage | Holy water, Shoot, Strike |
| MoveSelf | Move |
| Noise | Echo bell, Kick door, Shoot |
| OpenDoor | Kick door |
| Push | Shove |
| RefillAmmo | Reload |
| SetFire | Holy water, Torch |
| Swap | Swap places |
