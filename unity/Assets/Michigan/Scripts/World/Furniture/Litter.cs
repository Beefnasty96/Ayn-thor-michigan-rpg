using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;

namespace Michigan
{
    /// What people left on the floors when they went through a place (litter.gd): goods that fell off the shelves and clothes,
    /// which can be picked up, and paper, boxes, broken glass and drawers they emptied, which can't. And chairs they knocked over. The same room is always the same.
    public sealed class Litter
    {
        static readonly Col PAPER = new Col(0.88, 0.87, 0.82, K.PAPER_EDGES / 255.0), NEWS = new Col(0.74, 0.73, 0.69, K.PAINT / 255.0), BOARD = new Col(0.72, 0.58, 0.40, K.CARDBOARD / 255.0), BOARD_DARK = new Col(0.50, 0.39, 0.26, K.CARDBOARD / 255.0),
            SHARD = new Col(0.66, 0.78, 0.80, K.ENAMEL / 255.0), WOOD = new Col(0.62, 0.47, 0.30, K.OAK / 255.0), HANDLE = new Col(0.55, 0.52, 0.44, K.BRUSHED / 255.0);
        static readonly Col[] PLASTIC = { new Col(0.90, 0.90, 0.90, K.PLASTIC / 255.0), new Col(0.16, 0.16, 0.18, K.PLASTIC / 255.0), new Col(0.72, 0.76, 0.78, K.PLASTIC / 255.0), new Col(0.82, 0.66, 0.24, K.PLASTIC / 255.0) };
        static readonly string[] TIPS = { "chair", "office_chair", "guest_chair", "mf_chair", "cb_chair", "ts_chair", "bq_chair", "ml_chair", "pd_chair", "stool" }, DRAWERS = { "drawer", "dresser", "desk", "nightstand", "bedside", "chest", "file" },
            WARDROBES = { "dresser", "wardrobe", "closet", "hamper" }, CLOTHES = { "hung_shirt", "hung_pants", "sweater", "hung_shirt", "hung_dress", "towel" };
        const int MOST = 26, MOST_TRASH = 34, MOST_TRASH_HERE = 70;       // (here: in a block of a big store)
                    // things to pick up on the floor of one room, and things not to
        const double TAU = Math.PI * 2;

        FurnitureMaker maker; RoomSurvey s; double mess, z; Dice rng; R2 box; bool walls; List<V2> bare; readonly List<R2> full = new List<R2>(), rugs = new List<R2>(); int things;
        double Randf() => rng.Float(); double Between(double a, double b) => rng.Range((float)a, (float)b);

        /// After the furniture of a room was made: strew the floor. first: the number of its first container.
        public static void Strew(FurnitureMaker maker, RoomJob e, List<Placed> list, int first)
        {
            bool block = !string.IsNullOrEmpty(e.use) && e.use.EndsWith("_block", StringComparison.Ordinal);       // a part of a big store: it has no walls, but a list of places on its floor
            var l = new Litter { maker = maker, s = e.room, mess = maker.Sack.Mess, z = e.z, rng = new Dice(Hashes.OfAll((long)e.seed, "litter")), walls = !block && e.room.box.HasArea(), bare = block && e.bare != null && e.bare.Count > 0 ? e.bare : null };
            l.LookRound(list); if (!l.box.HasArea()) return;
            l.Fallen(first); l.Trash(string.IsNullOrEmpty(e.use)); if (e.use == "am_block" && e.of == "allmart") l.Cart();
        }

        void LookRound(List<Placed> list)
        {
            box = s.box; full.AddRange(s.solid); if (s.flight.HasArea()) full.Add(s.landings.Merge(s.flight));
            foreach (var p in list)
            {
                R2 r = HomeFurnish.TurnedBox(p.at, p.turn); if (!box.HasArea()) box = r; else if (!walls) box = box.Merge(r);
                if (p.d.K == "rug") rugs.Add(r); else if (p.on < 0 && p.y < 0.4) full.Add(r);
            }
        }

        /// Is there floor to see, r metres round a point?
        bool Free(V2 p, double r)
        {
            foreach (V2 q in new[] { new V2(r, r), new V2(-r, r), new V2(r, -r), new V2(-r, -r) }) if (walls && !(s.box.HasPoint(p + q) && s.HasPoint(p + q))) return false;
            foreach (R2 o in full) if (o.Grow(r).HasPoint(p)) return false;
            return true;
        }

        bool Anywhere(double r, out V2 p)
        {
            if (bare != null)
            {
                for (int q = 0; q < 6; q++) { V2 a = bare[(int)(rng.Next() % bare.Count)]; double x = Between(-0.2, 0.2), y = Between(-0.2, 0.2); p = a + new V2(x, y); if (Free(p, r)) return true; }
                p = V2.Zero; return false;
            }
            for (int q = 0; q < 6; q++) { double x = Randf(), y = Randf(); p = box.position + box.size * new V2(x, y); if (Free(p, r)) return true; }
            p = V2.Zero; return false;
        }

        /// The maker's next strokes lie flat on the floor. up: a hair, so that sheets don't flicker.
        void At(V2 p, double turn, double up = 0)
        {
            V2 c = s.frame.From(p); double rug = 0; foreach (R2 r in rugs) if (r.Grow(0.1).HasPoint(p)) rug = 0.013;
            maker.Here = new Xf(new Basis(V3.Up, turn), new V3(c.x, z + (bare == null ? 0.003 : 0.010) + rug + up, c.y)); double a = Randf(), b = Randf(); maker.Shift = new V2(a, b);
        }

        static bool Any(string[] words, string name) { foreach (string w in words) if (name.Contains(w)) return true; return false; }

        void Fallen(int first)
        {
            for (int n = first; n < maker.containers.Count; n++)
            {
                if (things >= MOST) return;
                var c = maker.containers[n]; string name = c.Name.ToLowerInvariant();
                if (c.Sold != null && c.Sold.Count > 0 && Randf() < 0.5 * mess) for (int k = rng.Range(1, 3); k > 0; k--) { string kind = c.Sold[(int)(rng.Next() % c.Sold.Count)]; Drop(c, Items.OneOf(kind, ref rng)); }
                if (s.role is "bedroom" or "closet" or "apartment" && Any(WARDROBES, name) && Randf() < 0.75 * mess) for (int k = rng.Range(1, 4); k > 0; k--) Drop(c, CLOTHES[rng.Next() % 6]);
                if (Any(DRAWERS, name) && Randf() < 0.34 * mess) Drawer(c);
            }
        }

        /// A place on the floor before a piece of furniture.
        bool Before(FurnitureMaker.Holder c, double near, double far, double r, out V2 f)
        {
            V3 b = c.Box.Position, e = c.Box.End;
            for (int q = 0; q < 3; q++)
            {
                double side = q == 2 ? -1 : 1, front = side > 0 ? e.Z : b.Z, along = Randf(), x = b.X + (e.X - b.X) * along; V3 p = c.At * new V3(x, 0, front + side * (r + Between(near, far)));
                f = s.frame.To(new V2(p.X, p.Z)); if (Free(f, r)) return true;
            }
            f = V2.Zero; return false;
        }

        void Drop(FurnitureMaker.Holder c, string id) { if (Items.Known(id) && Before(c, 0.02, 0.62, 0.10, out V2 p)) Put(id, p); }

        /// Lays a thing on the floor, as it fell.
        void Put(string id, V2 p)
        {
            int v = (int)(rng.Next() % 4); var m = ItemModels.Of(id, v); if (m == null) return; V3 size = m.Size; var tip = Basis.Identity;
            if (size.Y > Math.Min(size.X, size.Z) * 1.15 && Randf() < 0.75)
                tip = size.X <= size.Z ? new Basis(new V3(0, 0, 1), Math.PI * 0.5) : new Basis(new V3(1, 0, 0), Math.PI * 0.5 * (Randf() < 0.5 ? 1 : -1));       // on its side, the thin side down
            At(p, Randf() * TAU); double low = 1e9;
            for (int k = 0; k < 8; k++) low = Math.Min(low, (tip * new V3((k & 1) == 0 ? m.Low.X : m.High.X, (k & 2) == 0 ? m.Low.Y : m.High.Y, (k & 4) == 0 ? m.Low.Z : m.High.Z)).Y);
            maker.stands.Add(new FurnitureKit.Loose { Id = id, At = maker.Here * new Xf(tip, new V3(0, -low, 0)), Low = m.Low, High = m.High, Number = v, Exact = true }); things++;
        }

        // ------------------------------------------------------------ and what nobody wants

        void Trash(bool home)
        {
            double area = bare == null ? (double)box.size.X * box.size.Y : bare.Count / 150.0 * 144;
            int many = Math.Min((int)(area * (home ? 0.38 : bare == null ? 0.30 : 0.45) * mess * Between(0.6, 1.3)), bare == null ? MOST_TRASH : MOST_TRASH_HERE);
            for (int q = 0; q < many; q++) { double x = Randf(), up = 0.0006 * q; if (x < 0.40) Sheets(up); else if (x < 0.55) Crumpled(); else if (x < 0.72) FlatBox(up); else if (x < 0.82) OpenBox(); else if (x < 0.92) PlasticBag(); else Shards(); }
        }

        /// A shopping cart left in the middle of an aisle, upright or turned over.
        void Cart()
        {
            if (Randf() > 0.55 * mess) return;
            bare = null;                                       // (among the shelves, not in a doorway)
            if (!Anywhere(0.85, out V2 p)) return;
            At(p, Randf() * TAU); if (Randf() < 0.45) maker.Here = maker.Here * new Xf(new Basis(new V3(0, 0, 1), Math.PI * 0.5), new V3(0.45, 0.28, 0));
            AllMartMaker.Cart(maker, Randf() < 0.8 ? AllMartMaker.AM_BLUE : AllMartMaker.AM_SUN); maker.Bump(-0.27, 0.27, 0, 0.95, -0.45, 0.45);
        }

        void Sheets(double up)
        {
            if (!Anywhere(0.16, out V2 p)) return;
            maker.Detail(false); Col c = Randf() < 0.7 ? PAPER : NEWS; int n = rng.Range(1, 3);
            for (int q = 0; q < n; q++) { double x = Between(-0.12, 0.12), y = Between(-0.12, 0.12); At(p + new V2(x, y) * Math.Min(q, 1), Randf() * TAU, up + q * 0.0002); maker.Flat(-0.108, 0.108, -0.14, 0.14, 0, c.Darkened(Randf() * 0.12)); }
        }

        void Crumpled()
        {
            if (!Anywhere(0.06, out V2 p)) return;
            maker.Detail(true); At(p, Randf() * TAU); double r = Between(0.025, 0.045); Col c = PAPER.Darkened(Randf() * 0.15);
            maker.Turned(0, 0, new[] { new V2(r * 0.5, 0), new V2(r, r * 0.6), new V2(r * 0.7, r * 1.5), new V2(0, r * 1.7) }, 5, c, 1, Between(0.7, 1)); maker.Detail(false);
        }

        /// A cardboard box somebody trod flat.
        void FlatBox(double up)
        {
            if (!Anywhere(0.3, out V2 p)) return;
            At(p, Randf() * TAU, up); double w = Between(0.20, 0.34), d = Between(0.14, 0.26); maker.Box(-w, w, 0, 0.008, -d, d, BOARD.Darkened(Randf() * 0.12), FurnitureKit.ALL & ~FurnitureKit.BOTTOM);
            maker.Flat(-0.012, 0.012, -d, d, 0.0085, BOARD_DARK); maker.Flat(-w - 0.10, -w, -d * 0.9, d * 0.9, 0.003, BOARD.Darkened(0.06));
        }

        /// An empty box with its flaps open.
        void OpenBox()
        {
            if (!Anywhere(0.26, out V2 p)) return;
            At(p, Randf() * TAU); double w = Between(0.14, 0.22), d = Between(0.11, 0.17), h = Between(0.14, 0.26);
            if (Randf() < 0.4) maker.Here = maker.Here * new Xf(new Basis(new V3(1, 0, 0), Math.PI * 0.5), new V3(0, d, 0));      // on its side
            Hollow(w, d, h, BOARD, BOARD_DARK);
            foreach (double e in new[] { -1.0, 1.0 })
            {
                V3 o = new V3(e * w, h, 0), f = o + new V3(e * 0.09, -0.03, 0);
                foreach (double n in new[] { -1.0, 1.0 }) maker.Quad(o + new V3(0, 0, -d), o + new V3(0, 0, d), f + new V3(0, 0, d), f + new V3(0, 0, -d), new V3(e * 0.3, 1, 0).Normalized() * n, BOARD, V2.Zero, new V2(d * 2, 0), new V2(d * 2, 0.1), new V2(0, 0.1));
            }
        }

        /// A box without a lid, seen from outside and inside.
        void Hollow(double w, double d, double h, Col outer, Col inner)
        {
            maker.Box(-w, w, 0, h, -d, d, outer, FurnitureKit.ALL & ~FurnitureKit.TOP); const double t = 0.008; maker.Flat(-w + t, w - t, -d + t, d - t, t, inner);
            foreach (double e in new[] { -1.0, 1.0 })
            {
                maker.Side(e * (w - t), t, h, -d + t, d - t, inner, e < 0); double k = e * (d - t);
                maker.Quad(new V3(-w + t, t, k), new V3(w - t, t, k), new V3(w - t, h, k), new V3(-w + t, h, k), new V3(0, 0, -e), inner, new V2(-w, 0), new V2(w, 0), new V2(w, h), new V2(-w, h));
                maker.Flat(-w, w, Math.Min(e * d, k), Math.Max(e * d, k), h, outer); maker.Flat(Math.Min(e * w, e * (w - t)), Math.Max(e * w, e * (w - t)), -d, d, h, outer);
            }
        }

        void PlasticBag()
        {
            if (!Anywhere(0.16, out V2 p)) return;
            maker.Detail(true); At(p, Randf() * TAU); Col c = PLASTIC[rng.Next() % 4]; double r = Between(0.10, 0.17);
            maker.Turned(0, 0, new[] { new V2(r, 0), new V2(r * 0.8, r * 0.28), new V2(r * 0.35, r * 0.42), new V2(0, r * 0.36) }, 7, c, 1, Between(0.55, 0.9)); maker.Detail(false);
        }

        void Shards()
        {
            if (!Anywhere(0.22, out V2 p)) return;
            maker.Detail(true); int n = rng.Range(5, 10);
            for (int q = 0; q < n; q++)
            {
                double way = Randf() * TAU, far = Randf() * 0.30; At(p + V2.FromAngle(way) * far, Randf() * TAU, 0.001 + 0.0003 * q); double a = Between(0.015, 0.05);
                maker.Quad(new V3(-a, 0, -a * 0.4), new V3(a * 0.7, 0, -a * 0.6), new V3(a, 0.002, a * 0.3), new V3(-a * 0.2, 0, a * 0.8), V3.Up, SHARD, V2.Zero, new V2(a, 0), new V2(a, a), new V2(0, a));
            }
            maker.Detail(false);
        }

        /// A drawer pulled out and emptied on the floor.
        void Drawer(FurnitureMaker.Holder c)
        {
            if (!Before(c, 0.08, 0.5, 0.26, out V2 p)) return;
            full.Add(new R2(p, V2.Zero).Grow(0.24)); At(p, Randf() * TAU); double w = Between(0.19, 0.25);
            if (Randf() < 0.35) maker.Box(-w, w, 0, 0.13, -0.19, 0.19, WOOD, FurnitureKit.ALL & ~FurnitureKit.BOTTOM); else Hollow(w, 0.19, 0.13, WOOD, WOOD.Darkened(0.2));
            maker.Box(-w - 0.015, w + 0.015, 0, 0.15, 0.19, 0.208, WOOD.Darkened(0.12)); maker.Detail(true); maker.Box(-0.05, 0.05, 0.07, 0.085, 0.208, 0.228, HANDLE); maker.Detail(false);
        }

        // ------------------------------------------------------------ chairs

        /// Where a chair lies that somebody knocked over, or the same place if it still stands.
        public static Xf Tipped(HomeFurnish h, Ransack sack, List<Placed> list, int n, Xf there)
        {
            var p = list[n]; if (Array.IndexOf(TIPS, p.d.K) < 0 || p.on >= 0 || p.d.Has("lb") || p.y > 0.02 || Ransack.Roll((long)p.seed, "tipped") > 0.38 * sack.Mess || h.s.reach == null || list.Exists(o => o.on == n)) return there;
            V3 size = p.s; var fall = there * new Xf(new Basis(new V3(0, 0, 1), -Math.PI * 0.5), new V3(size.X * 0.5 - size.Y * 0.5, size.X, 0)); R2? r = null;
            foreach (V3 c in new[] { V3.Zero, size, new V3(0, size.Y, 0), new V3(0, 0, size.Z) }) { V3 q = fall * c; V2 f = h.s.frame.To(new V2(q.X, q.Z)); r = r == null ? new R2(f, V2.Zero) : r.Value.Merge(new R2(f, V2.Zero)); }
            return h.CanLie(r.Value, HomeFurnish.TurnedBox(p.at, p.turn)) ? fall : there;
        }
    }
}
