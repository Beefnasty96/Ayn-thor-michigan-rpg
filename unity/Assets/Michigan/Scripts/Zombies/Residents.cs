using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Everybody who lived in Michigan, as zombies (residents.gd): those around the player exist, the others are only known. Who walked off
    /// stays where they went. Nobody comes or goes where the player would see it.
    /// Those who are in buildings come when its inside is there, and who is dead stays dead (Dead).
    public sealed class Residents
    {
        const double Reach = 220, Slack = 40, GiveUp = 40, Every = 0.3, NotCloser = 18, NotCloserIn = 6, Far = 90, Holds = 25, Jump = 120, Strays = 5; const int MostStrayed = 6000, GivesUp = 8;
        const double Spend = 1.0, SpendNew = 6.0;              // milliseconds of a frame for putting them down, and when the player just came here

        /// Somebody: their tile, and their number in it.
        public readonly struct Who : IEquatable<Who>
        {
            public readonly int X, Y, Id;
            public Who(Vector2Int k, int id) { X = k.x; Y = k.y; Id = id; }
            public Vector2Int Tile => new Vector2Int(X, Y);
            public bool Equals(Who o) => X == o.X && Y == o.Y && Id == o.Id;
            public override bool Equals(object o) => o is Who w && Equals(w);
            public override int GetHashCode() => unchecked((X * 73856093) ^ (Y * 19349663) ^ Id * 83492791);
            /// Always the same person: a man, a woman or a heavy one.
            public int Kind { get { uint d = Hashes.Of(X, Y, Id) % 100; return d < 44 ? ZombieModels.Man : d < 88 ? ZombieModels.Woman : ZombieModels.Big; } }
        }

        public int Most = 200; public readonly Dictionary<Who, ZombieMind> Live = new Dictionary<Who, ZombieMind>(); public readonly HashSet<Who> Dead = new HashSet<Who>();
        readonly Zombies zombies; readonly WorldStreamer world; readonly Transform player; readonly Transform eyes; Dice dice = new Dice(DateTime.Now.Ticks);
        readonly Dictionary<Who, (WorldPoint at, float y)> strayed = new Dictionary<Who, (WorldPoint, float)>(); readonly Dictionary<Who, int> inVain = new Dictionary<Who, int>();
        readonly List<Who> keys = new List<Who>(), queue = new List<Who>(), going = new List<Who>(); readonly List<long> order = new List<long>(); readonly HashSet<Who> wanted = new HashSet<Who>(); readonly Dictionary<Who, (Vector2Int, int)> homes = new Dictionary<Who, (Vector2Int, int)>();
        double timer; WorldPoint was; bool known, fresh = true, looked; int next;

        public Residents(Zombies z, WorldStreamer w, Transform p, Transform e) { zombies = z; world = w; player = p; eyes = e; }

        public int Waiting => queue.Count - next;

        public void Tick(double delta)
        {
            timer -= delta;
            if (timer <= 0) { timer = Every; var w = world.ToWorld(player.position); if (known && WorldPoint.Distance(w, was) > Jump) { fresh = true; looked = false; } was = w; known = true; Look(w); }
            Bring();
        }

        void Look(WorldPoint w)
        {
            zombies.Indoors.Look(); Around(w); order.Sort(); wanted.Clear(); queue.Clear(); next = 0;
            foreach (long o in order)
            {
                if (wanted.Count >= Most) break;
                var who = keys[(int)(o & 0xffffffff)]; wanted.Add(who);
                if (!Live.ContainsKey(who)) queue.Add(who);
            }
            looked = world.Pending == 0 && (!world.Insides || world.Insides.Pending == 0) && world.HasSurface(w); going.Clear(); int live = Live.Count;
            foreach (var l in Live)
            {
                if (wanted.Contains(l.Key)) continue;
                var at = l.Value.Feet; double d = Vector3.Distance(at, player.position);
                if (d > Reach + Slack || !world.HasSurface(world.ToWorld(at)) || (live > Most || zombies.Indoors.Homeless(l.Value)) && !Seen(at) && (l.Value.State < ZombieMind.What.Seek || live > Most && d > GiveUp)) { going.Add(l.Key); live--; }
            }
            foreach (var who in going) SendOff(who);
            // Those who hunt stay although nearer ones are wanted: newcomers wait, or there would be twice as many as the limit.
            int room = Math.Max(Most + Most / 4 - Live.Count, 0);
            if (queue.Count > room) queue.RemoveRange(room, queue.Count - room);
        }

        /// Everybody who could be here now, and in `order` how far away: decimetres << 32 | index.
        void Around(WorldPoint w)
        {
            keys.Clear(); order.Clear(); var c = w.Tile;
            void Add(in Who who, double d) { order.Add((long)(d * 10) << 32 | (uint)keys.Count); keys.Add(who); }
            for (int y = -1; y <= 1; y++)
            for (int x = -1; x <= 1; x++)
            {
                var k = c + new Vector2Int(x, y); var people = world.PeopleOf(k);
                if (people == null) continue;
                var p = new Vector2((float)(w.X - k.x * 1000.0), (float)((k.y + 1) * 1000.0 - w.Y));
                if (p.x < -Reach || p.y < -Reach || p.x > 1000 + Reach || p.y > 1000 + Reach) continue;
                var (lo, up) = PeopleData.Around(p, Reach);
                for (int v = lo.y; v <= up.y; v++)
                for (int u = lo.x; u <= up.x; u++)
                {
                    var ids = people.Out[v * 20 + u];
                    if (ids == null) continue;
                    foreach (int id in ids)
                    {
                        var who = new Who(k, id); double d = Shapes.Distance(p, people.At[id]);
                        if (d < Reach && !Dead.Contains(who) && !Live.ContainsKey(who) && !strayed.ContainsKey(who) && !Hopeless(who)) Add(who, d);
                    }
                }
            }
            // Those in the buildings whose inside is there, as many as have room.
            homes.Clear();
            foreach (var h in zombies.Indoors.Houses)
            {
                var people = world.PeopleOf(h.Home.Tile); int room = h.Room;
                if (!h.Home.Ready || people == null || room <= 0 || !people.In.TryGetValue(h.Home.Building, out var ids)) continue;
                double d = Homes.Away(h.Home.Bounds, new Vector2((float)(w.X - h.Home.Tile.x * 1000.0), (float)((h.Home.Tile.y + 1) * 1000.0 - w.Y))) + 4;
                foreach (int id in ids)
                {
                    if (room <= 0) break;
                    var who = new Who(h.Home.Tile, id);
                    if (Dead.Contains(who) || Live.ContainsKey(who) || strayed.ContainsKey(who) || Hopeless(who)) continue;
                    room--; homes[who] = h.Key; Add(who, d);
                }
            }
            foreach (var s in strayed) { double d = WorldPoint.Distance(w, s.Value.at); if (d < Reach && !Live.ContainsKey(s.Key) && !Hopeless(s.Key) && world.HasSurface(s.Value.at)) Add(s.Key, d); }
            foreach (var l in Live) { double d = Vector3.Distance(l.Value.Feet, player.position); if (d < Reach + Slack && !zombies.Indoors.Homeless(l.Value)) Add(l.Key, Math.Max(d - Holds, 0)); }
        }

        /// There was no room for them a few times: they are only tried now and then.
        bool Hopeless(in Who who) => inVain.Count > 0 && inVain.TryGetValue(who, out int n) && n >= GivesUp && dice.Float() > 0.02f;

        void Bring()
        {
            if (next >= queue.Count) { if (looked) fresh = false; return; }
            long until = System.Diagnostics.Stopwatch.GetTimestamp() + (long)((fresh ? SpendNew : Spend) * System.Diagnostics.Stopwatch.Frequency / 1000);
            while (next < queue.Count && System.Diagnostics.Stopwatch.GetTimestamp() < until)
            {
                var who = queue[next++];
                if (Live.ContainsKey(who)) continue;
                switch (SpotFor(who, out var at, out var within))
                {
                    case Spot.None: inVain.TryGetValue(who, out int n); inVain[who] = n + 1; break;
                    case Spot.Here: inVain.Remove(who); var m = zombies.Stand(who.Kind, at, dice.Float() * (float)ZombieMind.Tau, within); m.Who = who; Live[who] = m; break;
                }
            }
        }

        enum Spot { None, Later, Here }                        // Later: the player would see them appear

        Spot SpotFor(in Who who, out Vector3 at, out Indoors.House within)
        {
            at = default; within = null;
            if (strayed.TryGetValue(who, out var s))
            {
                at = world.ToScene(s.at, s.y);
                if (world.InBuilding(s.at) && (within = zombies.Indoors.At(s.at)) == null) return Spot.Later;        // its inside isn't there yet
                if (!MayAppear(at, within != null)) return Spot.Later;
                if (zombies.Free(at)) return Spot.Here;
                if (inVain.TryGetValue(who, out int tried) && tried >= 2) strayed.Remove(who);                // something stands there now: back to where they were
                return Spot.None;
            }
            var people = world.PeopleOf(who.Tile);
            if (people == null) return Spot.Later;
            if (!people.At.TryGetValue(who.Id, out var from))
            {
                if (!homes.TryGetValue(who, out var key) || (within = zombies.Indoors.Of(key)) == null) return Spot.Later;
                return !zombies.Indoors.Spot(within, out at) ? Spot.None : MayAppear(at, true) ? Spot.Here : Spot.Later;
            }
            inVain.TryGetValue(who, out int n); double wide = 1.5 * n;
            for (int q = 0; q < 5; q++)
            {
                double a = dice.Float() * ZombieMind.Tau, far = dice.Float() * (wide + 1.2 * q); var w = new WorldPoint(who.X * 1000.0 + from.x + Math.Cos(a) * far, (who.Y + 1) * 1000.0 - from.y - Math.Sin(a) * far);
                if (!world.HasSurface(w)) return Spot.Later;
                if (!zombies.Outdoors(w, out at)) continue;
                if (!MayAppear(at, false)) return Spot.Later;
                if (zombies.Free(at)) return Spot.Here;
            }
            return Spot.None;
        }

        /// The player was put down somewhere: whoever is right beside them comes back later, from farther off.
        public void MakeRoom()
        {
            going.Clear();
            foreach (var l in Live) if (Vector3.Distance(l.Value.Feet, player.position) < NotCloser) going.Add(l.Key);
            foreach (var who in going) { zombies.TakeAway(Live[who]); Live.Remove(who); }
        }

        /// Would the player not notice that somebody appears here out of nothing?
        bool MayAppear(Vector3 at, bool inside)
        {
            var off = at - player.position; double closest = inside ? NotCloserIn : NotCloser;
            if (fresh) return new Vector2(off.x, off.z).magnitude > closest;      // (whoever arrives may still hover high over the place)
            double d = off.magnitude;
            return d > Far || d > closest && !Seen(at);
        }

        bool Seen(Vector3 at)
        {
            var camera = Camera.main;
            if (!camera || Vector3.Distance(at, eyes.position) > Far) return false;
            bool In(Vector3 p) { var v = camera.WorldToViewportPoint(p); return v.z > 0 && v.x > 0 && v.x < 1 && v.y > 0 && v.y < 1; }
            var head = at + Vector3.up * 1.6f;
            return (In(head) || In(at + Vector3.up * 0.4f)) && (ZombieCrowd.ClearSight(eyes.position, head) || ZombieCrowd.ClearSight(eyes.position, at + Vector3.up * 0.8f));
        }

        /// Dead for good.
        public void Died(in Who who) { Live.Remove(who); strayed.Remove(who); Dead.Add(who); }

        /// Its body is gone; who it was comes back later.
        public void Forget(in Who who) => Live.Remove(who);

        /// The body goes, the person stays where they are now.
        void SendOff(in Who who)
        {
            var m = Live[who]; var w = world.ToWorld(m.Feet); var people = world.PeopleOf(who.Tile);
            // (Whoever belongs in a building and is still in it is put anywhere in it next time.)
            bool note = strayed.ContainsKey(who) || people != null && (people.At.TryGetValue(who.Id, out var home) ? WorldPoint.Distance(w, new WorldPoint(who.X * 1000.0 + home.x, (who.Y + 1) * 1000.0 - home.y)) >= Strays : !(m.Within is var (tile, building) && tile == who.Tile && people.In.TryGetValue(building, out var ids) && ids.Contains(who.Id)));
            if (note) { strayed.Remove(who); if (strayed.Count >= MostStrayed) foreach (var first in strayed.Keys) { strayed.Remove(first); break; } strayed[who] = (w, m.Feet.y); }
            zombies.TakeAway(m); Live.Remove(who);
        }

        /// Nobody is here any more, for checks.
        public void Clear() { foreach (var m in Live.Values) zombies.TakeAway(m); Live.Clear(); queue.Clear(); next = 0; }
    }
}
