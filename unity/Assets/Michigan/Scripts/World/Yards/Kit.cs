using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// The small things that stand outside in great numbers: panels of fences (fence_kit.gd) and the parts of gutters, decks, steps and
    /// power poles (trim_kit.gd). Every kind is one mesh of 1 x 1 which Fence.shader stretches to its length and height, so that posts and
    /// boards keep their size. Here are their numbers; KitShapes makes the meshes, Kits draws them.
    public static class Kit
    {
        // Fences, as in tools/streets.py; the last ones are only round prisons.
        public const int Chain = 0, Privacy = 1, Picket = 2, Iron = 3, Rail = 4, Wire = 5, Vinyl = 6, Wall = 7, Stone = 8, Hedge = 9, Guard = 10, Jersey = 11, Razor = 12, Rampart = 13;
        public const int Fences = 14, Gate = 14, Trim = 28;             // Gate + kind: a gate of that kind
        public const int Gutter = Trim, Spout = Trim + 1, Planks = Trim + 2, Sheet = Trim + 3, Post = Trim + 4, RailWood = Trim + 5, RailMetal = Trim + 6, Step = Trim + 7, Pole = Trim + 8,
            Arm = Trim + 9, Knob = Trim + 10, Can = Trim + 11, Mast = Trim + 12, Meter = Trim + 13, Block = Trim + 14, Slab = Trim + 15;
        public const int Yard = Trim + 16, YardKinds = 40, Count = Yard + YardKinds;     // Yard + what stands in yards (YardKit)
        public const int Mailbox = 0, BrickMailbox = 1, Cart = 2, Bin = 3, Hydrant = 4, Lamp = 5, PathLight = 6, Flagpole = 7, Flag = 8, Gnome = 9, Flamingo = 10, Goose = 11, Birdbath = 12, Orb = 13, Bench = 14,
            Chair = 15, Tricycle = 16, Ball = 17, Hoop = 18, ForSale = 19, YardSign = 20, Barrow = 21, Hose = 22, Boulder = 23, Pebble = 24, Well = 25, Wheel = 26, Tank = 27, Woodpile = 28, Cooler = 29, Pot = 30,
            Bush = 31, Box = 32, Cone = 33, Hosta = 34, Flowers = 35, TallGrass = 36, Edge = 37, Weed = 38, Dandelion = 39;

        public static readonly double[] Length = { 3.0, 2.4, 2.4, 2.4, 3.0, 3.6, 2.4, 3.0, 2.4, 2.0, 3.8, 3.0, 3.0, 6.0 };
        public static readonly int[] GateOf = { Chain, Privacy, Picket, Iron, Rail, Wire, Vinyl, Iron, Iron, Iron, Rail, Rail, Chain, Iron };
        static readonly float[] view = { 190, 380, 230, 200, 230, 150, 380, 420, 300, 380, 420, 420, 420, 1100 };
        static readonly float[] trimView = { 240, 150, 170, 240, 200, 130, 130, 150, 620, 400, 170, 420, 170, 90, 200, 170 };

        static readonly float[] yardView = { 120, 130, 110, 80, 110, 160, 45, 260, 130, 50, 60, 50, 70, 50, 90, 80, 60, 45, 170, 110, 80, 70, 45, 90, 38, 130, 80, 200, 110, 90, 60, 110, 110, 130, 50, 60, 70, 60, 26, 26 };
        static readonly HashSet<int> yardShadow = new HashSet<int> { Mailbox, BrickMailbox, Cart, Lamp, Flagpole, Bench, Chair, Hoop, ForSale, Well, Tank, Woodpile, Cooler, Bush, Box, Cone, Hydrant, Wheel };

        /// Hidden farther away than this from the middle of its piece of the tile.
        public static float View(int kind) => kind >= Yard ? yardView[kind - Yard] + 87.5f : (kind >= Trim ? trimView[kind - Trim] : view[kind % Gate]) + 140;
        public static bool Shadow(int kind) => kind >= Yard ? yardShadow.Contains(kind - Yard) : kind < Trim ? kind % Gate != Wire : kind == Gutter || kind == Planks || kind == Sheet || kind == Post || kind == RailWood || kind == Step || kind == Pole || kind == Can || kind == Block;
        /// Bullets, looks and hands go through these.
        public static bool Open(int kind) => kind == Chain || kind == Picket || kind == Iron || kind == Rail || kind == Wire || kind == Razor;
        /// Thin wood and plastic: bullets go through and lose some speed.
        public static bool Boards(int kind) => kind == Privacy || kind == Vinyl;

        public const int SeeThroughLayer = 8, BoardsLayer = 9;      // of the solid ones among Open and Boards

        public const double Up = 1;               // some parts are made this much higher: the shader draws dirt on what is at the bottom
        public const double Strip = 0.9;          // a strip of a deck's floor: six boards
        public const int Pieces = 4;              // a tile has 4 x 4

        /// Places with a fence, so that no trees stand in them.
        public static Vector2Int Cell(Vector2 p) { p /= 1.4f; return new Vector2Int((int)Math.Floor(p.x), (int)Math.Floor(p.y)); }

        /// A number that is the same for a place in every tile that sees it (YardFences._hash).
        public static long Hash(TileData t, Vector2 p, int salt = 0) =>
            Hashes.Of(Shapes.Round((t.Key.x * 1000.0 + p.x) * 5), Shapes.Round(((t.Key.y + 1) * 1000.0 - p.y) * 5), salt);
        public static double Share(long rnd, int k) => ((rnd >> (k * 5 % 24)) & 1023) / 1023.0;
    }

    /// One of them: where its x, y and z go (z to the south, as in the tile), and what the shader needs.
    public struct KitPart
    {
        public Vector3 X, Y, Z, At;               // X: along it, Y: up, Z: to its front
        public Vector4 More;                      // length, height, metres from the start, 1 at the end (or how deep)
        public Color Tint;                        // alpha: the layer of its surface
    }

    /// Collects the parts of a tile, and what stops people. Places are (u, height, v): v to the south.
    public sealed class KitParts
    {
        public readonly Dictionary<Vector2Int, List<KitPart>> List = new Dictionary<Vector2Int, List<KitPart>>();   // (kind, piece of the tile)
        /// Triangles. Boards: bullets go through and lose some speed. Open: railings and thin fences: they go right through, and people can climb over.
        public readonly List<Vector3> Solid = new List<Vector3>(), Boards = new List<Vector3>(), Open = new List<Vector3>();

        static int Clamp(int x) => x < 0 ? 0 : x > Kit.Pieces - 1 ? Kit.Pieces - 1 : x;

        public void Enter(int kind, int piece, KitPart p)
        {
            var key = new Vector2Int(kind, piece);
            if (!List.TryGetValue(key, out var l)) List[key] = l = new List<KitPart>();
            l.Add(p);
        }

        static int Piece(double x, double y) { double s = 1000.0 / Kit.Pieces; return Clamp((int)Math.Floor((float)(x / s))) + Clamp((int)Math.Floor((float)(y / s))) * Kit.Pieces; }

        static float Dice(Vector3 a) { double x = ((double)a.x + a.z) * 0.37; return (float)((x - Math.Floor(x)) * 3); }

        /// A part whose x runs from a to b (also uphill), `high` tall. side: where its z points.
        public void Put(int kind, Vector3 a, Vector3 b, double high, Vector3 side, Color tint, double deep = 1)
        {
            if (Dot(Cross(b - a, Vector3.up), side) < 0) (a, b) = (b, a);         // or its faces would look inwards
            var d = b - a;
            Enter(kind, Piece((float)((float)(a.x + b.x) * 0.5f), (float)((float)(a.z + b.z) * 0.5f)), new KitPart
            {
                X = d, Y = new Vector3(0, (float)high, 0), Z = side, At = a, More = new Vector4(Length(d), (float)high, Dice(a), (float)deep), Tint = tint
            });
        }

        /// A part at one place. tip: which way its height goes, if not straight up.
        public void Stand(int kind, Vector3 at, double high, Vector3 side, Color tint) => Stand(kind, at, high, side, tint, Vector3.up);
        public void Stand(int kind, Vector3 at, double high, Vector3 side, Color tint, Vector3 tip) => Enter(kind, Piece(at.x, at.z), new KitPart
        {
            X = Unit(Cross(tip, side)), Y = tip * (float)high, Z = side, At = at, More = new Vector4(1, (float)high, Dice(at), 1), Tint = tint
        });

        // Half as wide and as deep as those that one runs into, and how high.
        static readonly Dictionary<int, Vector3> solids = new Dictionary<int, Vector3>
        {
            [Kit.Mailbox] = new Vector3(0.08f, 1.2f, 0.22f), [Kit.BrickMailbox] = new Vector3(0.27f, 1.45f, 0.27f), [Kit.Cart] = new Vector3(0.29f, 1.08f, 0.34f), [Kit.Bin] = new Vector3(0.2f, 0.36f, 0.3f),
            [Kit.Hydrant] = new Vector3(0.14f, 0.78f, 0.14f), [Kit.Lamp] = new Vector3(0.09f, 2.2f, 0.09f), [Kit.Flagpole] = new Vector3(0.07f, 3, 0.07f), [Kit.Birdbath] = new Vector3(0.2f, 0.8f, 0.2f),
            [Kit.Bench] = new Vector3(0.72f, 0.46f, 0.26f), [Kit.Chair] = new Vector3(0.34f, 0.42f, 0.36f), [Kit.Hoop] = new Vector3(0.1f, 2.6f, 0.1f), [Kit.ForSale] = new Vector3(0.08f, 1.8f, 0.08f),
            [Kit.Boulder] = new Vector3(0.42f, 0.5f, 0.36f), [Kit.Well] = new Vector3(0.62f, 1, 0.62f), [Kit.Wheel] = new Vector3(0.6f, 1.1f, 0.08f), [Kit.Tank] = new Vector3(1.5f, 1.35f, 0.5f),
            [Kit.Woodpile] = new Vector3(1.2f, 1, 0.25f), [Kit.Cooler] = new Vector3(0.38f, 0.8f, 0.38f), [Kit.Pot] = new Vector3(0.17f, 0.4f, 0.17f), [Kit.Barrow] = new Vector3(0.3f, 0.5f, 0.6f),
            [Kit.Bush] = new Vector3(0.3f, 0.6f, 0.3f), [Kit.Box] = new Vector3(0.34f, 0.7f, 0.34f), [Kit.Cone] = new Vector3(0.3f, 1.3f, 0.3f)
        };

        /// May something solid stand here, this wide (half)? See YardGates.
        public Func<Vector2, float, bool> Allows;

        /// Something in a yard (kind: from Kit.Mailbox on), its front towards `way`. which: what makes it different from others (0 to 1), -1: by its place.
        /// (A tile has 8 x 8 pieces of these.)
        public void Thing(int kind, Vector3 at, Vector2 way, Color tint, double size = 1, double wide = 1, double tall = 1, double which = -1)
        {
            int Of(double x) => Math.Min(Math.Max((int)(x / 1000 * 8), 0), 7);
            if (Allows != null && solids.TryGetValue(kind, out var room) && !Allows(new Vector2(at.x, at.z), Math.Max(room.x * (float)(size * wide), room.z * (float)size))) return;
            float x = (float)(size * wide), y = (float)(size * tall), z = (float)size; double own = (double)at.x * 0.37 + (double)at.z * 0.71;
            tint.a = (float)(which >= 0 ? which : own - Math.Floor(own));
            Enter(Kit.Yard + kind, Of(at.z) * 8 + Of(at.x), new KitPart { X = new Vector3(way.y * x, 0, -way.x * x), Y = new Vector3(0, y, 0), Z = new Vector3(way.x * z, 0, way.y * z), At = at, Tint = tint });
            if (!solids.TryGetValue(kind, out var half)) return;
            Vector3 f = new Vector3(way.x, 0, way.y) * (float)(half.z * size), s = new Vector3(way.y, 0, -way.x) * (float)((double)(float)(half.x * size) * wide), low = Vector3.down * 0.1f, up = new Vector3(0, (float)((double)(float)(half.y * size) * tall), 0);
            var q = new[] { at - s - f, at + s - f, at + s + f, at - s + f };
            for (int k = 0; k < 4; k++)
            {
                Vector3 a = q[k] + low, b = q[(k + 1) % 4] + low;
                Solid.Add(a); Solid.Add(a + up); Solid.Add(b + up); Solid.Add(a); Solid.Add(b + up); Solid.Add(b);
            }
            Solid.Add(q[0] + up); Solid.Add(q[1] + up); Solid.Add(q[2] + up); Solid.Add(q[0] + up); Solid.Add(q[2] + up); Solid.Add(q[3] + up);
        }

        public static void Face(List<Vector3> to, Vector3 a, Vector3 b, Vector3 c, Vector3 d) { to.Add(a); to.Add(b); to.Add(c); to.Add(a); to.Add(c); to.Add(d); }

        /// An upright face from a to b, from `low` to `high` over their heights.
        public void Upright(Vector3 a, Vector3 b, double low, double high, bool thin = false)
        {
            Vector3 l = Vector3.up * (float)low, h = Vector3.up * (float)high;
            Face(thin ? Open : Solid, a + l, a + h, b + h, b + l);
        }

        // Godot's Vector3, which rounds after every step.
        public static float Dot(Vector3 a, Vector3 b) => (float)((float)((float)(a.x * b.x) + (float)(a.y * b.y)) + (float)(a.z * b.z));
        public static float Length(Vector3 a) => (float)Math.Sqrt(Dot(a, a));
        public static Vector3 Unit(Vector3 a) { float l = Dot(a, a); if (l == 0) return Vector3.zero; l = (float)Math.Sqrt(l); return new Vector3(a.x / l, a.y / l, a.z / l); }
        public static Vector3 Cross(Vector3 a, Vector3 b) => new Vector3((float)((float)(a.y * b.z) - (float)(a.z * b.y)), (float)((float)(a.z * b.x) - (float)(a.x * b.z)), (float)((float)(a.x * b.y) - (float)(a.y * b.x)));
        public static Vector3 Lerp(Vector3 a, Vector3 b, double f) { float g = (float)f; return new Vector3(a.x + (b.x - a.x) * g, a.y + (b.y - a.y) * g, a.z + (b.z - a.z) * g); }
        public static Vector3 V3(Vector2 p, double y) => new Vector3(p.x, (float)y, p.y);
        /// rotated() around the vertical
        public static Vector3 Turned(Vector3 v, double angle) { float c = (float)Math.Cos((float)angle), s = (float)Math.Sin((float)angle); return new Vector3(c * v.x + s * v.z, v.y, c * v.z - s * v.x); }
    }
}
