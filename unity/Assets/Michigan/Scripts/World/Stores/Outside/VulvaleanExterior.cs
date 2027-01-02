// Made from vulvalean_exterior.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using Extent = Michigan.Stores.Extent;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class VulvaleanExterior : McFatExterior
    {
        /// The outside of the Vulvaleans and Family Steal Mechanics on a tile: the band over the bays with the name on
        /// it, the sign by the road, posts beside the doors, tires, drums and cars that wait. Drawn in the tile's
        /// coordinates like McFatExterior. Safe on worker threads.
        public static readonly Col CONCRETE = new Col(0.62, 0.61, 0.58, K.TERRAZZO / 255.0);
        public Garage _vv = default;
        public GarageLay _lay;
        public BuildingGrid _occ; V2 _signAt = OutsideWords.Inf;
        public readonly List<(V2 at, V2 way, bool bent)> _waiting = new List<(V2, V2, bool)>();   // cars before the doors: [{"at", "way", "bent"}, ...]
        /// The mechanics of a tile.
        public static StoreParts Build(StoreLand t, List<Garage> garages)
        {
            if (garages.Count == 0) return null;
            VulvaleanExterior near = new VulvaleanExterior { _land = t, _occ = t.Grid }, tall = new VulvaleanExterior { _land = t, _occ = t.Grid };
            foreach (var vv in garages)
            {
                var plan = t.Plans[vv.Index]; if (plan == null) continue;
                foreach (var u in plan.Units) if (u.Kind == "mechanic") vv.Lay = u.Lay;
                if (vv.Lay == null) continue;
                foreach (var o in new[] { near, tall }) { o.rng.Seed = vv.Seed; o.Begin(vv, plan); }
                near.Front(plan); tall.RoadSign(); near._signAt = tall._signAt; near.Yard(plan);
            }
            near.at = Xf.Identity; return new StoreParts(near, tall);
        }
        protected virtual void Begin(Garage vv, BuildingPlan plan)
        {
            _vv = vv;
            _lay = vv.Lay;
            _floor = plan.Main.Floor;
            _l = new FurnitureLook { theme = 0, shop = vv.Brand };
            shop = vv.Brand;
        }
        /// Draw on the front wall from here on: x from the middle of q0..q1 to the right as you look at it.
        protected virtual void OnFront(double q0, double q1)
        {
            Face((V2)_lay.Point(0.0, (q0 + q1) * 0.5), _floor, -_lay.Into);
        }
        /// Is the lobby at the left as you look at the front?
        protected virtual bool LobbyLeft()
        {
            return RightOf(-_lay.Into).Dot(_lay.Along) < 0.0;
        }
        // ------------------------------------------------------------ the front
        protected virtual void Front(BuildingPlan plan)
        {
            var b = _land.Map.Buildings[_vv.Index];
            double @long = _lay.Long;
            var top = (b.Gable != null ? b.Eaves : b.Top) - _floor;
            var door = 0.0;
            foreach (Door d in plan.Doors())
            {
                if (d.Use == "bay")
                {
                    door = Math.Max(door, d.High);
                    BesideDoor(d);
                }
                else if (d.Use == "back")
                {
                    Face(((V2)d.C), _floor, -((V2)d.In));
                    Detail(true);
                    Soft(-0.10, 0.10, 2.30, 2.44, 0.0, 0.16, 0.02, DARK_STEEL);
                    Detail(false);
                }
            }
            // A band from over the doors to over the edge of the roof.
            var y0 = Math.Max(door, 2.65) + 0.30;
            var y1 = Clamp(top + 0.25, y0 + 1.0, y0 + (!_vv.Tall ? 1.75 : 1.4));
            var @out = 0.14;
            OnFront(0.0, @long);
            var half = @long * 0.5;
            var band = shop == 0 || _vv.Seed % 3 != 0 ? C("main") : C("light");
            Box(-half - 0.02, half + 0.02, y0, y1, -0.05, @out, band, ALL & ~BACK);
            Box(-half - 0.02, half + 0.02, y1, y1 + 0.07, -0.22, @out + 0.04, new Col(0.80, 0.80, 0.78, K.STEEL / 255.0), ALL);
            Box(-half - 0.03, half + 0.03, y0 + 0.05, y0 + 0.17, @out, @out + 0.02, C("second"), ALL & ~BACK);
            if (y1 > top) Box(-half, half, top - 0.1, y1, -0.20, -0.05, new Col(0.55, 0.55, 0.53, K.PAINT / 255.0), BACK | LEFT | RIGHT);
            // The name, what they do, and the drop or the family: from the lobby's end.
            var room = y1 - y0 - 0.26;
            var middle = (y0 + 0.17 + y1) * 0.5;
            var left = LobbyLeft() ? -1.0 : 1.0;
            var h = Math.Min(room, 1.35);
            var nameW = Math.Min(h * 5.0, (@long - 0.5) * (@long > 9.5 ? 0.62 : 1.0));
            h = nameW * 0.2;
            var face = @long > 7.0 + nameW * 0.2;
            var pad = face ? h * 1.05 : 0.0;
            var x = left * (half - 0.3 - nameW * 0.5 - pad);
            if (@long <= 9.5) x = left * -pad * 0.5;
            LitBox(x, middle, nameW, h, @out);
            BrandSign(x - nameW * 0.5, x + nameW * 0.5, middle - h * 0.5, middle + h * 0.5, @out + 0.115);
            if (face)
            {
                var fx = x + left * (nameW * 0.5 + pad * 0.5 + 0.03);
                LitBox(fx, middle, h, h, @out);
                Emblem(fx - h * 0.5, fx + h * 0.5, middle - h * 0.5, middle + h * 0.5, @out + 0.115);
            }
            var rest = @long - nameW - pad - 1.1;
            if (rest > 2.0)
            {
                var w = Clamp(rest * 0.8, 1.9, Math.Min(4.8, room * 4.0));
                var wx = -left * (half - 0.45 - rest * 0.5);
                LitBox(wx, middle, w, w * 0.25, @out);
                Strip(wx - w * 0.5, wx + w * 0.5, middle - w * 0.125, middle + w * 0.125, @out + 0.115, shop == 0 ? K.VV_OUT : K.FS_OUT, _vv.Type);
            }
            // A poster between the lobby and the first bay, and one at the far end.
            Detail(true);
            foreach (double q in (_lay.Lobby > 0.0 ? new[] { _lay.Lobby, @long - 0.02 } : new double[0]))
            {
                var pier = 0.62;
                var bay = _lay.Bays[0];
                var free = (bay.q1 - bay.q0 - Vulvalean.DOOR_WIDE) * 0.5;
                if (free < 0.5 || q > @long - 0.5) continue;
                OnFront(q + 0.05, q + 0.05 + Math.Min(pier, free - 0.05));
                var pw = Math.Min(pier, free - 0.05) * 0.5;
                Box(-pw, pw, 1.15, 1.15 + pw * 2.0, 0.0, 0.03, BLACK, ALL & ~BACK);
                Quarter(-pw + 0.02, pw - 0.02, 1.17, 1.13 + pw * 2.0, 0.032, K.VV_POSTERS, shop * 2 + rng.Below(2));
            }
            Detail(false);
            if (!_vv.Share && !_vv.Tall) Cap(b, top);
        }
        protected virtual void LitBox(double x, double y, double w, double h, double z)
        {
            Box(x - w * 0.5 - 0.03, x + w * 0.5 + 0.03, y - h * 0.5 - 0.03, y + h * 0.5 + 0.03, z, z + 0.11, DARK_STEEL, ALL & ~BACK);
        }
        /// An edge of sheet metal round the roof.
        protected virtual void Cap(Building b, double top)
        {
            var ring = RingOf(b);
            var area = AreaOf(ring);
            var walls = new List<StoreWall>();
            for (int q = 0; q < ring.Size(); q++)
            {
                var p0 = ring[q];
                var p1 = ring[(q + 1) % ring.Size()];
                var seg = p0.DistanceTo(p1);
                if (seg < 0.05) continue;
                var e = (p1 - p0) / seg;
                var @out = area > 0.0 ? new V2(e.y, -e.x) : new V2(-e.y, e.x);
                walls.Add(new StoreWall { q = q, a = p0, b = p1, seg = seg, @out = @out, free = !_occ.InsideOther((p0 + p1) * 0.5 + @out, _vv.Index) && @out.Dot(_lay.Into) > -0.9 });
            }
            Col c = shop == 0 ? C("main") : new[] { C("second"), new Col(0.45, 0.40, 0.34, K.STEEL / 255.0) }[_vv.Seed / 5 % 2];
            Sweep(ring, area, walls, new[] { new V2(0.0, top - 0.16), new V2(0.05, top - 0.16), new V2(0.05, top + 0.12), new V2(-0.18, top + 0.12), new V2(-0.18, top) }, c);
        }
        /// Yellow posts and a lamp at a door for cars.
        protected virtual void BesideDoor(Door d)
        {
            V2 @out = -((V2)d.In);
            double half = d.Wide * 0.5;
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                V2 p = ((V2)d.C) + ((V2)d.E) * s * (half + 0.33) + @out * 0.42;
                var y = _land.Data.HeightAt(p.x, p.y);
                Face(p, y, @out);
                Turned(0.0, 0.0, new[] { new V2(0.075, -0.3), new V2(0.075, 1.02), new V2(0.05, 1.08), new V2(0.0, 1.10) }, 9, new Col(0.90, 0.70, 0.08, K.PAINT / 255.0));
                Bump(-0.07, 0.07, 0.0, 1.05, -0.07, 0.07);
            }
            Face(((V2)d.C), _floor, @out);
            // A frame round the opening.
            var frame = new Col(0.32, 0.33, 0.34, K.STEEL / 255.0);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Box(Math.Min(s * half, s * (half + 0.09)), Math.Max(s * half, s * (half + 0.09)), 0.0, d.High + 0.09, -0.02, 0.035, frame, ALL & ~BACK);
            }
            Box(-half, half, d.High, d.High + 0.09, -0.02, 0.035, frame, ALL & ~BACK);
            Detail(true);
            Soft(-0.16, 0.16, d.High + 0.12, d.High + 0.24, 0.0, 0.26, 0.02, DARK_STEEL);
            Detail(false);
        }
        // ------------------------------------------------------------ around it
        protected virtual bool IsFree(V2 p, double r, double road = 0.6)
        {
            if (!new Michigan.Box(3, 3, (float)(TileData.Size - 6), (float)(TileData.Size - 6)).HasPoint(p)) return false;
            foreach (V2 o in new[] { V2.Zero, new V2(r, 0), new V2(-r, 0), new V2(0, r), new V2(0, -r), new V2(r, r) * 0.7, new V2(-r, r) * 0.7, new V2(r, -r) * 0.7, new V2(-r, -r) * 0.7 })
            {
                if (_occ.InsideOther(p + o, -1)) return false;
            }
            return !OnRoad(_land, p, road);
        }
        /// Cars that wait for their turn, and what didn't fit inside.
        protected virtual void Yard(BuildingPlan plan)
        {
            V2 into = _lay.Into;
            V2 along = _lay.Along;
            var doors = plan.Doors();
            // Some way before the front, beside the way into the bays.
            var spots = new List<V2>();
            var x = 1.4;
            while (x < (double)_lay.Long - 1.0)
            {
                foreach (double far in new double[] { 8.5, 11.5 }) spots.Add((V2)_lay.Point(-far, x));
                x += 3.0;
            }
            var cars = 0;
            var most = !_vv.Share ? Clamp((int)((double)_lay.Long / 7.0), 1, 4) : 1;
            while (!spots.IsEmpty() && cars < most)
            {
                V2 p = spots.PopAt(rng.Below(spots.Size()));
                if (rng.Randf() < 0.75 && IsFree(p, 2.6, 1.6) && p.DistanceTo(_signAt) > 3.6 && FlatEnough(p, into, 2.2))
                {
                    var bent = _vv.Type == Vulvalean.BODY && rng.Randf() < 0.6;
                    Park(p, rng.Randf() < 0.7 ? into : -into, bent);
                    cars += 1;
                    // The one behind it would stand in it.
                    spots = spots.Filter((q) => q.DistanceTo(p) > 5.0 || Math.Abs((q - p).Dot(into)) < 1.0 && q.DistanceTo(p) > 2.8);
                }
            }
            // Beside the building, off the way.
            var things = new List<string> { "v_tirestack", "v_tirestack", "v_trash", "v_drum", "v_tirestack" };
            if (shop == 1) things.AddRange(new[] { "v_blocks", "v_exhausts", "v_drums", "v_converters", "v_tirestack", "v_bumpers" });
            if (_vv.Type == Vulvalean.TIRES) things.AddRange(new[] { "v_tireshow", "v_tireshow", "v_tirerack", "v_tirestack" });
            if (_vv.Share) things = things.GetRange(0, 2);
            var piers = new List<double>();
            for (int k = 0; k < _lay.Bays.Size(); k++) piers.Add(_lay.Bays[k].q0);
            piers.Add((double)_lay.Long - 0.4);
            foreach (double q in piers)
            {
                if (rng.Randf() < (shop == 0 ? 0.35 : 0.6))
                {
                    SetDown(things[rng.Below((_vv.Type != Vulvalean.TIRES ? Math.Min(4, things.Size()) : things.Size()))], (V2)_lay.Point(-0.75, q), -into, doors);
                }
            }
            if (_vv.Share) return;
            var ring = RingOf(_land, _vv.Index);
            var area = AreaOf(ring);
            var left = 2 + rng.Below(3) + shop * 3;
            for (int q = 0; q < ring.Size(); q++)
            {
                var a = ring[q];
                var c = ring[(q + 1) % ring.Size()];
                var seg = a.DistanceTo(c);
                var e = (c - a).Normalized();
                var @out = area > 0.0 ? new V2(e.y, -e.x) : new V2(-e.y, e.x);
                if (seg < 4.0 || @out.Dot(into) < -0.5) continue;
                var s = rng.RandfRange(1.6, 3.5);
                while (s < seg - 1.6 && left > 0)
                {
                    if (SetDown(things[rng.Below(things.Size())], a + e * s + @out * 0.12, @out, doors)) left -= 1;
                    s += rng.RandfRange(3.0, 7.0);
                }
            }
        }
        protected virtual bool FlatEnough(V2 p, V2 d, double r)
        {
            var y = new[] { _land.Data.HeightAt(p.x, p.y), _land.Data.HeightAt(p.x + d.x * r, p.y + d.y * r), _land.Data.HeightAt(p.x - d.x * r, p.y - d.y * r), _land.Data.HeightAt(p.x + d.y * 0.9, p.y - d.x * 0.9), _land.Data.HeightAt(p.x - d.y * 0.9, p.y + d.x * 0.9) };
            double low = y[0], top = y[0]; foreach (double v in y) { low = Math.Min(low, v); top = Math.Max(top, v); } return top - low < 0.55;
        }
        /// Somebody left a real car here: CarSpots puts it there.
        protected virtual void Park(V2 p, V2 nose, bool bent)
        {
            _waiting.Add((p, nose.Rotated(rng.RandfRange(-0.08, 0.08)), bent));
        }
        /// One of FurnitureVulvalean's designs with its back to a wall, if nothing is in the way there.
        protected virtual bool SetDown(string id, V2 p, V2 @out, List<Door> doors)
        {
            var d = FurnitureCatalog.Find(id);
            var size = FurnitureCatalog.Size(rng, d);
            var c = p + @out * size.z * 0.5;
            foreach (Door door in doors)
            {
                V2 o = c - ((V2)door.C);
                if (o.Dot(((V2)door.In)) < 0.6 && Math.Abs(o.Dot(((V2)door.E))) < door.Wide * 0.5 + size.x * 0.5 + 0.35 && Math.Abs(o.Dot(((V2)door.In))) < 5.0)
                {
                    return false;
                }
            }
            var side = RightOf(@out);
            foreach (double s in new double[] { -0.5, 0.0, 0.5 })
            {
                var q = c + side * size.x * s;
                if (_occ.InsideOther(q, -1) || _occ.InsideOther(q + @out * size.z * 0.5, -1) || OnRoad(_land, q, 0.4) || !new Michigan.Box(2, 2, (float)(TileData.Size - 4), (float)(TileData.Size - 4)).HasPoint(q))
                {
                    return false;
                }
            }
            var l = FurnitureCatalog.Look(rng, d, "budget");
            l.shop = shop;
            Face(p, Low(_land, c, 0.5), @out);
            var keep = _l;
            Make(d, size, l, at * new Xf(Basis.Identity, new V3(-size.x * 0.5, 0, 0)), rng.Randi());
            _l = keep;
            return true;
        }
        // ------------------------------------------------------------ the sign by the road
        /// Beside the road before the shop, else the one beside it: across it, for drivers from both sides.
        protected virtual void RoadSign()
        {
            if (_vv.Share) return;
            double @long = _lay.Long;
            V2 into = _lay.Into;
            V2 along = _lay.Along;
            var ways = new List<V2[]>();   // [from, towards]
            foreach (double q in new double[] { 0.6, @long - 0.6, -2.0, @long + 2.0, @long * 0.5 }) ways.Add(new[] { (V2)_lay.Point(0.0, q), -into });
            foreach (double p in new double[] { -4.0, -8.0, -1.5, -12.0 })
            {
                ways.Add(new[] { (V2)_lay.Point(p, -0.5), -along });
                ways.Add(new[] { (V2)_lay.Point(p, @long + 0.5), along });
            }
            foreach (var w in ways)
            {
                var from = double.NaN;
                for (int k = 3; k < 75; k++)
                {
                    V2 p = w[0] + w[1] * k * 0.6;
                    if (_occ.InsideOther(p, -1) || !new Michigan.Box(3, 3, (float)(TileData.Size - 6), (float)(TileData.Size - 6)).HasPoint(p)) break;
                    if (OnRoad(_land, p, 0.9))
                    {
                        from = k * 0.6;
                        break;
                    }
                }
                if (double.IsNaN(from) || from < 4.8) continue;
                foreach (double back in new double[] { 0.9, 1.6, 2.4 })
                {
                    V2 p = w[0] + w[1] * (from - back);
                    if (IsFree(p, 1.5, 0.9) && !BeforeABay(p))
                    {
                        _signAt = p;
                        Face(p, Low(_land, p, 0.6), RightOf(w[1]));
                        PoleSign();
                        return;
                    }
                }
            }
        }
        /// Would it stand right in the way of the cars?
        protected virtual bool BeforeABay(V2 p)
        {
            var d = p - (V2)_lay.At;
            var far = -d.Dot(_lay.Into);
            var q = d.Dot(_lay.Along);
            return far > -1.0 && far < 7.0 && _lay.Bays.Any((b) => q > b.q0 - 0.3 && q < b.q1 + 0.3);
        }
        protected virtual void PoleSign()
        {
            var w = 3.3;
            var h = w * 0.2;
            var d = 0.17;
            int row = _vv.Type;
            if (shop == 0)
            {
                // One post, the drop on top.
                Box(-0.13, 0.13, -0.6, 3.1, -0.13, 0.13, new Col(0.78, 0.79, 0.80, K.STEEL / 255.0), SIDES);
                Box(-0.45, 0.45, -0.6, 0.35, -0.35, 0.35, CONCRETE);
                Bump(-0.3, 0.3, 0.0, 3.0, -0.3, 0.3);
                Box(-1.25, 1.25, 2.45, 3.12, -d * 0.7, d * 0.7, C("second"));
                Lines(1.20, 2.49, 3.08, d * 0.7 + 0.006, row);
                Box(-w * 0.5 - 0.06, w * 0.5 + 0.06, 3.20, 3.32 + h, -d, d, C("main"));
                Named(w * 0.5, 3.26, 3.26 + h, d + 0.006);
                Box(-0.86, 0.86, 3.40 + h, 5.12 + h, -d, d, C("light"));
                Faced(0.80, 3.46 + h, 5.06 + h, d + 0.006);
                return;
            }
            // Two posts that don't quite stand up, and boards somebody nailed to them.
            at = at * new Xf(new Basis(new V3(0, 0, 1), rng.RandfRange(-0.045, 0.045)), V3.Zero);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Box(s * 1.25 - 0.09, s * 1.25 + 0.09, -0.8, 4.9, -0.09, 0.09, RUST, SIDES | TOP);
                Bump(s * 1.25 - 0.12, s * 1.25 + 0.12, 0.0, 3.0, -0.12, 0.12);
            }
            Box(-w * 0.5 - 0.05, w * 0.5 + 0.05, 2.95, 3.06 + h, -d, d, C("main"));
            Named(w * 0.5, 3.0, 3.0 + h, d + 0.006);
            Box(-0.82, 0.82, 3.10 + h, 4.74 + h, -d * 0.8, d * 0.8, C("second"));
            Faced(0.77, 3.15 + h, 4.69 + h, d * 0.8 + 0.006);
            Inside(new Xf(new Basis(new V3(0, 0, 1), 0.05), new V3(0, 2.55, 0)), () => {
                Box(-1.15, 1.15, -0.31, 0.31, -d * 0.6, d * 0.6, C("light"));
                Lines(1.10, -0.275, 0.275, d * 0.6 + 0.006, row);
            });
        }
        protected virtual void Twice(Action what)
        {
            foreach (double turn in new double[] { 0.0, Math.PI }) Inside(new Xf(new Basis(V3.Up, turn), V3.Zero), what);
        }
        protected virtual void Named(double x, double y0, double y1, double z)
        {
            Twice(() => BrandSign(-x, x, y0, y1, z));
        }
        protected virtual void Faced(double x, double y0, double y1, double z)
        {
            Twice(() => Emblem(-x, x, y0, y1, z));
        }
        protected virtual void Lines(double x, double y0, double y1, double z, int row)
        {
            Twice(() => Strip(-x, x, y0, y1, z, shop == 0 ? K.VV_OUT : K.FS_OUT, row));
        }
    }
}
