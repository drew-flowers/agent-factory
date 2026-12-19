namespace Lab;

// The owner's categories of telegraphed intent, plus Idle (agent) for waiting.
public enum Intent { Move, Harm, Help, UseItem, Environment, Idle }

public enum TargetKind { None, Cell, Actor }

[Flags]
public enum CellNeeds { Any = 0, NotWall = 1, Free = 2, ClosedDoor = 4 }

public enum Side { Any, Ally, Enemy }

public sealed record Targeting(TargetKind Kind, int Range = 1, bool LineOfSight = true,
    CellNeeds Needs = CellNeeds.Any, Side Side = Side.Any, bool SelfAllowed = false)
{
    public static readonly Targeting None = new(TargetKind.None, 0);
}

public sealed record Uses(int Ammo = 0, string? Charge = null, long Cooldown = 0)
{
    public static readonly Uses Free = new();
}

public interface IAction
{
    string Id { get; }
    Intent Intent { get; }
    Targeting Targeting { get; }
    Uses Uses { get; }
    int Cost { get; }
    IEnumerable<IEffect> AllEffects { get; }
}

public sealed record Action(string Id, Intent Intent, Targeting Targeting, Uses Uses, int Cost, IEffect[] Effects) : IAction
{
    public IEnumerable<IEffect> AllEffects => Effects.SelectMany(e => e.Parts);
}

public sealed record TieredAction(string Id, Intent Intent, Targeting Targeting, Uses Uses, int Cost,
    string Characteristic, IEffect[] Tier1, IEffect[] Tier2, IEffect[] Tier3) : IAction
{
    public IEffect[] Tier(int t) => t switch { 1 => Tier1, 2 => Tier2, _ => Tier3 };
    public IEnumerable<IEffect> AllEffects => Tier1.Concat(Tier2).Concat(Tier3).SelectMany(e => e.Parts);
}

public readonly record struct Target(int X, int Y);

public sealed record Outcome(int Tier, double Odds, State Result);

public static class Engine
{
    // Draw Steel's dice (agent): 2d10 plus the bonus.
    public static int TierOf(int total) => total <= 11 ? 1 : total <= 16 ? 2 : 3;

    public static double[] Odds(int bonus)
    {
        var t = new double[3];
        for (int a = 1; a <= 10; a++)
            for (int b = 1; b <= 10; b++)
                t[TierOf(a + b + bonus) - 1] += 0.01;
        return t;
    }

    public static int Bonus(Actor a, TieredAction t) =>
        a.Characteristics.GetValueOrDefault(t.Characteristic) + a.Bonuses.GetValueOrDefault(t.Id);

    public static int Cost(Actor a, IAction x) => a.Costs.GetValueOrDefault(x.Id, x.Cost);

    public static string? Unusable(State s, Actor a, IAction x)
    {
        if (a.CooldownUntil.GetValueOrDefault(x.Id) > s.Now) return "cooldown";
        if (a.Ammo < x.Uses.Ammo) return "ammunition";
        if (x.Uses.Charge != null && a.Charges.GetValueOrDefault(x.Uses.Charge) < 1) return "charges";
        return null;
    }

    public static bool LineOfSight(State s, int x0, int y0, int x1, int y1)
    {
        int dx = Math.Abs(x1 - x0), dy = -Math.Abs(y1 - y0), sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1, err = dx + dy;
        int x = x0, y = y0;
        while (x != x1 || y != y1)
        {
            int e2 = 2 * err;
            if (e2 >= dy) { err += dy; x += sx; }
            if (e2 <= dx) { err += dx; y += sy; }
            if ((x != x1 || y != y1) && s.Blocks(x, y)) return false;
        }
        return true;
    }

    public static List<Target> Targets(State s, Actor a, IAction x)
    {
        var tg = x.Targeting;
        if (tg.Kind == TargetKind.None) return new() { new Target(a.X, a.Y) };
        var list = new List<Target>();
        for (int px = 0; px < s.W; px++)
            for (int py = 0; py < s.H; py++)
            {
                int d = Math.Max(Math.Abs(px - a.X), Math.Abs(py - a.Y));
                if (d > tg.Range || (d == 0 && !tg.SelfAllowed)) continue;
                if (tg.LineOfSight && !LineOfSight(s, a.X, a.Y, px, py)) continue;
                var cell = s.Cells[px, py];
                if (tg.Needs.HasFlag(CellNeeds.NotWall) && cell.Wall) continue;
                if (tg.Needs.HasFlag(CellNeeds.Free) && !s.Free(px, py)) continue;
                if (tg.Needs.HasFlag(CellNeeds.ClosedDoor) && cell.Door != Door.Closed) continue;
                if (tg.Kind == TargetKind.Actor)
                {
                    var t = s.At(px, py);
                    // The player can't target what they can't see.
                    if (t == null || t.Hidden) continue;
                    if (tg.Side == Side.Ally && t.Faction != a.Faction) continue;
                    if (tg.Side == Side.Enemy && t.Faction == a.Faction) continue;
                }
                list.Add(new Target(px, py));
            }
        return list;
    }

    public static void Apply(State s, int actorId, IAction x, Target t, int tier)
    {
        var a = s.Get(actorId);
        var effects = x is TieredAction ta ? ta.Tier(tier) : ((Action)x).Effects;
        var ctx = new Ctx { Self = a, X = t.X, Y = t.Y };
        foreach (var e in effects) e.Apply(s, ctx);
        a.Ammo -= x.Uses.Ammo;
        if (x.Uses.Charge != null) a.Charges[x.Uses.Charge] -= 1;
        if (x.Uses.Cooldown > 0) a.CooldownUntil[x.Id] = s.Now + x.Uses.Cooldown;
        a.NextTurn = s.Now + Clock.Wait(s, a, Cost(a, x));
        Clock.Advance(s);
    }

    public static List<Outcome> Preview(State s, int actorId, IAction x, Target t)
    {
        if (x is not TieredAction ta)
        {
            var r = s.Clone();
            Apply(r, actorId, x, t, 0);
            return new() { new Outcome(0, 1, r) };
        }
        var odds = Odds(Bonus(s.Get(actorId), ta));
        return Enumerable.Range(1, 3).Select(tier =>
        {
            var r = s.Clone();
            Apply(r, actorId, x, t, tier);
            return new Outcome(tier, odds[tier - 1], r);
        }).ToList();
    }

    public static int Commit(State s, int actorId, IAction x, Target t)
    {
        int tier = 0;
        if (x is TieredAction ta)
        {
            int roll = s.Rng.Next(10) + 1 + s.Rng.Next(10) + 1;
            tier = TierOf(roll + Bonus(s.Get(actorId), ta));
        }
        Apply(s, actorId, x, t, tier);
        return tier;
    }
}
