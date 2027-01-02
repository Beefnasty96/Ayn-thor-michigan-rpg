// Made from dealer_exterior.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using Extent = Michigan.Stores.Extent;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class DealerExterior : McFatExterior
    {
        /// The outside of the car dealerships on a tile: a band of sheet metal round the roof, a portal in the chain's color with its emblem
        /// round the door, big letters, strings of pennants, a tube man, whoever stands on the roof, and the sign by the road. All of it is
        /// modeled, see DealerArt. Drawn in the tile's coordinates like McFatExterior. Safe on worker threads.
        public static readonly Col METAL = new Col(0.80, 0.81, 0.82, K.STEEL / 255.0);
        public static readonly Col[] PENNANTS = new[] { new Col(0.86, 0.12, 0.10, K.PLASTIC / 255.0), new Col(0.96, 0.96, 0.94, K.PLASTIC / 255.0), new Col(0.12, 0.30, 0.72, K.PLASTIC / 255.0), new Col(0.98, 0.82, 0.12, K.PLASTIC / 255.0) };
        public static readonly double POLES = 13.0;   // how far before the front the light poles stand
        public int _who = 0;
        public Shop _mcf = default; public readonly List<(V2 at, double r)> _things = new List<(V2, double)>();
        public V2 _band = new V2(4.7, 6.1);   // the edge of the roof, from and to
        public static new StoreParts Build(StoreLand t, List<Shop> stores) => stores.Count == 0 ? null : BuildAll(t, stores, new DealerExterior(), new DealerExterior());
        protected virtual void Begin(Shop mcf)
        {
            _mcf = mcf;
            _style = mcf.Style;
            _who = Clamp(_style - Dealer.FIRST, 0, Dealer.NAMES.Size() - 1);
            _l = new FurnitureLook { theme = _style };
        }
        protected override void Store(StoreLand t, Shop mcf, BuildingPlan plan, BuildingGrid occ)
        {
            Begin(mcf);
            _things.Clear();
            double high = mcf.High;
            _band = !mcf.Tall ? new V2(Stores.DealerCeiling(high - 0.02) + 0.12, high + 0.5) : new V2(3.2, 4.5);
            base.Store(t, mcf, plan, occ);
        }
        /// Something stands here: no car may.
        protected virtual void Note(V2 p, double r)
        {
            _things.Add((p, r));
        }
        // ------------------------------------------------------------ the edge of the roof
        protected override void RoofEdge(V2[] ring, double area, List<StoreWall> walls, double high, bool tall)
        {
            var c = DealerArt.Band(_who, _who >= Dealer.MAKES ? K.RIBBED : K.STEEL);
            var y0 = _band.x;
            var y1 = _band.y;
            if (tall)
            {
                Sweep(ring, area, walls, new[] { new V2(0.0, y0), new V2(0.18, y0), new V2(0.18, y1), new V2(0.0, y1 + 0.05) }, c);
                return;
            }
            Sweep(ring, area, walls, new[] { new V2(0.0, y0), new V2(0.16, y0), new V2(0.16, y1), new V2(-0.22, y1), new V2(-0.22, high) }, c);
            var trim = DealerArt.First(_who).GetLuminance() < 0.6 ? DealerArt.First(_who, K.STEEL) : DealerArt.Extra(_who, K.STEEL);
            Sweep(ring, area, walls, new[] { new V2(0.16, y0), new V2(0.20, y0), new V2(0.20, y0 + 0.12), new V2(0.16, y0 + 0.12) }, trim);
            Sweep(ring, area, walls, new[] { new V2(0.16, y1 - 0.09), new V2(0.20, y1 - 0.09), new V2(0.20, y1 + 0.03), new V2(-0.24, y1 + 0.03) }, trim);
        }
        // ------------------------------------------------------------ signs
        /// Where a point is on a wall that looks `out`, from p: x of _face().
        protected static double Along(V2 p, V2 @out, V2 q)
        {
            return (q - p).Dot(new V2(@out.y, -@out.x));
        }
        protected override void Signs(Shop mcf, List<StoreWall> walls, double high, BuildingPlan plan)
        {
            V2 c = ((V2)plan.Main.C);
            V2 @out = -((V2)plan.Main.In);
            // How far the front goes to both sides of the door.
            var lo = 0.0;
            var hi = 0.0;
            var jut = 0.0;   // how far parts of it stand out: the letters go before those
            foreach (StoreWall w in walls)
            {
                if (w.free && w.@out.Dot(@out) > 0.99 && Math.Abs((w.mid - c).Dot(@out)) < 0.35)
                {
                    jut = Math.Max(jut, (w.mid - c).Dot(@out));
                    foreach (V2 p in new[] { w.a, w.b })
                    {
                        lo = Math.Min(lo, Along(c, @out, p));
                        hi = Math.Max(hi, Along(c, @out, p));
                    }
                }
            }
            // As far as nothing stands out before it or lies back: that would hide the letters.
            foreach (StoreWall w in walls)
            {
                if (w.@out.Dot(@out) > 0.7 && Math.Abs((w.mid - c).Dot(@out)) >= 0.35)
                {
                    var a = Along(c, @out, w.a);
                    var b = Along(c, @out, w.b);
                    if (Math.Max(a, b) < 0.5) lo = Math.Max(lo, Math.Max(a, b));
                    else if (Math.Min(a, b) > -0.5) hi = Math.Min(hi, Math.Min(a, b));
                }
            }
            Face(c, _floor, @out);
            var front = at;
            var half = Math.Min(Clamp((hi - lo) * 0.22, 2.1, 4.4), (hi - lo) * 0.5);
            var cx = Clamp(0.0, lo + half, hi - half);
            var deep = high > 5.2 ? 1.5 : 0.9;
            var y0 = !mcf.Tall ? Math.Max(2.95, _band.x - 1.1) : 3.0;
            var y1 = _band.y + (!mcf.Tall ? 0.9 : 0.5);
            var mainC = DealerArt.First(_who, K.ENAMEL);
            Box(cx - half, cx + half, y0, y1, 0.03, deep, mainC, ALL & ~BACK);
            Box(cx - half - 0.05, cx + half + 0.05, y0 - 0.10, y0, 0.03, deep + 0.05, METAL, ALL & ~BACK);
            if (_band.y < y1) Box(cx - half, cx + half, _band.y, y1, -0.30, 0.0, mainC, BACK | LEFT | RIGHT | TOP);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                var x = cx + s * (half - 0.22);
                var ok = Math.Abs(x) > 1.25;
                foreach (Door d in plan.Doors())
                {
                    ok = ok && !(((V2)d.In).Dot(@out) < -0.9 && Math.Abs(Along(c, @out, ((V2)d.C)) - x) < d.Wide * 0.5 + 0.5);
                }
                if (ok)
                {
                    var p = front * new V3(x, 0, deep - 0.3);
                    var foot = Low(_land, new V2(p.x, p.z), 0.4) - _floor - 0.1;
                    Box(x - 0.22, x + 0.22, foot, y0 - 0.10, deep - 0.48, deep - 0.04, mainC, SIDES);
                    Bump(x - 0.22, x + 0.22, foot, y0 - 0.10, deep - 0.48, deep - 0.04);
                    Note(new V2(p.x, p.z), 0.7);
                }
            }
            // The emblem on the portal. The name there, too, or in bigger letters beside it.
            string text = Dealer.SIGNS[_who];
            string under = Dealer.UNDER[_who];
            var tall = y1 - y0;
            var span = DealerArt.WidthOf(text);
            var here = Math.Min(tall * 0.30, (half * 2.0 - 0.6) / span);
            var rooms = new[] { cx - half - lo, hi - cx - half };
            var side = rooms[0] > rooms[1] ? 0 : 1;
            var beside = Math.Min(Math.Min(1.15, (_band.y - _band.x) * 0.62), ((double)rooms[side] - 1.0) / span);
            var ink = DealerArt.Ink(_who);
            var letters = ink;
            if (Math.Abs(ink.GetLuminance() - DealerArt.Band(_who).GetLuminance()) < 0.3)
            {
                letters = Math.Abs(mainC.GetLuminance() - DealerArt.Band(_who).GetLuminance()) > 0.2 ? mainC : DealerArt.Band(_who).GetLuminance() < 0.5 ? CANDY_WHITE : SOOT;
            }
            var by = (_band.x + _band.y) * 0.5 + 0.02;
            var z = (!mcf.Tall ? 0.20 : 0.22) + jut;
            if (beside > here * 1.1)
            {
                DealerArt.Emblem(this, _who, cx, (y0 + y1) * 0.5 + (under == "" ? 0.0 : tall * 0.10), Math.Min(tall * (under == "" ? 0.40 : 0.32), half * 0.8), deep, 0.14);
                if (under != "") DealerArt.Word(this, under, cx, y0 + 0.14, tall * 0.13, deep + 0.05, ink, half * 2.0 - 0.4, 0.05);
                var x = side == 0 ? (lo + cx - half) * 0.5 : (hi + cx + half) * 0.5;
                DealerArt.Word(this, text, x, by - beside * 0.5, beside, z + 0.08, letters, double.PositiveInfinity, 0.10);
            }
            else
            {
                DealerArt.Emblem(this, _who, cx, y1 - tall * 0.36, Math.Min(tall * 0.30, half * 0.8), deep, 0.14);
                DealerArt.Word(this, text, cx, y0 + tall * (under != "" ? 0.22 : 0.10), here * 0.8, deep + 0.08, ink, half * 2.0 - 0.4, 0.08);
                if (under != "") DealerArt.Word(this, under, cx, y0 + tall * 0.06, tall * 0.10, deep + 0.05, ink, half * 2.0 - 0.6, 0.05);
                side = 1 - side;
            }
            // On the other side: what they promise.
            double room = rooms[1 - side];
            if (room > 3.4)
            {
                var x = side == 1 ? (lo + cx - half) * 0.5 : (hi + cx + half) * 0.5;
                var s = (string)Dealer.SLOGANS[_who];
                var h = Math.Min(Math.Min(0.62, (_band.y - _band.x) * 0.4), (room - 0.8) / DealerArt.WidthOf(s));
                if (h > 0.13) DealerArt.Word(this, s, x, by - h * 0.5, h, z + 0.04, letters, double.PositiveInfinity, 0.04);
            }
            OnTheWalls(walls, plan, @out);
        }
        /// Letters and banners on the other walls, and "SERVICE" over the doors for cars.
        protected virtual void OnTheWalls(List<StoreWall> walls, BuildingPlan plan, V2 front)
        {
            var doors = plan.Doors();
            var h = Math.Min(0.8, (_band.y - _band.x) * 0.5);
            var by = (_band.x + _band.y) * 0.5;
            var band = DealerArt.Band(_who);
            var letters = band.GetLuminance() < 0.45 ? CANDY_WHITE : SOOT;
            var signs = new HashSet<(int, int)>();
            foreach (StoreWall w in walls)
            {
                if (!w.free || w.seg < 3.0) continue;
                Face(w.mid, _floor, w.@out);
                var mine = doors.Filter((d) => d.Wall == w.q);
                var bays = mine.Filter((d) => d.Use == "bay");
                var x1 = w.seg * 0.5;
                if (!bays.IsEmpty())
                {
                    var mid = V2.Zero;
                    foreach (Door d in bays) mid += ((V2)d.C) / (double)bays.Size();
                    var x = Along(w.mid, w.@out, mid);
                    var text = (string)new[] { "SERVICE", "SERVICE AND EXCUSES", "SERVICE SOMEDAY" }[_mcf.Seed / 13 % 3];
                    DealerArt.Word(this, text, Clamp(x, -x1 + 1.5, x1 - 1.5), by - h * 0.4, h * 0.8, 0.26, letters, Math.Min(w.seg, 9.0) - 0.8, 0.06);
                    continue;
                }
                if (w.@out.Dot(front) > 0.9 || (int)_mcf.Glass[w.q] != Facade.None || w.@out.Dot(front) < -0.5) continue;
                // A blank wall at the side: the name once more, and a banner or two.
                var key = (RoundI(w.@out.x), RoundI(w.@out.y));
                if (signs.Contains(key) || w.seg < 5.0) continue;
                signs.Add(key);
                if (!_mcf.Tall) DealerArt.Word(this, Dealer.SIGNS[_who], 0.0, by - h * 0.4, h * 0.8, 0.26, letters, w.seg - 1.2, 0.06);
                Detail(true);
                var n = Clamp((int)(w.seg / 5.0), 1, 3);
                for (int q = 0; q < n; q++)
                {
                    var x = Lerp(-x1, x1, (q + 0.5) / n);
                    if (mine.All((d) => Math.Abs(Along(w.mid, w.@out, (V2)d.C) - x) > d.Wide * 0.5 + 1.5)) Banner(x, Math.Min(_band.x - 0.35, 3.3), 2.3, 1.45, q);
                }
                Detail(false);
            }
        }
        /// Vinyl on a wall, its upper edge at y. One corner has come off.
        protected virtual void Banner(double x, double y, double w, double h, int n)
        {
            var k = _mcf.Seed / 7 + n;
            var c = (Col)new[] { DealerArt.First(_who, K.CLOTH), new Col(0.96, 0.95, 0.90, K.CLOTH / 255.0), new Col(0.98, 0.84, 0.14, K.CLOTH / 255.0) }[k % 3];
            Inside(new Xf(new Basis(V3.Back, k % 2 == 0 ? 0.05 : -0.04), new V3(x, y - h, 0.0)), () => {
                Box(-w * 0.5, w * 0.5, 0.0, h, 0.02, 0.05, c, ALL & ~BACK);
                DealerArt.Lines(this, Dealer.POSTERS[k % Dealer.POSTERS.Size()], 0.0, 0.08, h - 0.08, 0.053, k % 3 == 0 ? DealerArt.Ink(_who) : new Col(0.76, 0.08, 0.08, K.PAINT / 255.0), w - 0.24);
                foreach (double s in new double[] { -1.0, 1.0 }) Rod(new V3(s * w * 0.48, h - 0.03, 0.03), new V3(s * w * 0.52, h + 0.10, 0.0), 0.006, SOOT, 3);
            });
        }
        protected override void OverDoor(Door d)
        {
            V2 @out = -((V2)d.In);
            switch ((string)d.Use)
            {
                case "bay": case "show":
                {
                    double half = d.Wide * 0.5;
                    if (d.Use == "bay")
                    {
                        foreach (double s in new double[] { -1.0, 1.0 })
                        {
                            V2 p = ((V2)d.C) + ((V2)d.E) * s * (half + 0.33) + @out * 0.42;
                            Face(p, _land.Data.HeightAt(p.x, p.y), @out);
                            Turned(0.0, 0.0, new[] { new V2(0.075, -0.3), new V2(0.075, 1.02), new V2(0.05, 1.08), new V2(0.0, 1.10) }, 9, new Col(0.90, 0.70, 0.08, K.PAINT / 255.0));
                            Bump(-0.07, 0.07, 0.0, 1.05, -0.07, 0.07);
                        }
                    }
                    Face(((V2)d.C), _floor, @out);
                    var frame = d.Use == "bay" ? new Col(0.32, 0.33, 0.34, K.STEEL / 255.0) : DealerArt.First(_who, K.STEEL);
                    foreach (double s in new double[] { -1.0, 1.0 })
                    {
                        Box(Math.Min(s * half, s * (half + 0.10)), Math.Max(s * half, s * (half + 0.10)), 0.0, d.High + 0.10, -0.02, 0.05, frame, ALL & ~BACK);
                    }
                    Box(-half, half, d.High, d.High + 0.10, -0.02, 0.05, frame, ALL & ~BACK);
                    break;
                }
                case "back":
                {
                    Face(((V2)d.C), _floor, @out);
                    Detail(true);
                    Soft(-0.10, 0.10, 2.30, 2.44, 0.0, 0.16, 0.02, DARK_STEEL);
                    Detail(false);
                    break;
                }
                default:
                {
                    Face(((V2)d.C), _floor, @out);
                    Detail(true);
                    DealerArt.Lines(this, "PUSH|YOUR LUCK", 1.05, 1.30, 1.55, 0.05, DealerArt.Extra(_who), 0.42);
                    Detail(false);
                    break;
                }
            }
        }
        // ------------------------------------------------------------ before the building
        protected virtual bool SpotFree(V2 p, double r, BuildingGrid occ, BuildingPlan plan)
        {
            if (!new Michigan.Box(2, 2, (float)(TileData.Size - 4), (float)(TileData.Size - 4)).HasPoint(p) || OnRoad(_land, p, 0.7)) return false;
            foreach (V2 o in new[] { V2.Zero, new V2(r, 0), new V2(-r, 0), new V2(0, r), new V2(0, -r) })
            {
                if (occ.InsideOther(p + o, -1)) return false;
            }
            foreach (Door d in plan.Doors())
            {
                V2 o = p - ((V2)d.C);
                if (o.Dot(((V2)d.In)) < 0.5 && o.Dot(((V2)d.In)) > -12.0 && Math.Abs(o.Dot(((V2)d.In).Orthogonal())) < d.Wide * 0.5 + r + 0.4) return false;
            }
            return _things.All((e) => p.DistanceTo(e.at) > r + e.r);
        }
        protected override void Terrace(StoreLand t, Shop mcf, List<StoreWall> walls, BuildingPlan plan, BuildingGrid occ)
        {
            V2 to = ((V2)mcf.To);
            var side = RightOf(to);
            var ring = RingOf(t, mcf.Index);
            var ext = new Extent(ring, to);
            double front = ext.Front;
            double lo = ext.Left;
            double hi = ext.Right;
            var used = _who >= Dealer.MAKES;
            // A man of cloth, near the front.
            if (used || mcf.Seed / 3 % 3 == 0)
            {
                foreach (double x in new double[] { 0.10, 0.90, 0.25, 0.75 })
                {
                    var p = to * (front + 2.6) + side * Lerp(lo, hi, x);
                    if (SpotFree(p, 0.9, occ, plan))
                    {
                        Face(p, Low(t, p, 0.5), to);
                        DealerArt.TubeMan(this, 5.2 + (double)(mcf.Seed % 5) * 0.3, mcf.Seed % 2 == 0 && _who != Dealer.CHEVROLAME ? DealerArt.First(_who, K.CLOTH) : new Col(0.92, 0.30, 0.10, K.CLOTH / 255.0), (int)(mcf.Seed / 9));
                        Bump(-0.32, 0.32, 0.0, 1.2, -0.30, 0.30);
                        Note(p, 0.9);
                        break;
                    }
                }
            }
            // What it costs.
            var signs = 0;
            foreach (double x in new double[] { 0.5, 0.35, 0.65, 0.2, 0.8 })
            {
                var p = to * (front + 2.0) + side * (Lerp(lo, hi, x) + rng.RandfRange(-0.6, 0.6));
                if (signs < (used ? 2 : 1) && SpotFree(p, 0.7, occ, plan))
                {
                    Face(p, Low(t, p, 0.4), to);
                    Detail(true);
                    Inside(new Xf(Basis.Identity, new V3(-0.40, 0, -0.27)), () => DealerArt.PriceSign(this, _who, 0.80, 1.5, 0.54, (int)(mcf.Seed % 50) + signs));
                    Detail(false);
                    Bump(-0.36, 0.36, 0.0, 1.4, -0.2, 0.2);
                    Note(p, 0.7);
                    signs += 1;
                }
            }
            // Lamps before it, with pennants from one to the next and to the roof.
            var tops = new List<V3?>();
            double door = ((V2)((V2)plan.Main.C)).Dot(side);
            var mid = (lo + hi) * 0.5;
            if (Math.Abs(mid - door) < 7.0) mid = door + (mid > door ? 7.0 : -7.0);   // not before the sign over the door
            foreach (double x in (hi - lo < 34.0 ? new[] { lo - 2.0, hi + 2.0 } : new[] { lo - 2.0, mid, hi + 2.0 }))
            {
                var found = false;
                foreach (double far in new double[] { POLES, POLES - 3.0, POLES - 6.0, POLES + 3.0 })
                {
                    foreach (double off in new double[] { 0.0, 1.5, -1.5 })
                    {
                        var p = to * (front + far) + side * (x + off);
                        if (!found && SpotFree(p, 0.5, occ, plan))
                        {
                            var y = Low(t, p, 0.4);
                            Face(p, y, to);
                            Box(-0.22, 0.22, -0.4, 0.55, -0.22, 0.22, new Col(0.66, 0.65, 0.62, K.TERRAZZO / 255.0), SIDES | TOP);
                            Box(-0.07, 0.07, 0.55, 6.4, -0.07, 0.07, METAL, SIDES | TOP);
                            Soft(-0.75, 0.75, 6.36, 6.52, -0.17, 0.17, 0.03, METAL);
                            foreach (double s in new double[] { -1.0, 1.0 }) Flat(s * 0.5 - 0.2, s * 0.5 + 0.2, -0.12, 0.12, 6.355, new Col(0.92, 0.92, 0.86, K.PLASTIC / 255.0));
                            Bump(-0.22, 0.22, 0.0, 3.0, -0.22, 0.22);
                            Note(p, 0.5);
                            tops.Add(new V3(p.x, y + 5.6, p.y));
                            found = true;
                        }
                    }
                }
                if (!found) tops.Add(null);
            }
            at = Xf.Identity;
            for (int q = 0; q < tops.Size(); q++)
            {
                if (tops[q] == null) continue;
                double x = tops.Size() == 2 ? new[] { lo, hi }[q] : new[] { lo, (lo + hi) * 0.5, hi }[q];
                var corner = to * front + side * Clamp(x, lo + 0.3, hi - 0.3);
                // (Only to a corner that is there.)
                if (Within(corner - to * 0.6, ring)) Pennants(new V3(corner.x, _floor + _band.y, corner.y) + new V3(to.x, 0, to.y) * 0.2, tops[q].Value, q);
                if (q + 1 < tops.Size() && tops[q + 1] != null && tops[q].Value.DistanceTo(tops[q + 1].Value) < 42.0) Pennants(tops[q].Value, tops[q + 1].Value, q + 1);
            }
        }
        /// A string of little flags from a to b.
        protected virtual void Pennants(V3 a, V3 b, int first)
        {
            var l = a.DistanceTo(b);
            var n = Math.Max(3, (int)(l / 0.55));
            var sag = Clamp(l * 0.045, 0.2, 1.1);
            Func<double, V3> way = f => a.Lerp(b, f) - new V3(0, Math.Sin(Math.PI * f) * sag, 0);
            var parts = 8;
            for (int q = 0; q < parts; q++) Rod(way((double)q / parts), way((double)(q + 1) / parts), 0.012, CANDY_WHITE, 3);
            var e = new V3(b.x - a.x, 0, b.z - a.z).Normalized();
            var nrm = new V3(e.z, 0, -e.x);
            for (int q = 0; q < n; q++)
            {
                if (HashOf(q, first, _mcf.Seed) % 11 == 0) continue;   // torn off
                V3 p = way((q + 0.5) / n);
                var tip = p - new V3(0, 0.34, 0) + nrm * (q % 3 == 0 ? 0.05 : -0.03);
                Col c = PENNANTS[(q + first) % PENNANTS.Size()];
                var p0 = p - e * 0.13;
                var p1 = p + e * 0.13;
                Quad(p0, p1, tip, tip, nrm, c, V2.Zero, V2.Zero, V2.Zero, V2.Zero);
                Quad(p1, p0, tip, tip, -nrm, c, V2.Zero, V2.Zero, V2.Zero, V2.Zero);
            }
        }
        // ------------------------------------------------------------ on the roof
        protected override void RoofThings(V2[] ring, Shop mcf)
        {
            V2 to = ((V2)mcf.To);
            var ext = new Extent(ring, to);
            var side = RightOf(to);
            double high = mcf.High;
            double length = ext.Front - ext.Back;
            double width = ext.Right - ext.Left;
            var units = mcf.Lay.Small ? 1 : 4;
            for (int q = 0; q < units; q++)
            {
                var p = to * Lerp(ext.Back, ext.Front, new[] { 0.24, 0.30, 0.48, 0.22 }[q]) + side * Lerp(ext.Left, ext.Right, new[] { 0.30, 0.72, 0.36, 0.52 }[q]);
                if (!new[] { V2.Zero, new V2(1.1, 0), new V2(-1.1, 0), new V2(0, 1.1), new V2(0, -1.1) }.All((o) => Within(p + o, ring))) continue;
                Face(p, _floor + high, to);
                if (q % 2 == 0 && !mcf.Lay.Small)
                {
                    Soft(-0.95, 0.95, 0.05, 0.95, -0.65, 0.65, 0.03, new Col(0.70, 0.70, 0.68, K.STEEL / 255.0));
                    Turned(0.35, 0.0, new[] { new V2(0.42, 0.95), new V2(0.42, 1.03), new V2(0.0, 1.03) }, 14, DARK_STEEL);
                }
                else
                {
                    Turned(0.0, 0.0, new[] { new V2(0.24, 0.0), new V2(0.24, 0.45), new V2(0.34, 0.55), new V2(0.34, 0.72), new V2(0.0, 0.84) }, 12, new Col(0.62, 0.65, 0.67, K.GALVANIZED / 255.0));
                }
            }
            if (_who < Dealer.MAKES && mcf.Seed / 19 % 2 == 1) return;
            // He can be seen from far away.
            var tall = Clamp(Math.Min(length, width) * 0.36, 2.4, 4.8);
            var r = tall * 0.36;
            foreach (double x in (mcf.Seed % 2 == 0 ? new[] { 0.82, 0.18, 0.5, 0.35 } : new[] { 0.18, 0.82, 0.5, 0.65 }))
            {
                var p = to * (ext.Front - r - 1.0) + side * Lerp(ext.Left, ext.Right, x);
                if (new[] { V2.Zero, new V2(r, r), new V2(-r, r), new V2(r, -r), new V2(-r, -r) }.All((o) => Within(p + o, ring)))
                {
                    Face(p, _floor + high, to);
                    Box(-r, r, 0.0, 0.55, -r, r, DealerArt.First(_who, K.STEEL), SIDES | TOP);
                    Inside(new Xf(Basis.Identity, new V3(0, 0.55, 0)), () => DealerArt.Mascot(this, _who, 0.0, 0.0, tall));
                    Bump(-r * 0.8, r * 0.8, 0.0, tall, -r * 0.7, r * 0.7);
                    return;
                }
            }
        }
        // ------------------------------------------------------------ the sign by the road
        protected virtual void Twice(Action what)
        {
            foreach (double turn in new double[] { 0.0, Math.PI }) Inside(new Xf(new Basis(V3.Up, turn), V3.Zero), what);
        }
        protected override void Roadside(StoreLand t, Shop mcf, BuildingGrid occ)
        {
            Begin(mcf);
            V2 p = ((V2)mcf.Sign.At);
            if (occ.InsideOther(p, -1)) return;
            bool high = mcf.Sign.Tall;
            Face(p, Low(t, p, 0.6), ((V2)mcf.Sign.Dir));
            var k = high ? 2.3 : 1.0;
            var mainC = DealerArt.First(_who, K.ENAMEL);
            var ink = DealerArt.Ink(_who);
            string text = Dealer.SIGNS[_who];
            string under = Dealer.UNDER[_who];
            var d = 0.20 * k;
            var foot = high ? 14.5 : 2.7;
            if (_who < Dealer.MAKES && !high)
            {
                // A slab, with the badge at its head.
                var w = 2.7;
                Box(-w * 0.5 - 0.15, w * 0.5 + 0.15, -0.6, 0.35, -0.5, 0.5, new Col(0.62, 0.61, 0.58, K.TERRAZZO / 255.0), SIDES | TOP);
                Box(-w * 0.5, w * 0.5, 0.35, 6.9, -d, d, mainC);
                foreach (double s in new double[] { -1.0, 1.0 }) Box(s * w * 0.5 - 0.05, s * w * 0.5 + 0.05, 0.35, 6.98, -d - 0.03, d + 0.03, METAL);
                Bump(-w * 0.5, w * 0.5, 0.0, 6.0, -d, d);
                Twice(() => {
                    DealerArt.Emblem(this, _who, 0.0, 5.55, 1.05, d, 0.09);
                    DealerArt.Word(this, text, 0.0, 3.62, 0.62, d + 0.05, ink, w - 0.35, 0.05);
                    if (under != "") DealerArt.Word(this, under, 0.0, 3.36, 0.20, d + 0.03, ink, w - 0.4);
                    Box(-w * 0.5 + 0.15, w * 0.5 - 0.15, 1.05, 3.05, d, d + 0.03, CANDY_WHITE, ALL & ~BACK);
                    DealerArt.Lines(this, Dealer.POSTERS[mcf.Seed / 23 % Dealer.POSTERS.Size()], 0.0, 1.15, 2.95, d + 0.034, SOOT, w - 0.5);
                });
                return;
            }
            var w2 = 4.3 * k;
            if (high)
            {
                Turned(0.0, 0.0, new[] { new V2(0.55, -0.6), new V2(0.55, 0.3), new V2(0.42, 0.32), new V2(0.30, foot + 0.5) }, 14, METAL);
                Bump(-0.4, 0.4, 0.0, foot, -0.4, 0.4);
            }
            else
            {
                foreach (double s in new double[] { -1.0, 1.0 })
                {
                    Box(s * w2 * 0.36 - 0.10, s * w2 * 0.36 + 0.10, -0.6, foot + 1.2, -0.10, 0.10, DARK_STEEL, SIDES);
                    Bump(s * w2 * 0.36 - 0.12, s * w2 * 0.36 + 0.12, 0.0, foot, -0.12, 0.12);
                }
            }
            var y = foot;
            if (!high)
            {
                // Letters somebody puts up by hand.
                _loose.from = main.Tris;
                Box(-w2 * 0.42, w2 * 0.42, y - 0.95, y - 0.05, -d * 0.6, d * 0.6, CANDY_WHITE);
                Twice(() => DealerArt.Lines(this, Dealer.POSTERS[mcf.Seed / 23 % Dealer.POSTERS.Size()], 0.0, y - 0.92, y - 0.08, d * 0.6 + 0.004, SOOT, w2 * 0.78));
                _loose.to = main.Tris;
            }
            var h = w2 * (under == "" ? 0.24 : 0.32);
            Soft(-w2 * 0.5, w2 * 0.5, y, y + h, -d, d, 0.05, mainC);
            Twice(() => {
                DealerArt.Word(this, text, 0.0, y + h * (under == "" ? 0.24 : 0.42), h * (under == "" ? 0.56 : 0.44), d + 0.05 * k, ink, w2 - 0.4 * k, 0.05 * k);
                if (under != "") DealerArt.Word(this, under, 0.0, y + h * 0.12, h * 0.22, d + 0.03 * k, DealerArt.Extra(_who), w2 - 0.6 * k, 0.03 * k);
            });
            var r = w2 * 0.235;
            Twice(() => DealerArt.Emblem(this, _who, 0.0, y + h + r * 1.12, r, 0.0, d * 1.1));
            Bump(-w2 * 0.5, w2 * 0.5, y, y + h + r * 2.0, -d, d);
        }
    }
}
