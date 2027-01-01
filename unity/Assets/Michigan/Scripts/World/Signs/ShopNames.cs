using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// The letters of the Godot game's font, plain and with an outline, as it draws them (Golden~/letters.gd): Models/letters.bytes says
    /// where each is in Textures/letters.png and how far the next one stands from it. In pixels of a font 40 pixels high.
    public sealed class Letters
    {
        /// From the pen to its left upper corner (down), its size, its place in the picture. Without ink: Size.x is 0.
        public struct Piece { public Vector2 Off, Size, At; }
        public struct Letter { public double Advance; public Piece Plain, Outline; }

        public readonly Vector2 Picture; public readonly double Ascent, Descent;
        readonly Dictionary<int, Letter> all = new Dictionary<int, Letter>();
        static readonly (string text, char one)[] joined = { ("ffi", '\uFB03'), ("ffl", '\uFB04'), ("ff", '\uFB00'), ("fi", '\uFB01'), ("fl", '\uFB02') };

        public Letters(byte[] packed)
        {
            byte[] b = MapFiles.Gunzip(packed); int at = 0;
            float[] Next() { var l = new float[BitConverter.ToInt32(b, at)]; Buffer.BlockCopy(b, at + 4, l, 0, l.Length * 4); at += 4 + l.Length * 4; return l; }
            float[] head = Next(), v = Next();
            Picture = new Vector2(head[1], head[2]); Ascent = head[3]; Descent = head[4];
            Piece Of(int i) => new Piece { Off = new Vector2(v[i], v[i + 1]), Size = new Vector2(v[i + 2], v[i + 3]), At = new Vector2(v[i + 4], v[i + 5]) };
            for (int i = 0; i + 13 < v.Length; i += 14) all[(int)v[i]] = new Letter { Advance = v[i + 1], Plain = Of(i + 2), Outline = Of(i + 8) };
        }

        /// The letters of a line. What the font doesn't have is left out.
        public List<Letter> Line(string text, out double width)
        {
            foreach (var (from, to) in joined) if (text.IndexOf('f') >= 0) text = text.Replace(from, to.ToString());
            var o = new List<Letter>(text.Length); width = 0;
            double rest = 0;   // each stands on a whole pixel; what is rounded off is carried on to the next
            foreach (char c in text) if (all.TryGetValue(c, out var l)) { double full = l.Advance + (c == ' ' ? 0 : rest); l.Advance = Math.Floor(full + 0.5); rest = full - l.Advance; o.Add(l); width += l.Advance; }
            return o;
        }
    }

    /// The names of shops and public places over their doors, readable from the street (MapTileBuilder._signs, WorldStreamer._add_sign).
    /// ShopName.shader draws them. Safe on worker threads.
    public static class ShopNames
    {
        public const float View = 120;            // to the name itself, the shader sees to it
        public const float PieceView = View + 180; // to the middle of a 250 m piece of a tile
        const double Pixel = 0.00635;             // 48 pixels per foot, like all textures
        const int Longest = 28;
        static readonly Color ink = new Color(1f, 0.97f, 0.88f), edge = new Color(0.05f, 0.05f, 0.06f);

        /// These have real signs, or none.
        static readonly HashSet<string> other = new HashSet<string> { "mcfatface", "allmart", "weed", "gunpawn", "dealer", "mechanic", "mall", "stadium", "storage", "apartment" };

        public struct Name { public string Text; public Vector3 At, Out; }

        public static List<Name> Plan(BuildingPlan[] plans)
        {
            var o = new List<Name>();
            void Add(string text, Door d)
            {
                text = text.Trim();
                if (text == "") return;
                if (text.Length > Longest) text = text.Substring(0, Longest - 1) + "\u2026";
                var away = new Vector3(-d.In.x, 0, -d.In.y);
                o.Add(new Name { Text = text, Out = away, At = new Vector3(d.C.x, (float)(d.Floor + Door.Height + 0.42), d.C.y) + away * 0.06f });
            }
            foreach (var plan in plans)
            {
                if (plan == null) continue;
                if (plan.Units.Count == 0) { if (plan.Name != "" && !other.Contains(plan.Kind)) Add(plan.Name, plan.Main); continue; }
                var doors = plan.Doors();
                foreach (var u in plan.Units) if (!other.Contains(u.Kind)) Add(u.Name, doors[u.Door]);
            }
            return o;
        }

        /// One mesh for each 250 m of the tile. A corner's second UV is where it is from the middle of its name, metres to the right and up.
        public static List<MeshParts> Draw(List<Name> names, Letters letters)
        {
            var by = new MeshParts[MeshParts.Per * MeshParts.Per]; var o = new List<MeshParts>();
            foreach (var n in names)
            {
                var line = letters.Line(n.Text, out double width); int k = MeshParts.PieceOf(n.At.x, n.At.z);
                if (line.Count == 0) continue;
                if (by[k] == null) o.Add(by[k] = new MeshParts());
                var right = Vector3.Cross(Vector3.up, n.Out); double foot = Math.Ceiling(letters.Ascent + letters.Descent) * 0.5 - letters.Ascent;
                // All the outlines first, or they would lie over the letters before them.
                for (int pass = 0; pass < 2; pass++)
                {
                    double x = -width * 0.5;
                    foreach (var l in line) { var p = pass == 0 ? l.Outline : l.Plain; if (p.Size.x > 0) Box(by[k], n, right, letters.Picture, p, x + p.Off.x, foot - p.Off.y, pass == 0 ? edge : ink); x += l.Advance; }
                }
            }
            return o;
        }

        static void Box(MeshParts m, Name n, Vector3 right, Vector2 picture, Letters.Piece p, double left, double top, Color c)
        {
            int i = m.Count;
            for (int q = 0; q < 4; q++)
            {
                bool far = q == 1 || q == 2, low = q > 1; var off = new Vector2((float)((left + (far ? p.Size.x : 0)) * Pixel), (float)((top - (low ? p.Size.y : 0)) * Pixel));
                m.Add(n.At + right * off.x + Vector3.up * off.y, n.Out, c, new Vector2((p.At.x + (far ? p.Size.x : 0)) / picture.x, (p.At.y + (low ? p.Size.y : 0)) / picture.y), off);
            }
            m.Triangles.Add(i); m.Triangles.Add(i + 1); m.Triangles.Add(i + 2); m.Triangles.Add(i); m.Triangles.Add(i + 2); m.Triangles.Add(i + 3);
        }
    }
}
