using System;
using System.IO;
using System.IO.Compression;
using UnityEngine;

namespace Michigan
{
    /// The map data that comes with the game: the same files as in game/data of the Godot version (tiles, depths, farms,
    /// world.json). Safe on worker threads once Open() was called on the main one.
    public abstract class MapFiles
    {
        /// The whole file, or null if there is none.
        public abstract byte[] Bytes(string path);

        public string Text(string path)
        {
            var b = Bytes(path);
            return b == null ? null : System.Text.Encoding.UTF8.GetString(b);
        }

        /// In the editor straight from game/data, so that both versions always read the same files. The builds have them in
        /// StreamingAssets/map (Builds.cs puts them there), which on Android is inside of the APK.
        public static MapFiles Open()
        {
#if UNITY_EDITOR
            return new Folder(Path.GetFullPath(Path.Combine(Application.dataPath, "..", "..", "game", "data")));
#elif UNITY_ANDROID
            return new Archive(Application.dataPath, "assets/map/");
#else
            return new Folder(Path.Combine(Application.streamingAssetsPath, "map"));
#endif
        }

        sealed class Folder : MapFiles
        {
            readonly string root;
            public Folder(string root) { this.root = root; }
            public override byte[] Bytes(string path)
            {
                string p = Path.Combine(root, path);
                return File.Exists(p) ? File.ReadAllBytes(p) : null;
            }
        }

        /// A zip file that stays open. (An APK is one, too.) One thread at a time reads from it.
        public sealed class Archive : MapFiles, IDisposable
        {
            readonly ZipArchive zip; readonly string root;
            public Archive(string file, string root)
            {
                this.root = root;
                zip = new ZipArchive(new FileStream(file, FileMode.Open, FileAccess.Read, FileShare.Read, 1 << 16), ZipArchiveMode.Read);
            }

            public override byte[] Bytes(string path)
            {
                lock (zip)
                {
                    var e = zip.GetEntry(root + path);
                    if (e == null) return null;
                    var b = new byte[e.Length];
                    using (var s = e.Open()) Fill(s, b);
                    return b;
                }
            }

            public void Dispose() { lock (zip) zip.Dispose(); }
        }

        /// Reads until the buffer is full or the stream ends. Gives back how much there was.
        public static int Fill(Stream s, byte[] b)
        {
            int have = 0, n;
            while (have < b.Length && (n = s.Read(b, have, b.Length - have)) > 0) have += n;
            return have;
        }

        /// Unpacks what Godot calls COMPRESSION_DEFLATE: deflate with two bytes before it (zlib). null if the size isn't right.
        public static byte[] Inflate(byte[] b, int from, int length, int size)
        {
            if (length <= 2 || from + length > b.Length) return null;
            var o = new byte[size];
            using (var s = new DeflateStream(new MemoryStream(b, from + 2, length - 2), CompressionMode.Decompress))
                return Fill(s, o) == size ? o : null;
        }

        public static byte[] Gunzip(byte[] b)
        {
            using (var s = new GZipStream(new MemoryStream(b), CompressionMode.Decompress))
            using (var o = new MemoryStream(b.Length * 4)) { s.CopyTo(o); return o.ToArray(); }
        }
    }
}
