using System;
using System.Globalization;
using System.IO;
using UnityEditor;
using UnityEditor.AssetImporters;
using UnityEngine;

namespace Michigan.EditorTools
{
    /// A texture array from a sheet of pictures that have gaps (leaves, plants, signs): NAME.sheet says how many pictures there are side by
    /// side and below each other (and "repeat", "raw"), NAME_color.bytes is a JPEG of their colours and NAME_gaps.bytes a PNG of what is there of them.
    /// Unity cannot read the Godot game's WebP files; Golden~/sheets.gd takes them apart into these two.
    [ScriptedImporter(6, "sheet")]
    public sealed class PictureSheet : ScriptedImporter
    {
        public override void OnImportAsset(AssetImportContext ctx)
        {
            string stem = Path.Combine(Path.GetDirectoryName(ctx.assetPath), Path.GetFileNameWithoutExtension(ctx.assetPath)).Replace('\\', '/');
            string[] size = File.ReadAllText(ctx.assetPath).Split(new[] { ' ', '\r', '\n' }, StringSplitOptions.RemoveEmptyEntries);
            int across = int.Parse(size[0], CultureInfo.InvariantCulture), down = int.Parse(size[1], CultureInfo.InvariantCulture);
            bool repeat = Array.IndexOf(size, "repeat") > 1, raw = Array.IndexOf(size, "raw") > 1;      // raw: numbers as they are, for shaders that mix them in sRGB
            ctx.DependsOnSourceAsset(stem + "_color.bytes"); ctx.DependsOnSourceAsset(stem + "_gaps.bytes");
            Texture2D color = new Texture2D(2, 2, TextureFormat.RGB24, false), gaps = new Texture2D(2, 2, TextureFormat.R8, false);
            if (!color.LoadImage(File.ReadAllBytes(stem + "_color.bytes")) || !gaps.LoadImage(File.ReadAllBytes(stem + "_gaps.bytes"))) throw new Exception(stem + ": a picture cannot be read");
            Color32[] c = color.GetPixels32(), g = gaps.GetPixels32();
            int w = color.width / across, h = color.height / down, all = color.width;
            if (gaps.width != color.width || gaps.height != color.height) throw new Exception(stem + ": its two pictures are not of the same size");
            bool android = ctx.selectedBuildTarget == BuildTarget.Android;
            var format = android ? TextureFormat.ASTC_4x4 : TextureFormat.BC7;
            var o = new Texture2DArray(w, h, across * down, format, true, raw) { name = Path.GetFileName(stem), wrapMode = repeat ? TextureWrapMode.Repeat : TextureWrapMode.Clamp, filterMode = FilterMode.Bilinear, anisoLevel = 1 };
            var pixels = new Color32[w * h];
            for (int k = 0; k < across * down; k++)
            {
                // The first picture is at the top left. Row 0 of a picture is its lowest one here, so v runs up.
                int x0 = k % across * w, y0 = (down - 1 - k / across) * h;
                for (int y = 0; y < h; y++)
                for (int x = 0; x < w; x++) { var p = c[(y0 + y) * all + x0 + x]; p.a = g[(y0 + y) * all + x0 + x].r; pixels[y * w + x] = p; }
                var one = new Texture2D(w, h, TextureFormat.RGBA32, true, raw);
                one.SetPixels32(pixels); one.Apply(true);
                for (int mip = 0; mip < one.mipmapCount; mip++)
                {
                    // Each on its own, as Unity only compresses all of them at once if the sides are powers of two. Blocks are 4 x 4.
                    int mw = Math.Max(w >> mip, 1), mh = Math.Max(h >> mip, 1), fw = (mw + 3) / 4 * 4, fh = (mh + 3) / 4 * 4;
                    var from = one.GetPixels32(mip); var to = new Color32[fw * fh];
                    for (int y = 0; y < fh; y++) for (int x = 0; x < fw; x++) to[y * fw + x] = from[Math.Min(y, mh - 1) * mw + Math.Min(x, mw - 1)];
                    var part = new Texture2D(fw, fh, TextureFormat.RGBA32, false, raw);
                    part.SetPixels32(to); part.Apply(false);
                    EditorUtility.CompressTexture(part, format, TextureCompressionQuality.Normal);
                    if (part.format != format) throw new Exception(stem + " cannot be compressed");
                    o.SetPixelData(part.GetRawTextureData<byte>(), mip, k);
                    DestroyImmediate(part);
                }
                DestroyImmediate(one);
            }
            DestroyImmediate(color); DestroyImmediate(gaps);
            o.Apply(false, true);
            ctx.AddObjectToAsset("pictures", o); ctx.SetMainObject(o);
        }
    }
}
