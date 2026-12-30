using System;
using System.Collections.Generic;
using UnityEngine;
using G = Michigan.GroundLayers;
using Crop = Michigan.FarmData.Crop;

namespace Michigan
{
    /// Tall crops from far away (field_tops.gd): where the plants round the player end (Cover), a field of corn is one block as high as the
    /// corn, and blueberries, grapes and Christmas trees are long hedges. Near the player it all sinks into the ground (FieldTops.shader).
    /// color = half the tint, alpha = height over the ground / 4 m; uv = metres across and along the rows; uv2 = the ground texture and how
    /// far its rows are apart.
    public static class FieldTops
    {
        public const float View = 1300;
        const double High = 4, Long = 32;                  // metres that an alpha of 1 stands for; after which hedges and edges follow the ground again

        struct Kind { public double Height, Half; public byte Layer; public double Apart; public double R, G, B; }

        static readonly Dictionary<int, Kind> blocks = new Dictionary<int, Kind>
        {
            [(int)Crop.Corn] = new Kind { Height = 2.0, Layer = Michigan.GroundLayers.Corn, Apart = 0.8, R = 1.10f, G = 1.02f, B = 0.80f },
            [(int)Crop.Sunflowers] = new Kind { Height = 1.6, Layer = Michigan.GroundLayers.Corn, Apart = 0.8, R = 1.55f, G = 1.20f, B = 0.55f },
            [(int)Crop.Sorghum] = new Kind { Height = 1.15, Layer = Michigan.GroundLayers.Corn, Apart = 0.8, R = 1.35f, G = 0.92f, B = 0.62f },
            [(int)Crop.Wheat] = new Kind { Height = 0.75, Layer = Michigan.GroundLayers.Wheat, Apart = 0.2, R = 1, G = 1, B = 1 },
            [(int)Crop.Rye] = new Kind { Height = 0.95, Layer = Michigan.GroundLayers.Wheat, Apart = 0.2, R = 0.95f, G = 0.97f, B = 0.95f },
            [(int)Crop.Oats] = new Kind { Height = 0.75, Layer = Michigan.GroundLayers.Oats, Apart = 0.2, R = 1, G = 1, B = 1 }
        }, hedges = new Dictionary<int, Kind>
        {
            [(int)Crop.Blueberries] = new Kind { Height = 1.35, Half = 0.62, Layer = Michigan.GroundLayers.Soy, Apart = 4, R = 0.92f, G = 0.95f, B = 0.92f },
            [(int)Crop.Grapes] = new Kind { Height = 1.85, Half = 0.36, Layer = Michigan.GroundLayers.Soy, Apart = 4, R = 1.08f, G = 1.02f, B = 0.85f },
            [(int)Crop.Christmas] = new Kind { Height = 1.45, Half = 0.55, Layer = Michigan.GroundLayers.Soy, Apart = 2, R = 0.66f, G = 0.74f, B = 0.70f }
        };

        /// null: no such fields here.
        public static MeshParts Draw(TileData t)
        {
            if (t.Crops == null || t.Crops.Length == 0) return null;
            var there = new bool[256];
            foreach (byte c in t.Crops) there[c] = true;
            bool block = false; foreach (int k in blocks.Keys) block |= there[k] || there[k + FarmData.Turned];
            var m = MeshParts.New();
            if (block) Blocks(t, m);
            foreach (int k in hedges.Keys)
                foreach (int code in new[] { k, k + FarmData.Turned })
                    if (there[code]) Hedges(t, code, m);
            if (m.Count > 0) return m;
            m.Done(); return null;
        }

        static void Quad(MeshParts m, Vector3 a, Vector3 b, Vector3 c, Vector3 d, Vector3 normal, Color ca, Color cb, Color cc, Color cd, Vector2 ua, Vector2 ub, Vector2 uc, Vector2 ud, Vector2 look)
        {
            int i = m.Count;
            m.Add(a, normal, ca, ua, look); m.Add(b, normal, cb, ub, look); m.Add(c, normal, cc, uc, look); m.Add(d, normal, cd, ud, look);
            m.Triangles.Add(i); m.Triangles.Add(i + 1); m.Triangles.Add(i + 2); m.Triangles.Add(i); m.Triangles.Add(i + 2); m.Triangles.Add(i + 3);
        }

        static Color Top(Kind k) => new Color((float)(k.R * 0.5), (float)(k.G * 0.5), (float)(k.B * 0.5), (float)(k.Height / High));
        static Color Low(Color c, double r, double g, double b) => new Color((float)(c.r * r), (float)(c.g * g), (float)(c.b * b), 0);

        static void Blocks(TileData t, MeshParts o)
        {
            int m = t.M; double cell = 1000.0 / m; byte[] crops = t.Crops; var tall = new float[256];
            foreach (var (crop, k) in blocks) tall[crop] = tall[crop + FarmData.Turned] = (float)k.Height;
            // The tops, in squares as big as they fit.
            for (int y = 0; y < m; y += 8) for (int x = 0; x < m; x += 8) Tops(t, tall, x, y, 8, o);
            // The edges, where something lower lies beside: first those that run east to west.
            for (int way = 0; way < 2; way++)
            for (int line = 0; line <= m; line++)
            for (int side = -1; side <= 0; side++)
            {
                int row = line + side, beside = line - 1 - side;       // the row with the crop and the one next to it
                if (row < 0 || row >= m) continue;
                int from = -1, code = 0;
                for (int k = 0; k <= m; k++)
                {
                    int here = 0;
                    if (k < m)
                    {
                        here = way == 0 ? crops[row * m + k] : crops[k * m + row];
                        if (tall[here] == 0 || beside < 0 || beside >= m) here = 0;                             // (it goes on in the next tile)
                        else if (tall[way == 0 ? crops[beside * m + k] : crops[k * m + beside]] >= tall[here]) here = 0;
                    }
                    if (here == code && (code == 0 || (k - from) * cell < Long)) continue;
                    if (code != 0) Edge(t, way, line * cell, from * cell, k * cell, side == -1 ? 1 : -1, code, o);
                    from = k; code = here;
                }
            }
        }

        static void Tops(TileData t, float[] tall, int x, int y, int size, MeshParts o)
        {
            int m = t.M; byte code = t.Crops[y * m + x]; bool same = true;
            for (int r = y; r < y + size && same; r++) for (int c = r * m + x; c < r * m + x + size; c++) if (t.Crops[c] != code) { same = false; break; }
            if (!same)
            {
                int half = size / 2;
                Tops(t, tall, x, y, half, o); Tops(t, tall, x + half, y, half, o); Tops(t, tall, x, y + half, half, o); Tops(t, tall, x + half, y + half, half, o);
                return;
            }
            if (tall[code] == 0) return;
            var b = blocks[code & 127]; float cell = (float)(1000.0 / m); var color = Top(b);
            Vector2 At(int dx, int dy) => new Vector2(x + dx, y + dy) * cell;
            Vector3 On(Vector2 p) => new Vector3(p.x, (float)(t.HeightAt(p.x, p.y) + b.Height), p.y);
            Vector2 Rows(Vector2 p) { var q = FarmData.Across(t.Rows, p); return code >= FarmData.Turned ? new Vector2(q.y, q.x) : q; }
            Vector2 p0 = At(0, 0), p1 = At(size, 0), p2 = At(size, size), p3 = At(0, size);
            Quad(o, On(p0), On(p1), On(p2), On(p3), Vector3.up, color, color, color, color, Rows(p0), Rows(p1), Rows(p2), Rows(p3), new Vector2(b.Layer, (float)b.Apart));
        }

        /// way 0: along the east-west line at v = `line`, from u = a to b; 1: the other way. outward: where it looks.
        static void Edge(TileData t, int way, double line, double a, double b, int outward, int code, MeshParts o)
        {
            var k = blocks[code & 127];
            Vector2 e0 = way == 0 ? new Vector2((float)a, (float)line) : new Vector2((float)line, (float)a), e1 = way == 0 ? new Vector2((float)b, (float)line) : new Vector2((float)line, (float)b);
            double h0 = t.HeightAt(e0.x, e0.y), h1 = t.HeightAt(e1.x, e1.y);
            Color top = Top(k), low = Low(top, 0.42, 0.44, 0.42);
            // Leaves of one row of the texture, stretched upwards.
            float x0 = (float)(k.Apart * 0.22), x1 = (float)(k.Apart * 0.78);
            Quad(o, new Vector3(e0.x, (float)(h0 - 0.1), e0.y), new Vector3(e0.x, (float)(h0 + k.Height), e0.y), new Vector3(e1.x, (float)(h1 + k.Height), e1.y), new Vector3(e1.x, (float)(h1 - 0.1), e1.y),
                (way == 0 ? new Vector3(0, 0.35f, outward) : new Vector3(outward, 0.35f, 0)).normalized, low, top, top, low,
                new Vector2(x0, (float)a), new Vector2(x1, (float)a), new Vector2(x1, (float)b), new Vector2(x0, (float)b), new Vector2(k.Layer, (float)k.Apart));
        }

        static void Hedges(TileData t, int code, MeshParts o)
        {
            int m = t.M; double cell = 1000.0 / m; byte[] crops = t.Crops; var k = hedges[code & 127]; bool turned = code >= FarmData.Turned;
            // The part of the tile where they are, across and along the rows.
            Vector2 low = Vector2.positiveInfinity, high = Vector2.negativeInfinity;
            for (int at = Array.IndexOf(crops, (byte)code); at >= 0; at = Array.IndexOf(crops, (byte)code, at + 1))
            {
                var q = FarmData.Across(t.Rows, new Vector2(at % m + 0.5f, at / m + 0.5f) * (float)cell);
                if (turned) q = new Vector2(q.y, q.x);
                low = Vector2.Min(low, q); high = Vector2.Max(high, q);
            }
            for (int row = (int)Math.Floor(low.x / k.Apart), last = (int)Math.Ceiling(high.x / k.Apart) + 1; row < last; row++)
            {
                double x = (row + 0.5) * k.Apart, from = double.NaN;
                for (double along = low.y - cell; along <= high.y + cell * 2; along += cell)
                {
                    var p = FarmData.Place(t.Rows, turned ? new Vector2((float)along, (float)x) : new Vector2((float)x, (float)along));
                    bool here = p.x >= 0 && p.y >= 0 && p.x < 1000 && p.y < 1000 && crops[(int)(p.y / cell) * m + (int)(p.x / cell)] == code;
                    if (!double.IsNaN(from) && (!here || along - from >= Long)) { Ridge(t, k, turned, x, from, along, o); from = double.NaN; }
                    if (here && double.IsNaN(from)) from = along;
                }
            }
        }

        static void Ridge(TileData t, Kind k, bool turned, double x, double a, double b, MeshParts o)
        {
            Vector3 At(double along, double side)
            {
                var w = FarmData.Place(t.Rows, turned ? new Vector2((float)along, (float)(x + side)) : new Vector2((float)(x + side), (float)along));
                return new Vector3(w.x, (float)(t.HeightAt(w.x, w.y) + (side == 0 ? k.Height : 0)), w.y);
            }
            Vector3 p1 = At(a, 0), p4 = At(b, 0); Color top = Top(k), low = Low(top, 0.45, 0.47, 0.45); float high = (float)k.Height;
            foreach (double side in new[] { -k.Half, k.Half })
            {
                Vector3 foot = At(a, side), far = At(b, side), n = foot - p1; n.y = 0;
                Quad(o, foot, p1, p4, far, (n.normalized + Vector3.up * 0.6f).normalized, low, top, top, low,
                    new Vector2(0, (float)a), new Vector2(high, (float)a), new Vector2(high, (float)b), new Vector2(0, (float)b), new Vector2(k.Layer, 0.5f));
            }
        }
    }
}
