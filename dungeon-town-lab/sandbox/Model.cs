namespace Lab;

public enum Door { None, Closed, Open }

public sealed class Cell
{
    public bool Wall;
    public Door Door;
    public bool Fire;
    public int Noise;
    public bool Hidden;
    public Cell Clone() => (Cell)MemberwiseClone();
}

public sealed record Status(string Name, long Until, double SpeedMult);

public sealed class Actor
{
    public int Id;
    public string Name = "";
    public string Faction = "";
    public bool PlayerControlled;
    public bool Hidden;
    public int X, Y;
    public int Hp;
    public int BaseSpeed = 100;
    public Dictionary<string, int> Characteristics = new();
    public Dictionary<string, int> Bonuses = new();
    public Dictionary<string, int> Costs = new();
    public int Ammo, MaxAmmo;
    public Dictionary<string, int> Charges = new();
    public Dictionary<string, long> CooldownUntil = new();
    public List<Status> Statuses = new();
    public List<string> Tags = new();
    public long NextTurn;

    public bool Alive => Hp > 0;

    public double Speed(long now) =>
        Statuses.Where(s => s.Until > now).Aggregate((double)BaseSpeed, (v, s) => v * s.SpeedMult);

    public Actor Clone()
    {
        var a = (Actor)MemberwiseClone();
        a.Characteristics = new(Characteristics);
        a.Bonuses = new(Bonuses);
        a.Costs = new(Costs);
        a.Charges = new(Charges);
        a.CooldownUntil = new(CooldownUntil);
        a.Statuses = new(Statuses);
        a.Tags = new(Tags);
        return a;
    }
}

public struct Rng
{
    public ulong S;
    public Rng(ulong seed) { S = seed == 0 ? 0x9E3779B97F4A7C15UL : seed * 0x9E3779B97F4A7C15UL; }
    public int Next(int n)
    {
        S ^= S << 13; S ^= S >> 7; S ^= S << 17;
        return (int)(S % (ulong)n);
    }
}

public sealed class State
{
    public int W, H;
    public Cell[,] Cells;
    public List<Actor> Actors = new();
    public long Now;
    public Rng Rng;

    public State(int w, int h)
    {
        W = w; H = h;
        Cells = new Cell[w, h];
        for (int x = 0; x < w; x++)
            for (int y = 0; y < h; y++)
                Cells[x, y] = new Cell();
    }

    public State Clone()
    {
        var s = new State(W, H) { Now = Now, Rng = Rng };
        for (int x = 0; x < W; x++)
            for (int y = 0; y < H; y++)
                s.Cells[x, y] = Cells[x, y].Clone();
        s.Actors = Actors.Select(a => a.Clone()).ToList();
        return s;
    }

    public bool InBounds(int x, int y) => x >= 0 && y >= 0 && x < W && y < H;
    public Actor Get(int id) => Actors.First(a => a.Id == id);
    public Actor? At(int x, int y) => Actors.FirstOrDefault(a => a.Alive && a.X == x && a.Y == y);
    public bool Blocks(int x, int y) => !InBounds(x, y) || Cells[x, y].Wall || Cells[x, y].Door == Door.Closed;
    public bool Free(int x, int y) => !Blocks(x, y) && At(x, y) == null;
}
