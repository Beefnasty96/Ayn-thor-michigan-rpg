using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// How deep the water really is (lake_beds.gd): surveyed depths, one file in data/depths per region of 32 x 32 tiles.
    /// The tiles themselves only have beds of a made up depth. Safe on worker threads.
    public sealed class LakeBeds
    {
        public const int OpenCells = 8;       // along the edge of a tile of open water
        const uint Magic = 0x3144494D;        // "MID1"
        const int Posts = 129;                // heights along the edge of a tile with land in it
        const double Below = 300;             // beds are counted from this far below the sea
        const int Row = 16;                   // bytes per tile in the list at the start
        const int OpenSize = 2 + (OpenCells + 1) * (OpenCells + 1) * 2;

        readonly MapFiles files;
        readonly Dictionary<Vector2Int, (byte[] file, byte[] open)> regions = new Dictionary<Vector2Int, (byte[], byte[])>();

        public LakeBeds(MapFiles files) { this.files = files; }

        (byte[] file, byte[] open) Region(Vector2Int r)
        {
            lock (regions)
            {
                if (regions.TryGetValue(r, out var known)) return known;
                if (regions.Count > 8) regions.Clear();
                byte[] b = files.Bytes($"depths/{r.x}_{r.y}.bin"), open = null;
                if (b != null && (b.Length <= 12 || BitConverter.ToUInt32(b, 0) != Magic)) b = null;
                if (b != null && BitConverter.ToUInt16(b, 6) > 0)
                    open = MapFiles.Inflate(b, 12 + BitConverter.ToUInt16(b, 4) * Row, (int)BitConverter.ToUInt32(b, 8), BitConverter.ToUInt16(b, 6) * OpenSize);
                return regions[r] = (b, open);
            }
        }

        static int Number(Vector2Int k, Vector2Int r) => (k.x - r.x * MapCatalog.Region) * MapCatalog.Region + k.y - r.y * MapCatalog.Region;

        /// Where the tile is in the list at the start of the file, or -1. The list is in order.
        static int Find(byte[] b, int want)
        {
            int lo = 0, hi = BitConverter.ToUInt16(b, 4) - 1;
            while (lo <= hi)
            {
                int mid = (lo + hi) >> 1, at = 12 + mid * Row, id = BitConverter.ToUInt16(b, at);
                if (id == want) return at;
                if (id < want) lo = mid + 1; else hi = mid - 1;
            }
            return -1;
        }

        /// Gives a tile its real beds. `sum` is what its heights in the file add up to: the depths belong to one version of
        /// the map and are left out on any other.
        public void Apply(TileData t, int sum)
        {
            var r = MapCatalog.RegionOf(t.Key);
            var b = Region(r).file;
            if (b == null || t.N != Posts - 1) return;
            int at = Find(b, Number(t.Key, r));
            if (at < 0 || BitConverter.ToUInt32(b, at + 4) != unchecked((uint)sum)) return;
            int count = BitConverter.ToUInt16(b, at + 2), low = (Posts * Posts + 7) / 8, high = low + count; // after a bit for every post
            var d = MapFiles.Inflate(b, (int)BitConverter.ToUInt32(b, at + 8), (int)BitConverter.ToUInt32(b, at + 12), high + count);
            if (d == null) return;
            // Decimetres above -Below, as steps from one post to the next: all low bytes, then all high ones.
            int v = 0, q = 0;
            for (int e = 0; e < low; e++)
                for (int bits = d[e], p = e * 8; bits != 0; bits >>= 1, p++)
                    if ((bits & 1) != 0)
                    {
                        v = (v + (d[low + q] | d[high + q] << 8)) & 0xFFFF;
                        t.Heights[p] = (float)(v * 0.1 - Below);
                        q++;
                    }
        }

        /// The bed of a tile of open water, or null if it isn't known.
        public float[] OpenBed(Vector2Int k, float level)
        {
            var r = MapCatalog.RegionOf(k);
            var all = Region(r).open;
            if (all == null) return null;
            int want = Number(k, r);
            for (int at = 0; at + OpenSize <= all.Length; at += OpenSize)
            {
                if (BitConverter.ToUInt16(all, at) != want) continue;
                var h = new float[(OpenCells + 1) * (OpenCells + 1)];
                for (int e = 0; e < h.Length; e++) h[e] = (float)(level - BitConverter.ToUInt16(all, at + 2 + e * 2) * 0.1);
                return h;
            }
            return null;
        }
    }
}
