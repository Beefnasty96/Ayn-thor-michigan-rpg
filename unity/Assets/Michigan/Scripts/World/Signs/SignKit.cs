using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Where things are in Textures/signs.png, in pixels from its upper left corner (sign_art.gd, written by tools/make_signs.py).
    static class SignArt
    {
        public static readonly Vector2 Size = new Vector2(1024, 512), Blank = new Vector2(1016, 180);   // Blank: no ink here, for posts and backs
        public static readonly Box Stop = At(0, 0, 224, 224), Yield = At(232, 0, 224, 193.99f), AllWay = At(464, 0, 288, 96), Arrow = At(464, 112, 104, 104);
        public const int RowsTop = 240, Row = 64, Plate = 56;      // Plate: height of a street name plate in the picture
        public const int InnerTop = 6, InnerEnd = 50;              // the part of it without the border lines
        public const int Caps = 31, End = 95;                      // height of capital letters; the letter that is a plate's left end

        static Box At(float x, float y, float wide, float high) => new Box(x, y, wide, high);

        /// For each character from the space on: x, row, width.
        public static readonly float[] Letters = {
            4f, 0f, 11.06f, 19.06f, 0f, 14.27f, 37.34f, 0f, 20.58f, 61.92f, 0f, 32.06f, 97.98f, 0f, 27.7f, 129.68f, 0f, 38.68f, 172.36f, 0f, 32.44f, 208.8f, 0f, 11.84f, 224.64f, 0f, 17.48f, 246.13f, 0f, 17.48f,
            267.61f, 0f, 25.43f, 297.04f, 0f, 29.14f, 330.18f, 0f, 12.02f, 346.2f, 0f, 19.34f, 369.54f, 0f, 11.75f, 385.3f, 0f, 24.12f, 413.42f, 0f, 30.09f, 447.51f, 0f, 18.7f, 470.21f, 0f, 28.06f, 502.27f, 0f, 27.53f,
            533.8f, 0f, 29.43f, 567.23f, 0f, 28.04f, 599.26f, 0f, 28.19f, 631.45f, 0f, 24.74f, 660.19f, 0f, 28.83f, 693.02f, 0f, 28.19f, 725.21f, 0f, 11.75f, 740.97f, 0f, 11.75f, 756.72f, 0f, 29.14f, 789.87f, 0f, 29.14f,
            823.01f, 0f, 29.14f, 856.16f, 0f, 23.59f, 883.75f, 0f, 37.91f, 925.65f, 0f, 32.73f, 962.38f, 0f, 31.53f, 4f, 1f, 29.25f, 37.25f, 1f, 32.42f, 73.67f, 1f, 28.61f, 106.29f, 1f, 26.42f, 136.71f, 1f, 31.16f,
            171.86f, 1f, 32.9f, 208.77f, 1f, 14.07f, 226.84f, 1f, 25.67f, 256.51f, 1f, 32.33f, 292.84f, 1f, 26.05f, 322.88f, 1f, 36.82f, 363.7f, 1f, 32.77f, 400.48f, 1f, 32.95f, 437.43f, 1f, 29.25f, 470.68f, 1f, 32.99f,
            507.67f, 1f, 31.51f, 543.18f, 1f, 28.15f, 575.33f, 1f, 27.64f, 606.97f, 1f, 32.51f, 643.48f, 1f, 31.18f, 678.66f, 1f, 38.52f, 721.18f, 1f, 31f, 756.18f, 1f, 31.25f, 791.43f, 1f, 29.28f, 824.7f, 1f, 18.39f,
            847.09f, 1f, 24.12f, 875.21f, 1f, 18.39f, 897.61f, 1f, 29.14f, 930.75f, 1f, 22.95f, 957.7f, 1f, 1f, 962.7f, 1f, 25.65f, 4f, 2f, 26.53f, 34.53f, 2f, 24.96f, 63.49f, 2f, 26.53f, 94.02f, 2f, 25.65f,
            123.67f, 2f, 17.02f, 144.69f, 2f, 26.55f, 175.25f, 2f, 27.2f, 206.44f, 2f, 13.52f, 223.96f, 2f, 13.52f, 241.49f, 2f, 25.73f, 271.22f, 2f, 13.88f, 289.1f, 2f, 39.76f, 332.86f, 2f, 27.2f, 364.05f, 2f, 26.07f,
            394.12f, 2f, 26.58f, 424.7f, 2f, 26.55f, 455.25f, 2f, 19.43f, 478.68f, 2f, 22.79f, 505.48f, 2f, 18.37f, 527.84f, 2f, 27.2f, 559.04f, 2f, 25.67f, 588.71f, 2f, 34.1f, 626.8f, 2f, 26.53f, 657.34f, 2f, 26.13f,
            687.47f, 2f, 25.05f, 716.52f, 2f, 17.97f, 738.49f, 2f, 14.32f, 756.81f, 2f, 17.97f, 778.78f, 2f, 29.14f, 811.92f, 2f, 9f };

        public static int Code(char c) => Math.Min(Math.Max(c - 32, 0), 94);
        public static double Wide(int code) => Letters[code * 3 + 2];

        /// How wide a name plate with this text is in the picture, its two ends included.
        public static double Width(string text)
        {
            double px = 2.0 * Wide(End);
            foreach (char c in text) px += Wide(Code(c));
            return px;
        }

        /// A letter without the border lines above and below it.
        public static Box Letter(int code) => At(Letters[code * 3], RowsTop + Row * Letters[code * 3 + 1] + InnerTop, Letters[code * 3 + 2], InnerEnd - InnerTop);
        public static Box PlateLetter(int code) => At(Letters[code * 3], RowsTop + Row * Letters[code * 3 + 1], Letters[code * 3 + 2], Plate);
    }

    /// Collects signs for one mesh (StreetSigns.Kit). Everything is drawn from both sides, so winding is free. Sign.shader draws it.
    public sealed class SignKit
    {
        // Alpha below 1: reflecting, stays readable in the shade.
        public static readonly Color Red = new Color(0.72f, 0.07f, 0.11f, 0.5f), Green = new Color(0f, 0.39f, 0.24f, 0.5f), White = new Color(0.90f, 0.90f, 0.88f, 0.5f), Steel = new Color(0.60f, 0.62f, 0.63f),
            Back = new Color(0.52f, 0.54f, 0.55f), Cable = new Color(0.12f, 0.12f, 0.13f), Housing = new Color(0.80f, 0.58f, 0.06f), Face = new Color(0.05f, 0.05f, 0.06f);

        public readonly MeshParts Mesh = MeshParts.New();

        /// To the right of whoever looks along `way`.
        public static Vector3 Right(Vector3 way) => new Vector3(-way.z, 0, way.x);
        static Vector3 High(double y) => new Vector3(0, (float)y, 0);

        void Put(Vector3 p, Vector3 normal, Color c) => Put(p, normal, c, SignArt.Blank, Vector2.zero);
        void Put(Vector3 p, Vector3 normal, Color c, Vector2 art, Vector2 lamp) => Mesh.Add(p, normal, c, new Vector2(art.x / SignArt.Size.x, art.y / SignArt.Size.y), lamp);
        void Join(int a, int b, int c) { Mesh.Triangles.Add(a); Mesh.Triangles.Add(b); Mesh.Triangles.Add(c); }

        public void Quad(Vector3 p0, Vector3 p1, Vector3 p2, Vector3 p3, Vector3 normal, Color c)
        {
            int o = Mesh.Count;
            Put(p0, normal, c); Put(p1, normal, c); Put(p2, normal, c); Put(p3, normal, c);
            Join(o, o + 1, o + 2); Join(o, o + 2, o + 3);
        }

        /// A piece of the sign picture, seen along `way`. `mirror` flips it.
        public void Picture(Vector3 mid, Vector3 way, double wide, double high, Box art, Color c, bool mirror = false)
        {
            Vector3 r = Right(way) * (float)wide * 0.5f, u = High(1) * (float)high * 0.5f; Vector2 end = art.End;
            float x0 = mirror ? end.x : art.At.x, x1 = mirror ? art.At.x : end.x; int o = Mesh.Count;
            Put(mid - r + u, -way, c, new Vector2(x0, art.At.y), Vector2.zero); Put(mid + r + u, -way, c, new Vector2(x1, art.At.y), Vector2.zero);
            Put(mid + r - u, -way, c, new Vector2(x1, end.y), Vector2.zero); Put(mid - r - u, -way, c, new Vector2(x0, end.y), Vector2.zero);
            Join(o, o + 1, o + 2); Join(o, o + 2, o + 3);
        }

        /// A flat outline (corners from -1 to 1, y up) seen along `way`; art null: plain.
        public void Plate(Vector3 mid, Vector3 way, double halfWide, double halfHigh, Vector2[] corners, Color c, Box? art, Vector2 lamp)
        {
            var r = Right(way) * (float)halfWide; int o = Mesh.Count;
            foreach (var q in corners)
            {
                var at = SignArt.Blank;
                if (art is Box a) at = a.At + Vector2.Scale(a.End - a.At, new Vector2(0.5f + 0.5f * q.x, 0.5f - 0.5f * q.y));
                Put(mid + r * q.x + High(1) * (float)halfHigh * q.y, -way, c, at, lamp);
            }
            for (int q = 1; q < corners.Length - 1; q++) Join(o, o + q, o + q + 1);
        }

        /// An open tube between two points.
        public void Tube(Vector3 a, Vector3 b, double ra, double rb, int sides, Color c)
        {
            Vector3 d = Unit(b - a), x = Unit(Vector3.Cross(d, Math.Abs(d.x) < 0.7 ? new Vector3(1, 0, 0) : new Vector3(0, 0, -1))), y = Vector3.Cross(d, x); int o = Mesh.Count;
            for (int q = 0; q < sides; q++)
            {
                double turn = Math.PI * 2 * q / sides; var s = x * (float)Math.Cos(turn) + y * (float)Math.Sin(turn);
                Put(a + s * (float)ra, s, c); Put(b + s * (float)rb, s, c);
            }
            for (int q = 0; q < sides; q++) { int e = (q + 1) % sides; Join(o + q * 2, o + q * 2 + 1, o + e * 2 + 1); Join(o + q * 2, o + e * 2 + 1, o + e * 2); }
        }

        static Vector3 Unit(Vector3 v) { float l = (float)Math.Sqrt(v.x * v.x + v.y * v.y + v.z * v.z); return l == 0 ? Vector3.zero : v / l; }

        /// A box standing upright, its front seen along `way`.
        public void Block(Vector3 mid, Vector3 way, double wide, double high, double deep, Color c, Color front)
        {
            Vector3 r = Right(way) * (float)wide * 0.5f, u = High(1) * (float)high * 0.5f, f = way * (float)deep * 0.5f, side = Unit(r);
            Quad(mid - r + u - f, mid + r + u - f, mid + r - u - f, mid - r - u - f, -way, front);
            Quad(mid - r + u + f, mid + r + u + f, mid + r - u + f, mid - r - u + f, way, c);
            Quad(mid + r + u - f, mid + r + u + f, mid + r - u + f, mid + r - u - f, side, c);
            Quad(mid - r + u - f, mid - r + u + f, mid - r - u + f, mid - r - u - f, -side, c);
            Quad(mid - r + u - f, mid + r + u - f, mid + r + u + f, mid - r + u + f, Vector3.up, c);
            Quad(mid - r - u - f, mid + r - u - f, mid + r - u + f, mid - r - u + f, Vector3.down, c);
        }

        /// A street name plate `high` metres high, at most `wide` wide, read along `way`.
        public void NamePlate(Vector3 mid, Vector3 way, string text, double high, double wide)
        {
            double scale = high / SignArt.Plate, px = SignArt.Width(text), squeeze = Math.Min(1.0, wide / (px * scale)), at = -px * scale * squeeze * 0.5; var r = Right(way);
            for (int q = -1; q <= text.Length; q++)
            {
                int code = q < 0 || q == text.Length ? SignArt.End : SignArt.Code(text[q]); double w = SignArt.Wide(code) * (scale * squeeze);
                Picture(mid + r * (float)(at + w * 0.5), way, w, high, SignArt.PlateLetter(code), Green, q >= 0 && code == SignArt.End);
                at += w;
            }
        }

        /// Plain lettering, capitals `caps` metres high, squeezed to at most `wide`, round `mid`.
        public void Words(Vector3 mid, Vector3 way, string text, double caps, double wide)
        {
            double scale = caps / SignArt.Caps, px = SignArt.Width(text) - 2.0 * SignArt.Wide(SignArt.End), squeeze = Math.Min(1.0, wide / (px * scale)), at = -px * scale * squeeze * 0.5; var r = Right(way);
            foreach (char c in text)
            {
                int code = SignArt.Code(c); double w = SignArt.Wide(code) * (scale * squeeze);
                if (code > 0) Picture(mid + r * (float)(at + w * 0.5), way, w, (SignArt.InnerEnd - SignArt.InnerTop) * scale, SignArt.Letter(code), Green);
                at += w;
            }
        }

        /// A green panel with a white line along its edge.
        public void Panel(Vector3 mid, Vector3 way, Vector2 size)
        {
            Block(mid + way * 0.03f, way, size.x, size.y, 0.06, Back, Green);
            Vector3 r = Right(way), p = mid - way * 0.015f; var h = size * 0.5f - new Vector2(0.05f, 0.05f); float lessY = (float)(1.0 - 0.05 / h.y), lessX = (float)(1.0 - 0.05 / h.x);
            for (int s = -1; s <= 1; s += 2)
            {
                Vector3 y = High(1) * h.y * s, x = r * h.x * s, up = High(1) * h.y, wide = r * h.x;
                Quad(p + y - wide, p + y + wide, p + y * lessY + wide, p + y * lessY - wide, -way, White);
                Quad(p + x + up, p + x * lessX + up, p + x * lessX - up, p + x - up, -way, White);
            }
        }

        /// The corners of a flat shape with n equal sides.
        public static Vector2[] Ring(int n, double turn, double r = 1)
        {
            var o = new Vector2[n];
            for (int q = 0; q < n; q++) { double a = Math.PI * 2 * (q + turn) / n; o[q] = new Vector2((float)Math.Sin(a), (float)Math.Cos(a)) * (float)r; }
            return o;
        }
    }

    /// Signs of a tile, collected for each 250 m of it.
    public sealed class SignPieces
    {
        readonly Dictionary<Vector2Int, SignKit> by = new Dictionary<Vector2Int, SignKit>();
        public readonly List<SignKit> All = new List<SignKit>();   // in the order in which they came

        public SignKit At(Vector2 at)
        {
            var k = new Vector2Int((int)Math.Floor(at.x / 250.0), (int)Math.Floor(at.y / 250.0));
            if (!by.TryGetValue(k, out var o)) { by[k] = o = new SignKit(); All.Add(o); }
            return o;
        }

        public IEnumerable<MeshParts> Meshes { get { foreach (var k in All) if (!k.Mesh.Empty) yield return k.Mesh; } }
    }
}
