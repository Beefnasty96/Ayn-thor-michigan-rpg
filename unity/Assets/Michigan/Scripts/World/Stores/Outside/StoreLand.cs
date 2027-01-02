using System;
using System.Collections.Generic;

namespace Michigan
{
    /// A tile with its buildings as they will be, for what stands at and around the stores of the chains.
    public sealed class StoreLand
    {
        public TileData Data; public TileMap Map; public BuildingPlan[] Plans; public Facade[] Looks; public BuildingGrid Grid; public Stores Stores;
        public Func<RoadSign, bool> Free;                              // finds a sign a place off the road; null: as in the Godot game
        public HashSet<Door> Stoops = new HashSet<Door>();             // the doors that have steps of their own
    }

    static class OutsideWords
    {
        public static readonly V2 Inf = new V2(double.PositiveInfinity, double.PositiveInfinity);
        public static bool All<T>(this IReadOnlyList<T> l, Func<T, bool> what) { foreach (var x in l) if (!what(x)) return false; return true; }
        public static T Reduce<T>(this List<T> l, Func<T, T, T> of) { var x = l[0]; for (int k = 1; k < l.Count; k++) x = of(x, l[k]); return x; }
        public static V2[] Then(this V2[] a, V2[] b) { var o = new V2[a.Length + b.Length]; a.CopyTo(o, 0); b.CopyTo(o, a.Length); return o; }
        public static V2 Orthogonal(this V2 v) => new V2(v.Y, -v.X);
        public static bool HasPoint(this Box b, V2 p) => b.Has(p);
    }

    /// A wall of a store: q its number, from a to b, the way it faces, and whether nothing stands against it.
    public sealed class StoreWall { public int q; public V2 a, b, @out, mid; public double seg; public bool free; }

    /// What was drawn for a store: Near, Fine: small things, Tall: signs that are seen from afar; and what is solid of it, from Signs on that of its sign.
    public sealed class StoreParts
    {
        public enum From { Food, Weed, Guns, Cars, Mart, Lots, Sign, Canopy, Garage }
        public From Kind; public int Index; public float NearSeen, FineSeen;
        public const float TallSeen = 2500;
        public FurnitureKit.Buf Near, Fine, Tall; public List<V3> Solid; public int Signs;
        /// sign: what is in tall stands by the road. Its posts and boards are solid as they are drawn: you can walk between the posts and below the board. (In the
        /// Godot game one block filled all of it, down to the ground.)
        public StoreParts(FurnitureKit near, FurnitureKit tall, bool sign = true)
        {
            Near = near?.main; Fine = (near ?? tall).fine; Tall = tall?.main; Solid = near?.solid ?? new List<V3>(); Signs = Solid.Count;
            if (tall != null && !sign) Solid.AddRange(tall.solid);
            if (tall != null && sign) 
            {
                var b = tall.main; var (from, to) = tall is McFatExterior m ? m._loose : default; Solid.Capacity = Math.Max(Solid.Capacity, Signs + b.Tris);
                for (int k = 0; k < b.Tris; k++) if (k < from || k >= to) Solid.Add(b.V[b.Idx[k]]);
            }
        }
        public bool Empty => (Near?.Tris ?? 0) + Fine.Tris + (Tall?.Tris ?? 0) == 0;

        static readonly (float near, float fine)[] seen = { (900, 90), (900, 90), (1200, 90), (1200, 90), (1500, 220), (1500, 220), (1500, 220), (1500, 220), (700, 80) };

        /// Everything at the stores of a tile, store by store. chain: the canopies of the Speedballs there. After the plans of the buildings and their steps.
        public static List<StoreParts> Of(StoreLand t, List<Canopy> chain)
        {
            var o = new List<StoreParts>();
            void Add(From kind, int index, StoreParts p) { if (p == null || p.Empty) return; p.Kind = kind; p.Index = index; (p.NearSeen, p.FineSeen) = seen[(int)kind]; o.Add(p); }
            if (!t.Data.OpenWater)
                for (int k = 0; k < t.Map.Buildings.Count; k++)
                {
                    var b = t.Map.Buildings[k];
                    if (b.Shop?.Sign != null && t.Free != null && !t.Free(b.Shop.Sign)) b.Shop.Sign = null;
                    if (b.Shop != null)
                    {
                        var one = new List<Shop> { b.Shop };
                        if (b.Shop.Kind == WeedShop.KIND) Add(From.Weed, k, WeedExterior.Build(t, one)); else if (b.Shop.Kind == GunPawn.KIND) Add(From.Guns, k, GunPawnExterior.Build(t, one));
                        else if (b.Shop.Kind == Dealer.KIND) Add(From.Cars, k, DealerExterior.Build(t, one)); else Add(From.Food, k, McFatExterior.Build(t, one));
                    }
                    if (b.Mart != null && t.Plans[k] != null) Add(From.Mart, k, AllMartExterior.Front(t, b.Mart));
                    if (b.Garage != null) Add(From.Garage, k, VulvaleanExterior.Build(t, new List<Garage> { b.Garage }));
                }
            if (!t.Data.OpenWater) Add(From.Lots, 0, AllMartExterior.Spaces(t));
            int n = 0; if (!t.Data.OpenWater) foreach (var s in t.Stores.SignsOn(t.Data)) if (t.Free == null || t.Free(s.Sign)) Add(From.Sign, n++, AllMartExterior.BigSign(t, s));
            n = 0; foreach (var c in chain) Add(From.Canopy, n++, AllMartExterior.Roof(t, c));
            return o;
        }
    }
}
