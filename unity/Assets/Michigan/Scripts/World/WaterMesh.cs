using System;
using UnityEngine;

namespace Michigan
{
    /// All the water of a tile in one mesh (MapTileBuilder._water_mesh). For Water.shader: UV = the current in m/s, east and south;
    /// colour = kind and how steep the water runs; UV2 = metres from the middle and half width on small streams, else (0, 0).
    public static class WaterMesh
    {
        const double StreamLift = 0.005;           // below every road, so a road always wins where they cross
        const double StreamBank = 0.7;             // wet ground beside a small stream

        static float KindOf(char k) => k == 'g' ? 0 : k == 'p' ? 0.5f : k == 'r' ? 0.75f : 0.25f;

        public static MeshParts Draw(TileData t, TileMap map, bool near)
        {
            var o = new MeshParts();
            foreach (var w in map.Waters) Body(o, w);
            if (!near) return o;
            GroundDrape ground = null;
            foreach (var r in map.Roads)
            {
                if (!r.IsWater || r.Points.Length < 2) continue;
                int n = r.Points.Length; var half = new float[n]; var drop = new float[n];
                for (int q = 0; q < n; q++)
                {
                    half[q] = (float)((r.Widths != null && q < r.Widths.Length ? r.Widths[q] : r.Width) * 0.5);
                    int a = Math.Max(q - 1, 0), b = Math.Min(q + 1, n - 1);
                    drop[q] = (float)Shapes.Clamp((r.Z[a] - r.Z[b]) / Math.Max(Shapes.Distance(r.Points[a], r.Points[b]), 1) * 4, 0, 1);
                }
                (ground ??= new GroundDrape(t)).Stream(o, r.Points, half, StreamBank, StreamLift, r.Speed, drop, 0.75f);
            }
            return o;
        }

        static void Body(MeshParts o, Water w)
        {
            int first = o.Count, n = w.Corners.Length / 5; float kind = KindOf(w.Kind); var c = w.Corners;
            Vector3 At(int k) => new Vector3(c[k * 5], c[k * 5 + 2], c[k * 5 + 1]);
            var steep = new float[n];
            if (w.Flows)
                for (int q = 0; q < w.Triangles.Length; q += 3)
                {
                    int a = w.Triangles[q], b = w.Triangles[q + 1], d = w.Triangles[q + 2];
                    var up = Vector3.Cross(At(b) - At(a), At(d) - At(a));
                    float k = (float)Shapes.Clamp(Math.Sqrt((double)up.x * up.x + (double)up.z * up.z) / Math.Max(Math.Abs(up.y), 1e-4) * 4, 0, 1);
                    steep[a] = Math.Max(steep[a], k); steep[b] = Math.Max(steep[b], k); steep[d] = Math.Max(steep[d], k);
                }
            for (int k = 0; k < n; k++) o.Add(At(k), Vector3.up, new Color(kind, steep[k], 0), w.Flows ? new Vector2(c[k * 5 + 3], c[k * 5 + 4]) : Vector2.zero, Vector2.zero);
            for (int q = 0; q < w.Triangles.Length; q += 3) o.Triangle(first + w.Triangles[q], first + w.Triangles[q + 1], first + w.Triangles[q + 2], Vector3.up);
        }
    }
}
