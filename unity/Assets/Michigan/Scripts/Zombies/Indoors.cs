using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Who is in which of the buildings that have an inside, and where there is room for one more (what zombie_horde.gd knows about houses).
    public sealed class Indoors
    {
        public const double Each = 5;                          // m2 of floor for each of them: a building with less is full
        const int Tries = 40;

        public sealed class House
        {
            public Insides.Home Home; public Vector2[] Ring; public double Size; public int Count; internal bool Here;      // Size: m2 on all floors
            public (Vector2Int, int) Key => (Home.Tile, Home.Building);
            public int Room => (int)(Size / Each) - Count;
        }

        readonly Zombies zombies; readonly WorldStreamer world; readonly Dictionary<(Vector2Int, int), House> houses = new Dictionary<(Vector2Int, int), House>();
        readonly List<(Vector2Int, int)> gone = new List<(Vector2Int, int)>(); readonly List<ZombieMind> standing = new List<ZombieMind>(); readonly List<House> open = new List<House>(); float[] weights = new float[16];
        public int Count { get; private set; }                 // how many are in buildings

        public Indoors(Zombies z, WorldStreamer w) { zombies = z; world = w; }

        internal void Added() => Count++;
        public IEnumerable<House> Houses => houses.Values;
        public House Of((Vector2Int, int) key) => houses.TryGetValue(key, out var h) && h.Home.Ready ? h : null;
        static Vector2 InTile(House h, WorldPoint w) => new Vector2((float)(w.X - h.Home.Tile.x * 1000.0), (float)((h.Home.Tile.y + 1) * 1000.0 - w.Y));
        static bool Holds(House h, WorldPoint w) { var p = InTile(h, w); return Homes.Away(h.Home.Bounds, p) <= 0 && Shapes.Inside(p, h.Ring); }

        /// The building at this place, if its inside is there.
        public House At(WorldPoint w) { foreach (var h in houses.Values) if (h.Home.Ready && Holds(h, w)) return h; return null; }

        /// Which buildings have their inside now, and who went in or out on their own feet.
        public void Look()
        {
            foreach (var h in houses.Values) h.Here = false;
            if (world.Insides) foreach (var h in world.Insides.All)
            {
                if (!h.Ready || h.Inside.Floors < 1) continue;
                var key = (h.Tile, h.Building);
                if (!houses.TryGetValue(key, out var o) || o.Home != h) { var ring = h.Of.Buildings[h.Building].Ring; houses[key] = o = new House { Home = h, Ring = ring, Size = Math.Abs(Shapes.Area(ring)) * h.Inside.Floors }; }
                o.Here = true; o.Count = 0;
            }
            gone.Clear(); foreach (var h in houses) if (!h.Value.Here) gone.Add(h.Key);
            foreach (var k in gone) houses.Remove(k);
            Count = 0;
            foreach (var m in zombies.Mob.Minds)
            {
                if (m.Gone) continue;
                if (m.Strayed)
                {
                    m.Strayed = false; var w = world.ToWorld(m.Feet); var was = m.Within == null ? null : Of(m.Within.Value);
                    if (was == null || !Holds(was, w)) { var now = At(w); if (now != null) m.Within = now.Key; else if (was != null || !world.InBuilding(w)) m.Within = null; }
                }
                if (m.Within == null) continue;
                Count++; if (houses.TryGetValue(m.Within.Value, out var h)) h.Count++;
            }
            foreach (var h in houses.Values) StepAside(h);
        }

        /// Does it stand in a building whose inside is no longer there?
        public bool Homeless(ZombieMind m) => m.Within != null && Of(m.Within.Value) == null;

        /// Somewhere on a floor of this building, clear of walls, furniture and stairs.
        public bool Spot(House h, out Vector3 at)
        {
            at = default; var i = h.Home.Inside; var b = h.Home.Bounds; float storey = (float)i.Look.Storey, up = Mathf.Min(storey - 0.5f, 2.2f);
            for (int k = 0; k < Tries; k++)
            {
                var p = b.At + new Vector2(b.Size.x * zombies.Chance, b.Size.y * zombies.Chance);
                if (!Shapes.Inside(p, h.Ring)) continue;
                int level = zombies.Chance > 0.5f ? Math.Min((int)(zombies.Chance * i.Floors), i.Floors - 1) : 0;
                at = world.ToScene(new WorldPoint(h.Home.Tile.x * 1000.0 + p.x, (h.Home.Tile.y + 1) * 1000.0 - p.y), (float)i.Look.Floor + level * storey);
                // From below the ceiling down to the floor, with no furniture or stairs in between.
                if (!ZombiePaths.Ray(at + Vector3.up * up, at + Vector3.down * 0.3f, out var hit) || Math.Abs(hit.point.y - at.y) > 0.05 || !zombies.Free(at)) continue;
                return true;
            }
            return false;
        }

        /// Somewhere in one of them: a few in every house rather than all of them in the department store.
        public bool Spot(out Vector3 at, out House house)
        {
            at = default; house = null; open.Clear();
            foreach (var h in houses.Values) if (h.Home.Ready && h.Room > 0) open.Add(h);
            if (open.Count == 0) return false;
            if (weights.Length != open.Count) weights = new float[open.Count];
            for (int k = 0; k < open.Count; k++) weights[k] = (float)(Math.Sqrt(open[k].Size) / (1 + open[k].Count));
            for (int k = 0; k < 4; k++) { house = open[zombies.Weighted(weights)]; if (Spot(house, out at)) return true; }
            return false;
        }

        /// Where furniture was brought in, whoever stands in it steps aside. (One look later: physics hears of it a moment after.)
        void StepAside(House h)
        {
            if (h.Home.Furniture == null) return;
            foreach (var g in h.Home.Furniture)
            {
                if (!g.Ready) { g.Looks = 0; continue; }
                if (g.Looks > 1 || ++g.Looks < 2) continue;
                standing.Clear();
                foreach (var m in zombies.Mob.Minds)
                    if (!m.Gone && m.Within == h.Key && !m.Low && !m.Busy && m.State == ZombieMind.What.Idle && Math.Abs(m.Feet.y - Height(h, g.Z)) < 1 && Homes.Away(g.Bounds, InTile(h, world.ToWorld(m.Feet))) < 1) standing.Add(m);
                foreach (var m in standing) if (!ZombiePaths.IsFree(m.Feet + Vector3.up * 0.05f)) { if (Spot(h, out var at)) { m.Feet = at; m.Stand(); } else zombies.Leaves(m); }
            }
        }

        float Height(House h, double z) => world.ToScene(new WorldPoint(h.Home.Tile.x * 1000.0, h.Home.Tile.y * 1000.0), (float)z).y;
    }
}
