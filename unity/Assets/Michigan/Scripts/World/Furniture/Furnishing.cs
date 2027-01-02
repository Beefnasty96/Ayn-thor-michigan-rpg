using System;
using System.Collections.Generic;
using static Michigan.Gd;

namespace Michigan
{
    /// A rectangle as Godot keeps one: floats.
    public struct R2 : IEquatable<R2>
    {
        public V2 position, size;
        public R2(V2 at, V2 by) { position = at; size = by; }
        public R2(double x, double y, double w, double h) { position = new V2(x, y); size = new V2(w, h); }
        public R2(Box b) { position = b.At; size = b.Size; }
        public readonly V2 end => position + size;
        public readonly R2 Grow(double by) { float b = (float)by, two = b * 2; R2 r = this; r.position.X -= b; r.position.Y -= b; r.size.X += two; r.size.Y += two; return r; }
        public readonly R2 GrowIndividual(double left, double top, double right, double bottom)
        {
            R2 r = this; r.position.X -= (float)left; r.position.Y -= (float)top; r.size.X += (float)left + (float)right; r.size.Y += (float)top + (float)bottom; return r;
        }
        /// The rectangle with these two corners.
        public static R2 Of(V2 a, V2 b) { var lo = new V2(Math.Min(a.X, b.X), Math.Min(a.Y, b.Y)); return new R2(lo, new V2(Math.Max(a.X, b.X), Math.Max(a.Y, b.Y)) - lo); }
        public readonly bool Intersects(R2 b) => position.X < (float)(b.position.X + b.size.X) && (float)(position.X + size.X) > b.position.X && position.Y < (float)(b.position.Y + b.size.Y) && (float)(position.Y + size.Y) > b.position.Y;
        public readonly bool Encloses(R2 b) => b.position.X >= position.X && b.position.Y >= position.Y && (float)(b.position.X + b.size.X) <= (float)(position.X + size.X) && (float)(b.position.Y + b.size.Y) <= (float)(position.Y + size.Y);
        public readonly bool HasPoint(V2 p) => p.X >= position.X && p.Y >= position.Y && p.X < (float)(position.X + size.X) && p.Y < (float)(position.Y + size.Y);
        public readonly bool HasArea() => size.X > 0 && size.Y > 0;
        public readonly double GetArea() => (float)(size.X * size.Y);
        public readonly V2 GetCenter() => position + size * 0.5;
        public readonly R2 Merge(R2 b) { R2 r; r.position = new V2(Math.Min(position.X, b.position.X), Math.Min(position.Y, b.position.Y)); V2 e = new V2(Math.Max(end.X, b.end.X), Math.Max(end.Y, b.end.Y)); r.size = e - r.position; return r; }
        public static bool operator ==(R2 a, R2 b) => a.position == b.position && a.size == b.size;
        public static bool operator !=(R2 a, R2 b) => !(a == b);
        public readonly bool Equals(R2 o) => this == o;
        public override readonly bool Equals(object o) => o is R2 r && this == r;
        public override readonly int GetHashCode() => position.GetHashCode() * 17 ^ size.GetHashCode();
        public override readonly string ToString() => $"[{position} {size}]";
    }

    /// Four numbers, or a stretch of a wall from [0] to [1].
    public struct Four { public double A, B, C, D; public Four(double a, double b, double c = 0, double d = 0) { A = a; B = b; C = c; D = d; } public readonly double this[int i] => i == 0 ? A : i == 1 ? B : i == 2 ? C : D; }

    /// A wall of a room: which side, where its face is, from where to where, and the windows in it: [from, to, sill, head].
    public sealed class Wall
    {
        public int side; public double at, t0, t1; public List<Four> windows = new List<Four>(); public bool outside, line;
        public Wall Duplicate() { var w = (Wall)MemberwiseClone(); w.windows = new List<Four>(windows); return w; }
    }

    /// One piece of furniture: what, how big, how it looks, where (in the building's frame), which way, how high, and on what other piece (or -1).
    public sealed class Placed
    {
        public Design d; public V3 s; public FurnitureLook l; public R2 at; public int side, on = -1; public double y, turn, t, bt, x, middle, d_tv; public uint seed; public bool solid, seated;
        public Wall wall, behind; public double? knee; public string place; public Wall rowWall; public double rowT; public List<R2> solids;
        public override string ToString() => $"{d.Id} {s} at {at} side {side} y {y:0.###} on {on} turn {turn:0.###}";
    }

    /// The taste of a household or a company.
    public sealed class Household
    {
        public string style, second, finish, app, bath, steel; public FurnitureLook kitchen; public double full, cell, tall; public bool kids, bins, low; public uint seed;
        public Col panel, cloth, frame; public Dictionary<string, string> same;
    }

    /// What the furnishing of a chain's rooms has to know about the store.
    public sealed class ShopBrief
    {
        /// (front: the side of the room that looks at the street. restrooms, cars, keep: in the building's frame.)
        public int brand, style, front, raised = -1; public long seed; public V2 lane; public bool share, @sealed; public readonly List<R2> restrooms = new List<R2>(), cars = new List<R2>(); public R2? keep; public GarageBrief service;
    }

    /// A room to be furnished, and what is known about it.
    public sealed class RoomJob
    {
        public RoomSurvey room; public int k; public double z; public V2 c; public uint seed, home, look;
        public string use, of, name, bedroom, spare, under; public int? apt; public bool laundry, utility; public ShopBrief mcf; public GarageBrief vv;
        /// A square of a store's sales floor: what stands there, and places on its floor for what people dropped (AllMartFloor).
        public List<Placed> pieces; public List<V2> bare;
        /// In a library: so many books at most (Librarian).
        public int books = -1;
    }

    /// Rows of places to work (OfficeFurnish).
    public sealed class Stations { public string group, screen = "", chair = "taskchair"; public double cell, deep, sides, height, trays = 0.4; public bool bins; }

    public static class GodotSort
    {
        /// Sorts as Godot's Array.sort_custom() does, which leaves equals in another order than they were.
        public static void SortCustom<T>(this List<T> list, Func<T, T, bool> less)
        {
            var a = list.ToArray();
            int n = a.Length;
            if (n == 0) return;
            int deep = 0;
            for (int k = n; k > 1; k >>= 1) deep++;
            Part(a, 0, n, deep * 2, less);
            for (int i = 1; i < n; i++)
            {
                T x = a[i]; int j = i;
                if (i < 16 && less(x, a[0])) { for (; j > 0; j--) a[j] = a[j - 1]; a[0] = x; continue; }
                while (j > 0 && less(x, a[j - 1])) { a[j] = a[j - 1]; j--; }
                a[j] = x;
            }
            for (int i = 0; i < n; i++) list[i] = a[i];
        }
        static void Part<T>(T[] a, int first, int last, int deep, Func<T, T, bool> less)
        {
            while (last - first > 16 && deep-- > 0)
            {
                T x = a[first], y = a[first + (last - first) / 2], z = a[last - 1];
                T mid = less(x, y) ? less(y, z) ? y : less(x, z) ? z : x : less(x, z) ? x : less(y, z) ? z : y;
                int f = first, l = last;
                while (true)
                {
                    while (less(a[f], mid)) f++;
                    l--;
                    while (less(mid, a[l])) l--;
                    if (f >= l) break;
                    (a[f], a[l]) = (a[l], a[f]);
                    f++;
                }
                Part(a, f, last, deep, less);
                last = f;
            }
        }
        public static List<T> Filter<T>(this List<T> l, Func<T, bool> keep) => l.FindAll(x => keep(x));
        public static bool Any<T>(this List<T> l, Func<T, bool> what) { foreach (T x in l) if (what(x)) return true; return false; }
        public static List<T> With<T>(this List<T> l, T x) => new List<T>(l) { x };
        public static List<T> Upto<T>(this List<T> l, int n) => l.GetRange(0, Math.Min(n, l.Count));
        public static List<T> Duplicate<T>(this List<T> l) => new List<T>(l);
        public static List<T> Resize<T>(this List<T> l, int n) { l.RemoveRange(n, l.Count - n); return l; }
    }
}
