using System;
using System.IO;
using System.IO.Compression;
using System.Text;
using Unity.Collections;
using Unity.Collections.LowLevel.Unsafe;
using Unity.Mathematics;
using UnityEngine;
using UnityEngine.Rendering;

namespace Michigan
{
    /// The moves of a zombie, in the order of Golden~/zombies.gd (by their names in the Godot game: "crawl_attack_l").
    public enum Move { Attack, Bite, Crawl, CrawlAttackL, CrawlAttackR, Die, DieBack, DieDown, FallDown, GetUpBack, GetUpFront, Hit, Hunt, Idle, JoltBack, JoltFront, KnockBack,
        Lie, LieBack, LimpL, LimpR, Lurch, Plod, Run, Stagger, Stare, Stumble, Thump, Tumble, Walk, ChaseA, ChaseB,
        ShuffleA, ShuffleB, ReachA, ReachB, RushA, RushB, Grab, SwipeL, SwipeR, Snap, RockL, RockR, RockBack, Reel }        // (the last two are new, see CHASES in Golden~/zombies.gd)

    /// Three rows of a place in space: dot(row, (point, 1)) is where the point goes.
    public struct Place
    {
        public float4 X, Y, Z;
        public float3 Point(float3 p) { var q = new float4(p, 1); return new float3(math.dot(X, q), math.dot(Y, q), math.dot(Z, q)); }
    }

    /// The bodies of the zombies as the Godot game dresses them, and where each of their bones is in every move, 30 times a second
    /// (Models/zombies.bytes, made by Golden~/zombies.gd). They face +Z, their feet are at 0.
    public sealed class ZombieModels : IDisposable
    {
        public const int Man = 0, Woman = 1, Big = 2, Bones = 37, MoveCount = 46; const int InFile = 32;      // (the rest are in ZombieMoves)
        public const float Rate = 30;
        const int PerCorner = 32;

        public struct MoveInfo { public int First, Frames; public float Long; public bool Loops; }      // First: the frame in Poses, times Bones

        /// A body, or a coarser version of it: drawn from so many metres on.
        public struct Shape { public float From; public int Triangles; }

        public sealed class Kind
        {
            public string Name; public float Hips; public string[] BoneNames, Themes, Outfits; public int[] Parents; public Place[] Rest;
            public Shape[][] Looks; public int[] FirstShape; internal int[] At;
            /// Size against someone 1.75 m tall.
            public float Tall => Hips / 0.942f;
            /// A bone by its name in the Godot game, and where it is at rest.
            public int Bone(string name) => Array.IndexOf(BoneNames, name);
            public float3 RestAt(int b) => new float3(Rest[b].X.w, Rest[b].Y.w, Rest[b].Z.w);
            /// From the body at rest to the bone's own space.
            public float3 ToBone(int b, float3 p) { var r = Rest[b]; p -= RestAt(b); return new float3(r.X.x * p.x + r.Y.x * p.y + r.Z.x * p.z, r.X.y * p.x + r.Y.y * p.y + r.Z.y * p.z, r.X.z * p.x + r.Y.z * p.y + r.Z.z * p.z); }
        }

        public readonly Kind[] Kinds;
        public NativeArray<Place> Poses;                   // what each bone does to the body at rest
        public NativeArray<MoveInfo> Moves;                // [kind * MoveCount + move]
        public NativeArray<float> From;                    // for each submesh: from how far on it is drawn
        public NativeArray<int2> Looks;                    // [kind * MostLooks + look]: the first submesh of a look, and how many
        public readonly int MostLooks, Shapes;
        public Mesh Mesh { get; private set; }

        /// A zombie loses detail when what is left out is smaller than this part of the picture's width at its distance: Godot's rule
        /// for 1920 pixels, a field of view of 75 degrees and Character.COARSE.
        const float Coarse = 0.22f * 1920 / 2.728f;

        public unsafe ZombieModels(NativeArray<byte> packed, bool draws)
        {
            // (Read bit by bit: in one piece it would be 30 MB of garbage.)
            // First the bones and moves, then each look for itself: how long it is, and it.
            file = packed; int next = 0; Stream from = null; var starts = new System.Collections.Generic.List<int>();
            void Part() { from?.Dispose(); int size = packed.ReinterpretLoad<int>(next); starts.Add(next); from = Unpack(packed, next); next += 4 + size; }
            Part();
            void Read(void* to, int count) { var rest = new Span<byte>(to, count); while (rest.Length > 0) { int n = from.Read(rest); if (n <= 0) throw new EndOfStreamException("Models/zombies.bytes ends too early"); rest = rest.Slice(n); } }
            int Int() { int v; Read(&v, 4); return v; }
            float Float() { float v; Read(&v, 4); return v; }
            string Text() { ushort n; Read(&n, 2); var s = new byte[n]; fixed (byte* p = s) Read(p, n); return Encoding.UTF8.GetString(s); }
            void More<T>(NativeList<T> to, int count) where T : unmanaged { int was = to.Length; to.ResizeUninitialized(was + count); Read(to.GetUnsafePtr() + was, count * sizeof(T)); }
            if (Int() != 0x325A494D) throw new InvalidDataException("Models/zombies.bytes is of another kind");   // "MIZ2"
            Kinds = new Kind[Int()];
            Moves = new NativeArray<MoveInfo>(Kinds.Length * MoveCount, Allocator.Persistent);
            var poses = new NativeList<Place>(Kinds.Length * 1500 * Bones, Allocator.Temp);
            var corners = new NativeList<byte>(1 << 24, Allocator.Temp); var index = new NativeList<byte>(1 << 23, Allocator.Temp);
            var subs = new System.Collections.Generic.List<SubMeshDescriptor>(); var froms = new System.Collections.Generic.List<float>();
            for (int k = 0; k < Kinds.Length; k++)
            {
                var kind = Kinds[k] = new Kind { Name = Text(), Hips = Float() };
                if (Int() != Bones) throw new InvalidDataException(kind.Name + " has other bones");
                kind.BoneNames = new string[Bones]; kind.Parents = new int[Bones]; kind.Rest = new Place[Bones];
                for (int b = 0; b < Bones; b++) { kind.BoneNames[b] = Text(); kind.Parents[b] = Int(); Place p; Read(&p, sizeof(Place)); kind.Rest[b] = p; }
                if (Int() != InFile) throw new InvalidDataException(kind.Name + " has other moves");
                for (int m = 0; m < InFile; m++)
                {
                    if (Text().Replace("_", "") != ((Move)m).ToString().ToLowerInvariant()) throw new InvalidDataException(kind.Name + ": its moves are in another order");
                    var info = new MoveInfo { First = poses.Length, Long = Float(), Loops = Int() == 1, Frames = Int() };
                    More(poses, info.Frames * Bones);
                    Moves[k * MoveCount + m] = info;
                }
                ZombieMoves.Add(kind, poses, Moves, k * MoveCount);
                kind.Looks = new Shape[Int()][]; kind.FirstShape = new int[kind.Looks.Length]; kind.Themes = new string[kind.Looks.Length]; kind.Outfits = new string[kind.Looks.Length];
                for (int l = 0; l < kind.Looks.Length; l++) { kind.Themes[l] = Text(); kind.Outfits[l] = Text(); }
            }
            foreach (var kind in Kinds)
            {
                kind.At = new int[kind.Looks.Length];
                for (int l = 0; l < kind.Looks.Length; l++)
                {
                    Part(); kind.At[l] = starts[starts.Count - 1]; int count = Int(), first = corners.Length / PerCorner;
                    More(corners, count * PerCorner);
                    kind.Looks[l] = new Shape[Int()]; kind.FirstShape[l] = subs.Count;
                    for (int s = 0; s < kind.Looks[l].Length; s++)
                    {
                        float far = Float() * Coarse; int n = Int();
                        subs.Add(new SubMeshDescriptor(index.Length / 2, n) { baseVertex = first, firstVertex = first, vertexCount = count, bounds = new Bounds(Vector3.up, Vector3.one * 3) });
                        froms.Add(far); kind.Looks[l][s] = new Shape { From = far, Triangles = n / 3 };
                        More(index, n * 2);
                    }
                }
                MostLooks = Math.Max(MostLooks, kind.Looks.Length);
            }
            from.Dispose(); Shapes = subs.Count;
            Poses = new NativeArray<Place>(poses.AsArray(), Allocator.Persistent);
            From = new NativeArray<float>(froms.ToArray(), Allocator.Persistent);
            Looks = new NativeArray<int2>(Kinds.Length * MostLooks, Allocator.Persistent);
            for (int k = 0; k < Kinds.Length; k++) for (int l = 0; l < Kinds[k].Looks.Length; l++) Looks[k * MostLooks + l] = new int2(Kinds[k].FirstShape[l], Kinds[k].Looks[l].Length);
            if (draws)
            {
                // One mesh for all of them, so that the chip's corners and triangles stay bound from one body to the next.
                const MeshUpdateFlags quick = MeshUpdateFlags.DontValidateIndices | MeshUpdateFlags.DontRecalculateBounds | MeshUpdateFlags.DontResetBoneBounds | MeshUpdateFlags.DontNotifyMeshUsers;
                Mesh = new Mesh { name = "Zombies", hideFlags = HideFlags.DontSave };
                Mesh.SetVertexBufferParams(corners.Length / PerCorner, new VertexAttributeDescriptor(VertexAttribute.Position), new VertexAttributeDescriptor(VertexAttribute.TexCoord0, VertexAttributeFormat.Float16, 2),
                    new VertexAttributeDescriptor(VertexAttribute.TexCoord1, VertexAttributeFormat.Float16, 2), new VertexAttributeDescriptor(VertexAttribute.TexCoord2, VertexAttributeFormat.UNorm8, 4),
                    new VertexAttributeDescriptor(VertexAttribute.TexCoord3, VertexAttributeFormat.UInt8, 4), new VertexAttributeDescriptor(VertexAttribute.TexCoord4, VertexAttributeFormat.UNorm8, 4));
                Mesh.SetVertexBufferData(corners.AsArray(), 0, 0, corners.Length, 0, quick);
                Mesh.SetIndexBufferParams(index.Length / 2, IndexFormat.UInt16);
                Mesh.SetIndexBufferData(index.AsArray(), 0, 0, index.Length, quick);
                Mesh.SetSubMeshes(subs, quick);
                Mesh.bounds = new Bounds(Vector3.up, Vector3.one * 3);
                Mesh.UploadMeshData(true);
            }
        }

        readonly NativeArray<byte> file;                   // (it belongs to the asset)
        static unsafe Stream Unpack(NativeArray<byte> b, int at) => new BufferedStream(new GZipStream(new UnmanagedMemoryStream((byte*)b.GetUnsafeReadOnlyPtr() + at + 4, b.ReinterpretLoad<int>(at)), CompressionMode.Decompress), 1 << 16);

        /// One body with its clothes, all corners and triangles, to change it.
        public unsafe Wardrobe.Sheet SheetOf(int kind, int look)
        {
            using var from = Unpack(file, Kinds[kind].At[look]); void Read(byte[] to) { for (int got = 0; got < to.Length;) { int n = from.Read(to, got, to.Length - got); if (n <= 0) throw new EndOfStreamException(); got += n; } } int Int() { var b = new byte[4]; Read(b); return BitConverter.ToInt32(b, 0); }
            var s = new Wardrobe.Sheet(); var c = new byte[Int() * PerCorner]; Read(c); fixed (byte* p = c) for (int k = 0; k < c.Length / PerCorner; k++) s.Corners.Add(((Wardrobe.Corner*)p)[k]); Int(); Int(); var i = new byte[Int() * 2]; Read(i); for (int k = 0; k < i.Length; k += 2) s.Index.Add(BitConverter.ToUInt16(i, k)); return s;      // (how many versions there are, from how far on the first one)
        }

        /// A bone by its name in the Godot game ("head"), or -1.
        public int Bone(string name) => Array.IndexOf(Kinds[0].BoneNames, name);

        public void Dispose()
        {
            Poses.Dispose(); Moves.Dispose(); From.Dispose(); Looks.Dispose();
            if (Mesh) UnityEngine.Object.DestroyImmediate(Mesh);
        }
    }
}
