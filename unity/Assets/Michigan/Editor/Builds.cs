using System;
using System.IO;
using UnityEditor;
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

        static void Build(BuildTarget target, string path)
        {
            var r = BuildPipeline.BuildPlayer(new BuildPlayerOptions { scenes = new[] { ProjectSetup.Scene }, target = target, locationPathName = path });
            Debug.Log($"BATCH build {r.summary.result}: {path}, {r.summary.totalTime.TotalSeconds:0} s, {r.summary.totalErrors} errors");
            if (r.summary.result != BuildResult.Succeeded) throw new Exception("The build " + r.summary.result);
        }
    }
}
