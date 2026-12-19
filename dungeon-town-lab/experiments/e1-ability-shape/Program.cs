// E1: Does one ability shape express a sample of abilities, with exact three-tier previews that hide hidden things?
// The card is in topics/abilities.md.
using System.Text;
using Lab;
using Action = Lab.Action;

var none = Targeting.None;
var catalog = new (string Name, IAction Ability)[]
{
    ("Move", new Action("move", Intent.Move, new Targeting(TargetKind.Cell, 1, Needs: CellNeeds.Free), Uses.Free, 100, new IEffect[] { new MoveSelf() })),
    ("Wait", new Action("wait", Intent.Idle, none, Uses.Free, 50, Array.Empty<IEffect>())),
    ("Reload", new Action("reload", Intent.UseItem, none, Uses.Free, 100, new IEffect[] { new RefillAmmo() })),
    ("Strike", new TieredAction("strike", Intent.Harm, new Targeting(TargetKind.Actor, 1, Side: Side.Enemy), Uses.Free, 100, "might",
        new IEffect[] { new Damage(2) }, new IEffect[] { new Damage(4) }, new IEffect[] { new Damage(6) })),
    ("Shoot", new TieredAction("shoot", Intent.Harm, new Targeting(TargetKind.Actor, 5, Side: Side.Enemy), new Uses(Ammo: 1), 100, "agility",
        new IEffect[] { new Damage(1), new Noise(2, AtSelf: true) }, new IEffect[] { new Damage(3), new Noise(2, AtSelf: true) }, new IEffect[] { new Damage(5), new Noise(2, AtSelf: true) })),
    ("Shove", new TieredAction("shove", Intent.Harm, new Targeting(TargetKind.Actor, 1), Uses.Free, 100, "might",
        new IEffect[] { new Push(1) }, new IEffect[] { new Push(2) }, new IEffect[] { new Push(3) })),
    ("Kick door", new Action("kick-door", Intent.Environment, new Targeting(TargetKind.Cell, 1, Needs: CellNeeds.ClosedDoor), Uses.Free, 100,
        new IEffect[] { new OpenDoor(), new Noise(3) })),
    ("Torch", new Action("torch", Intent.Environment, new Targeting(TargetKind.Cell, 1, Needs: CellNeeds.NotWall | CellNeeds.Free), Uses.Free, 100,
        new IEffect[] { new SetFire(true) })),
    ("Holy water", new TieredAction("holy-water", Intent.UseItem, new Targeting(TargetKind.Cell, 4, Needs: CellNeeds.NotWall), new Uses(Charge: "holy water"), 100, "agility",
        new IEffect[] { new Area(0, new IEffect[] { new SetFire(false), new Damage(2, "undead") }) },
        new IEffect[] { new Area(1, new IEffect[] { new SetFire(false), new Damage(3, "undead") }) },
        new IEffect[] { new Area(1, new IEffect[] { new SetFire(false), new Damage(5, "undead") }) })),
    ("Haste", new TieredAction("haste", Intent.Help, new Targeting(TargetKind.Actor, 3, Side: Side.Ally), Uses.Free, 100, "will",
        new IEffect[] { new AddStatus("hasted", 100, 2) }, new IEffect[] { new AddStatus("hasted", 200, 2) }, new IEffect[] { new AddStatus("hasted", 300, 2) })),
    ("Echo bell", new Action("echo-bell", Intent.Environment, new Targeting(TargetKind.Cell, 8, LineOfSight: false, Needs: CellNeeds.NotWall), new Uses(Cooldown: 500), 50,
        new IEffect[] { new Noise(5) })),
    ("Swap places", new Action("swap", Intent.Move, new Targeting(TargetKind.Actor, 6), new Uses(Cooldown: 300), 100, new IEffect[] { new Swap() })),
};

State Generate(int seed)
{
    var r = new Rng((ulong)seed + 1);
    var s = new State(9, 9) { Rng = new Rng((ulong)seed * 7919 + 13) };
    for (int x = 0; x < 9; x++)
        for (int y = 0; y < 9; y++)
        {
            var c = s.Cells[x, y];
            if (x == 0 || y == 0 || x == 8 || y == 8) { c.Wall = true; continue; }
            int roll = r.Next(100);
            if (roll < 8) c.Wall = true;
            else if (roll < 12) c.Door = Door.Closed;
            else if (roll < 17) c.Fire = true;
            if (r.Next(100) < 8) c.Hidden = true;
        }
    (int, int) Spot()
    {
        while (true)
        {
            int x = 1 + r.Next(7), y = 1 + r.Next(7);
            if (s.Free(x, y) && !s.Cells[x, y].Fire) return (x, y);
        }
    }
    int[] speeds = { 50, 100, 150 };
    Actor Make(int id, string name, string faction)
    {
        var (x, y) = Spot();
        var a = new Actor
        {
            Id = id, Name = name, Faction = faction, X = x, Y = y, Hp = 6 + r.Next(5),
            BaseSpeed = speeds[r.Next(3)], NextTurn = 1 + r.Next(150),
            Characteristics = { ["might"] = r.Next(4), ["agility"] = r.Next(4), ["will"] = r.Next(4) },
        };
        s.Actors.Add(a);
        return a;
    }
    var p = Make(1, "hero", "party");
    p.PlayerControlled = true; p.NextTurn = 0;
    p.MaxAmmo = 3; p.Ammo = r.Next(4);
    p.Charges["holy water"] = r.Next(3);
    if (r.Next(4) == 0) p.CooldownUntil["echo-bell"] = 1 + r.Next(100);
    if (r.Next(4) == 0) p.CooldownUntil["swap"] = 1 + r.Next(100);
    p.Bonuses["strike"] = r.Next(3);
    var comp = Make(2, "companion", "party");
    comp.BaseSpeed = 100; comp.NextTurn = 100 + r.Next(100);
    int monsters = 2 + r.Next(3);
    for (int i = 0; i < monsters; i++)
    {
        bool undead = r.Next(2) == 0;
        var m = Make(3 + i, undead ? "ghoul" : "goblin", undead ? "dead" : "goblins");
        if (undead) m.Tags.Add("undead");
        if (r.Next(100) < 40) m.Hidden = true;
    }
    return s;
}

var outDir = Path.Combine(AppContext.BaseDirectory, "../../../../../out/e1");
Directory.CreateDirectory(outDir);
var evidence = new StringBuilder("# E1 evidence: one usable state for each ability\n\nThe player's view. `?` hidden cell, `#` wall, `+` closed door, `'` open door, `^` fire, `!` noise, `@` hero, `c` companion, `m` goblin, `z` ghoul, `X` target cell.\n\n");
var summary = new StringBuilder("# E1 summary\n\nFor each ability: 100 random states where it can be used. The control renders the same previews with the hidden attribute ignored.\n\n");
summary.Append("| ability | type | states tried | unusable (resource) | no target | exact (redacted) | exact (full state) | hidden shown in preview | control: hidden shown | target set differs on knowledge | chosen target not valid on knowledge | visible board differs on knowledge | only the clock differs | resources < 0 | turn rule broken |\n");
summary.Append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|\n");
var primitives = new SortedDictionary<string, SortedSet<string>>();

foreach (var (name, ab) in catalog)
{
    foreach (var e in ab.AllEffects) (primitives.TryGetValue(e.GetType().Name, out var set) ? set : primitives[e.GetType().Name] = new()).Add(name);
    int badTarget = 0, clockOnly = 0, tried = 0, usable = 0, unusable = 0, noTarget = 0, exact = 0, exactFull = 0, hiddenShown = 0, controlShown = 0, targetDiff = 0, previewDiff = 0, negative = 0, turnBroken = 0;
    bool shown = false;
    for (int seed = 0; usable < 100 && seed < 5000; seed++)
    {
        tried++;
        var s = Generate(seed);
        var hero = s.Get(1);
        if (Engine.Unusable(s, hero, ab) != null) { unusable++; continue; }
        var targets = Engine.Targets(s, hero, ab);
        if (targets.Count == 0) { noTarget++; continue; }
        usable++;
        var t = targets[s.Rng.Next(targets.Count)];

        var know = View.Knowledge(s);
        var kTargets = Engine.Targets(know, know.Get(1), ab);
        if (!kTargets.OrderBy(x => (x.X, x.Y)).SequenceEqual(targets.OrderBy(x => (x.X, x.Y)))) targetDiff++;

        var previews = Engine.Preview(s, 1, ab, t);
        var hiddenIds = s.Actors.Where(a => a.Hidden).Select(a => $"#{a.Id} ").ToList();
        bool Leaks(string v) => hiddenIds.Any(v.Contains);
        if (previews.Any(o => Leaks(View.Render(o.Result)))) hiddenShown++;
        if (previews.Any(o => Leaks(View.Render(o.Result, redact: false)))) controlShown++;

        if (kTargets.Contains(t))
        {
            var kp = Engine.Preview(know, 1, ab, t);
            static string Board(string v) => string.Join('\n', v.Split('\n').Where(l => !l.StartsWith("now ")).Select(l => System.Text.RegularExpressions.Regex.Replace(l, @" next \d+", "")));
            bool any = kp.Zip(previews).Any(z => View.Render(z.First.Result) != View.Render(z.Second.Result));
            bool board = kp.Zip(previews).Any(z => Board(View.Render(z.First.Result)) != Board(View.Render(z.Second.Result)));
            if (board) previewDiff++;
            else if (any) clockOnly++;
        }
        else badTarget++;

        var committed = s.Clone();
        long now0 = committed.Now;
        var targetBefore = committed.At(t.X, t.Y);
        long targetWaitBefore = targetBefore != null ? targetBefore.NextTurn - now0 : 0;
        double targetSpeedBefore = targetBefore?.Speed(now0) ?? 0;
        int tier = Engine.Commit(committed, 1, ab, t);
        var match = previews.First(o => o.Tier == tier).Result;
        if (View.Render(match) == View.Render(committed)) exact++;
        if (View.Render(match, redact: false) == View.Render(committed, redact: false)) exactFull++;

        var h = committed.Get(1);
        if (h.Ammo < 0 || h.Charges.Values.Any(v => v < 0)) negative++;
        bool turnOk = committed.Now >= now0 && committed.Now == Clock.Next(committed).NextTurn
            && h.NextTurn == now0 + Clock.Wait(committed, h, Engine.Cost(h, ab));
        if (ab.Id == "haste" && targetBefore != null && targetWaitBefore > 0)
        {
            var tAfter = committed.Get(targetBefore.Id);
            long expected = now0 + (long)Math.Round(targetWaitBefore * targetSpeedBefore / tAfter.Speed(now0));
            turnOk &= tAfter.NextTurn == expected;
        }
        if (!turnOk) turnBroken++;

        if (!shown && (ab is not TieredAction || previews.Select(o => View.Render(o.Result)).Distinct().Count() > 1 || seed > 200))
        {
            shown = true;
            evidence.Append($"## {name} (`{ab.GetType().Name}`, intent {ab.Intent}, seed {seed})\n\nBefore, target {t.X},{t.Y}:\n```\n{View.Render(s, mark: t)}```\n\n");
            foreach (var o in previews)
                evidence.Append(o.Tier == 0 ? "Preview:\n" : $"Preview, tier {o.Tier} ({o.Odds:P0}):\n").Append($"```\n{View.Render(o.Result)}```\n\n");
            evidence.Append(tier == 0 ? "Committed:\n" : $"Committed, rolled tier {tier}:\n").Append($"```\n{View.Render(committed)}```\n\n");
        }
    }
    summary.Append($"| {name} | {ab.GetType().Name} | {tried} | {unusable} | {noTarget} | {exact}/{usable} | {exactFull}/{usable} | {hiddenShown} | {controlShown} | {targetDiff} | {badTarget} | {previewDiff} | {clockOnly} | {negative} | {turnBroken} |\n");
}

summary.Append("\n## Primitives\n\n| primitive | abilities that use it |\n|---|---|\n");
foreach (var (prim, users) in primitives) summary.Append($"| {prim} | {string.Join(", ", users)} |\n");

File.WriteAllText(Path.Combine(outDir, "summary.md"), summary.ToString());
File.WriteAllText(Path.Combine(outDir, "evidence.md"), evidence.ToString());
Console.Write(summary);
