using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// What tools/streets.py and tools/signs.py found out about the state, one file per 32 km region: how much of a town every
    /// place is, the street signs and traffic lights, and the addresses of tools/addresses.py. Safe on worker threads.
    public sealed class StreetData
    {
        const int Region = 32, Per = 256, Head = 4;     // Per: town cells along one side of a region

        readonly MapFiles files;
        readonly Dictionary<string, byte[]> regions = new Dictionary<string, byte[]>();

        public StreetData(MapFiles files) { this.files = files; }

        /// null if there is none.
        byte[] File(string kind, int x, int y)
        {
            string path = $"{kind}/{x}_{y}.bin";
            lock (regions)
            {
                if (regions.TryGetValue(path, out var b)) return b;
                if (regions.Count > 16) regions.Clear();
                b = files.Bytes(path);
                return regions[path] = b == null || b.Length == 0 ? null : MapFiles.Gunzip(b);
            }
        }

        static int FloorDiv(int a, int b) => (int)Math.Floor(a / (double)b);
        static int Mod(int a, int b) { a %= b; return a < 0 ? a + b : a; }

        /// How much of a town the places in and around a tile are. 1.0 is like the older parts of a small city, 0.6 a loose
        /// suburb, 0 the country.
        public sealed class Town
        {
            const double Cell = 125;
            public readonly float[] Q = new float[144];  // 12 x 12 cells, two beyond the tile on every side; row 0 is in the north
            public double Most;

            public double At(Vector2 p)
            {
                double x = Shapes.Clamp(p.x / Cell + 1.5, 0, 10.999), y = Shapes.Clamp(p.y / Cell + 1.5, 0, 10.999);
                int c = (int)x, r = (int)y, k = r * 12 + c;
                return Shapes.Lerp(Shapes.Lerp(Q[k], Q[k + 1], x - c), Shapes.Lerp(Q[k + 12], Q[k + 13], x - c), y - r);
            }
        }

        public Town TownOf(Vector2Int k)
        {
            var t = new Town();
            for (int r = 0; r < 12; r++)
            for (int c = 0; c < 12; c++)
            {
                int x = k.x * 8 + c - 2, y = (k.y + 1) * 8 - 1 - (r - 2);
                var b = File("streets", FloorDiv(x, Per), FloorDiv(y, Per));
                double v = b == null ? 0 : b[Head + Mod(y, Per) * Per + Mod(x, Per)] / 100.0;
                t.Q[r * 12 + c] = (float)v;
                t.Most = Math.Max(t.Most, v);
            }
            return t;
        }

        /// A fence of the map.
        public sealed class Fence { public int Kind; public double High; public Vector2[] Points; }

        public List<Fence> Fences(Vector2Int k)
        {
            var o = new List<Fence>(); var b = File("streets", FloorDiv(k.x, Region), FloorDiv(k.y, Region));
            if (b == null) return o;
            int at = -1, h = Head + Per * Per;
            for (int n = BitConverter.ToUInt16(b, h), e = 0; e < n; e++)
            {
                int q = h + 2 + e * 6;
                if (b[q] == Mod(k.x, Region) && b[q + 1] == Mod(k.y, Region)) { at = (int)BitConverter.ToUInt32(b, q + 2); break; }
            }
            if (at < 0) return o;
            int count = BitConverter.ToUInt16(b, at); at += 2;
            for (; count > 0; count--)
            {
                var f = new Fence { Kind = b[at], High = b[at + 1] * 0.05, Points = new Vector2[b[at + 2]] }; at += 3;
                for (int e = 0; e < f.Points.Length; e++, at += 4) f.Points[e] = new Vector2(BitConverter.ToInt16(b, at) / 32f, BitConverter.ToInt16(b, at + 2) / 32f);
                o.Add(f);
            }
            return o;
        }

        /// Where a tile starts in the file of its region, -1: it has nothing. The file begins with four letters and a list of its tiles.
        static int Start(byte[] b, string letters, Vector2Int k)
        {
            if (b == null || b.Length < 6) return -1;
            for (int e = 0; e < 4; e++) if (b[e] != letters[e]) return -1;
            for (int e = 0, n = BitConverter.ToUInt16(b, 4); e < n; e++)
            {
                int h = 6 + e * 6;
                if (b[h] == Mod(k.x, Region) && b[h + 1] == Mod(k.y, Region)) return BitConverter.ToInt32(b, h + 2);
            }
            return -1;
        }

        public StreetSigns.Data Signs(Vector2Int k) { var b = File("signs", FloorDiv(k.x, Region), FloorDiv(k.y, Region)); return StreetSigns.Data.Read(b, Start(b, "MIS2", k)); }
        public List<Address> Addresses(Vector2Int k) { var b = File("addresses", FloorDiv(k.x, Region), FloorDiv(k.y, Region)); return Address.Read(b, Start(b, "MIA1", k)); }

        /// The poles of street signs, then those of traffic lights.
        public List<Vector2> Poles(Vector2Int k)
        {
            var o = new List<Vector2>(); var s = Signs(k);
            foreach (var p in s.Posts) o.Add(p.At);
            foreach (var l in s.Lights) o.AddRange(l.Poles);
            return o;
        }
    }
}
