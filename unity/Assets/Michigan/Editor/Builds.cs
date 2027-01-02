using System;
using System.IO;
using System.Linq;
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Build.Reporting;
using UnityEngine;

namespace Michigan.EditorTools
{
    /// Builds the game into unity/Build:   run-unity.ps1 BuildWindows | BuildAndroid
    public static class Builds
    {
        static string Unity => Directory.GetParent(Application.dataPath).FullName;

        public static void Windows() => Batch.Guard("windows", () =>
            Build(BuildTarget.StandaloneWindows64, Path.Combine(Unity, "Build/Windows/MichiganUnity.exe")));

        public static void Android() => Batch.Guard("android", () =>
        {
            // The same sideload key as the Godot release. The passwords are only set for this run and never saved.
            string key = Path.Combine(Directory.GetParent(Unity).FullName, "android", "sideload.keystore");
            bool own = File.Exists(key);
            PlayerSettings.Android.useCustomKeystore = own;
            if (own)
            {
                PlayerSettings.Android.keystoreName = key;
                PlayerSettings.Android.keystorePass = "sideload";
                PlayerSettings.Android.keyaliasName = "sideload";
                PlayerSettings.Android.keyaliasPass = "sideload";
            }
            Debug.Log("BATCH android signs with " + (own ? "android/sideload.keystore" : "the debug key"));
            EditorUserBuildSettings.buildAppBundle = false;
            try { Build(BuildTarget.Android, Path.Combine(Unity, "Build/MichiganUnity.apk")); }
            finally
            {
                // The path is only right on this PC, so don't leave it in the settings.
                PlayerSettings.Android.useCustomKeystore = false;
                PlayerSettings.Android.keystoreName = ""; PlayerSettings.Android.keyaliasName = "";
                AssetDatabase.SaveAssets();
            }
        });

        /// Puts the parts of game/data that this version reads into StreamingAssets/map of the build, without a copy in the project.
        sealed class MapData : BuildPlayerProcessor
        {
            static readonly string[] parts = { "tiles", "depths", "farms", "streets", "people", "signs", "addresses", "apartments", "world.json", "trees.bin", "trees.json",
                "allmart.json", "weijer.json", "speedball.json", "mcfatface.json", "clownbitch.json", "tacoshell.json", "burgerqueen.json", "weed_shops.json", "gun_pawn.json", "dealers.json", "vulvalean.json", "malls.json", "stadiums.json", "hospitals.json", "justice", "schools", "hotels", "fire", "base", "airports" };   // (for Sites)
            public override void PrepareForBuild(BuildPlayerContext context)
            {
                string data = Path.Combine(Directory.GetParent(Unity).FullName, "game", "data");
                foreach (string p in parts)
                {
                    string from = Path.Combine(data, p);
                    if (!File.Exists(from) && !Directory.Exists(from)) throw new BuildFailedException("Map data is missing: " + from);
                    context.AddAdditionalPathToStreamingAssets(from, "map/" + p);
                }
            }
        }

        static void Build(BuildTarget target, string path)
        {
            // Unity leaves out pictures it could not make for this kind of device, without a word, and what uses them is drawn grey.
            foreach (string p in AssetDatabase.GetDependencies(ProjectSetup.Scene, true).Where(p => p.EndsWith(".sheet")))
            {
                if (AssetDatabase.LoadAssetAtPath<Texture2DArray>(p) == null) { Debug.Log("BATCH pictures again: " + p); AssetDatabase.ImportAsset(p, ImportAssetOptions.ForceUpdate | ImportAssetOptions.ForceSynchronousImport); FileUtil.DeleteFileOrDirectory("Library/PlayerDataCache"); }    // (or it would take the data of the last build)
                var t = AssetDatabase.LoadAssetAtPath<Texture2DArray>(p);
                if (t == null) throw new Exception(p + " could not be imported for " + target);
                Debug.Log($"BATCH pictures {Path.GetFileName(p)}: {t.width} x {t.height} x {t.depth}, {t.format}, {t.mipmapCount} sizes");
            }
            var r = BuildPipeline.BuildPlayer(new BuildPlayerOptions { scenes = new[] { ProjectSetup.Scene }, target = target, locationPathName = path });
            Debug.Log($"BATCH build {r.summary.result}: {path}, {r.summary.totalTime.TotalSeconds:0} s, {r.summary.totalErrors} errors");
            if (r.summary.result != BuildResult.Succeeded) throw new Exception("The build " + r.summary.result);
        }
    }
}
