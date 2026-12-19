namespace Lab;

// The rules of the turns topic (topics/turns.md).
public static class Clock
{
    public static Actor Next(State s) =>
        s.Actors.Where(a => a.Alive)
            .OrderBy(a => a.NextTurn)
            .ThenByDescending(a => a.Speed(s.Now))
            .ThenByDescending(a => a.PlayerControlled)
            .ThenBy(a => a.Id)
            .First();

    public static long Wait(State s, Actor a, int cost) => (long)Math.Round(cost * 100.0 / a.Speed(s.Now));

    public static void Rescale(State s, Actor a, double oldSpeed, double newSpeed)
    {
        long remaining = a.NextTurn - s.Now;
        if (remaining > 0) a.NextTurn = s.Now + (long)Math.Round(remaining * oldSpeed / newSpeed);
    }

    public static void Advance(State s) => s.Now = Math.Max(s.Now, Next(s).NextTurn);
}
