namespace Lab;

public sealed class Ctx
{
    public required Actor Self;
    public required int X, Y;
    public Actor? TargetActor(State s) => s.At(X, Y);
}

public interface IEffect
{
    void Apply(State s, Ctx c);
    IEnumerable<IEffect> Parts => new[] { this };
}

public static class Rules
{
    public const int FireDamage = 2;

    public static void Enter(State s, Actor a, int x, int y)
    {
        a.X = x; a.Y = y;
        if (s.Cells[x, y].Fire) a.Hp -= FireDamage;
    }
}

public sealed record Damage(int Amount, string? OnlyTag = null) : IEffect
{
    public void Apply(State s, Ctx c)
    {
        var t = c.TargetActor(s);
        if (t != null && (OnlyTag == null || t.Tags.Contains(OnlyTag))) t.Hp -= Amount;
    }
}

public sealed record Push(int Cells) : IEffect
{
    public void Apply(State s, Ctx c)
    {
        var t = c.TargetActor(s);
        if (t == null) return;
        int dx = Math.Sign(t.X - c.Self.X), dy = Math.Sign(t.Y - c.Self.Y);
        for (int i = 0; i < Cells; i++)
        {
            int nx = t.X + dx, ny = t.Y + dy;
            if (!s.Free(nx, ny)) break;
            Rules.Enter(s, t, nx, ny);
        }
    }
}

public sealed record MoveSelf : IEffect
{
    public void Apply(State s, Ctx c) => Rules.Enter(s, c.Self, c.X, c.Y);
}

public sealed record Swap : IEffect
{
    public void Apply(State s, Ctx c)
    {
        var t = c.TargetActor(s);
        if (t == null) return;
        int sx = c.Self.X, sy = c.Self.Y;
        Rules.Enter(s, c.Self, t.X, t.Y);
        Rules.Enter(s, t, sx, sy);
    }
}

public sealed record SetFire(bool On) : IEffect
{
    public void Apply(State s, Ctx c)
    {
        var cell = s.Cells[c.X, c.Y];
        if (!cell.Wall) cell.Fire = On;
    }
}

public sealed record OpenDoor : IEffect
{
    public void Apply(State s, Ctx c)
    {
        var cell = s.Cells[c.X, c.Y];
        if (cell.Door == Door.Closed) cell.Door = Door.Open;
    }
}

public sealed record Noise(int Amount, bool AtSelf = false) : IEffect
{
    public void Apply(State s, Ctx c)
    {
        var (x, y) = AtSelf ? (c.Self.X, c.Self.Y) : (c.X, c.Y);
        s.Cells[x, y].Noise += Amount;
    }
}

public sealed record AddStatus(string Name, long Duration, double SpeedMult) : IEffect
{
    public void Apply(State s, Ctx c)
    {
        var t = c.TargetActor(s);
        if (t == null) return;
        double before = t.Speed(s.Now);
        t.Statuses.Add(new Status(Name, s.Now + Duration, SpeedMult));
        Clock.Rescale(s, t, before, t.Speed(s.Now));
    }
}

public sealed record RefillAmmo : IEffect
{
    public void Apply(State s, Ctx c) => c.Self.Ammo = c.Self.MaxAmmo;
}

public sealed record Area(int Radius, IEffect[] Inner) : IEffect
{
    public void Apply(State s, Ctx c)
    {
        for (int x = c.X - Radius; x <= c.X + Radius; x++)
            for (int y = c.Y - Radius; y <= c.Y + Radius; y++)
                if (s.InBounds(x, y))
                    foreach (var e in Inner) e.Apply(s, new Ctx { Self = c.Self, X = x, Y = y });
    }

    public IEnumerable<IEffect> Parts => Inner.SelectMany(e => e.Parts).Prepend(this);
}
