using System.Text;

namespace Lab;

// What the player can see. With redact off, it shows everything: the control of E1.
public static class View
{
    public static string Render(State s, bool redact = true, Target? mark = null)
    {
        var sb = new StringBuilder();
        for (int y = 0; y < s.H; y++)
        {
            for (int x = 0; x < s.W; x++)
            {
                var c = s.Cells[x, y];
                var a = s.At(x, y);
                char g;
                if (redact && c.Hidden) g = '?';
                else if (a != null && !(redact && a.Hidden)) g = a.PlayerControlled ? '@' : a.Faction == "party" ? 'c' : a.Tags.Contains("undead") ? 'z' : 'm';
                else if (c.Wall) g = '#';
                else if (c.Door == Door.Closed) g = '+';
                else if (c.Door == Door.Open) g = '\'';
                else if (c.Fire) g = '^';
                else if (c.Noise > 0) g = '!';
                else g = '.';
                if (mark is { } m && m.X == x && m.Y == y && g == '.') g = 'X';
                sb.Append(g);
            }
            sb.Append('\n');
        }
        foreach (var a in s.Actors.Where(a => a.Alive && !(redact && (a.Hidden || s.Cells[a.X, a.Y].Hidden))).OrderBy(a => a.Id))
        {
            sb.Append($"#{a.Id} {a.Name} at {a.X},{a.Y} hp {a.Hp} next {a.NextTurn} speed {a.Speed(s.Now):0.##}");
            if (a.MaxAmmo > 0) sb.Append($" ammo {a.Ammo}/{a.MaxAmmo}");
            foreach (var kv in a.Charges.OrderBy(k => k.Key)) sb.Append($" {kv.Key} {kv.Value}");
            foreach (var kv in a.CooldownUntil.OrderBy(k => k.Key)) sb.Append($" {kv.Key} ready at {kv.Value}");
            foreach (var st in a.Statuses) sb.Append($" {st.Name} until {st.Until}");
            sb.Append('\n');
        }
        foreach (var a in s.Actors.Where(a => !a.Alive && !(redact && (a.Hidden || s.Cells[a.X, a.Y].Hidden))).OrderBy(a => a.Id))
            sb.Append($"#{a.Id} {a.Name} is dead\n");
        var noise = new List<string>();
        for (int x = 0; x < s.W; x++)
            for (int y = 0; y < s.H; y++)
                if (s.Cells[x, y].Noise > 0 && !(redact && s.Cells[x, y].Hidden)) noise.Add($"{x},{y}={s.Cells[x, y].Noise}");
        if (noise.Count > 0) sb.Append("noise " + string.Join(" ", noise) + "\n");
        sb.Append($"now {s.Now}\n");
        return sb.ToString();
    }

    // What the player knows: hidden actors removed, hidden cells taken as plain floor (agent).
    public static State Knowledge(State s)
    {
        var k = s.Clone();
        k.Actors.RemoveAll(a => a.Hidden);
        for (int x = 0; x < k.W; x++)
            for (int y = 0; y < k.H; y++)
                if (k.Cells[x, y].Hidden)
                    k.Cells[x, y] = new Cell { Hidden = true };
        return k;
    }
}
