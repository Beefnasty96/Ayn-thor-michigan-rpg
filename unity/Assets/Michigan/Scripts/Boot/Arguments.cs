using System;
using System.Globalization;
using UnityEngine;

namespace Michigan
{
    /// What the game was started with: the command line, or on Android the text extra "args" of the intent.
    public static class Arguments
    {
        static string[] all;

        static string[] All => all ??= Read();

        static string[] Read()
        {
#if UNITY_ANDROID && !UNITY_EDITOR
            try
            {
                using var player = new AndroidJavaClass("com.unity3d.player.UnityPlayer");
                using var activity = player.GetStatic<AndroidJavaObject>("currentActivity");
                using var intent = activity.Call<AndroidJavaObject>("getIntent");
                return (intent.Call<string>("getStringExtra", "args") ?? "").Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries);
            }
            catch (Exception e) { Debug.LogWarning("No arguments: " + e.Message); return Array.Empty<string>(); }
#else
            return Environment.GetCommandLineArgs();
#endif
        }

        public static bool Has(string name) => Array.IndexOf(All, name) >= 0;

        public static string Get(string name)
        {
            int i = Array.IndexOf(All, name);
            return i >= 0 && i + 1 < All.Length ? All[i + 1] : null;
        }

        /// Two numbers with a comma between them.
        public static bool Pair(string name, out float a, out float b)
        {
            a = b = 0;
            var p = Get(name)?.Split(',');
            return p != null && p.Length == 2 && float.TryParse(p[0], NumberStyles.Float, CultureInfo.InvariantCulture, out a)
                && float.TryParse(p[1], NumberStyles.Float, CultureInfo.InvariantCulture, out b);
        }
    }
}