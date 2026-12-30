using UnityEngine;

namespace Michigan
{
    /// The light and the haze of the Godot game (main.gd _make_environment), handed to Shaders/Look.hlsl.
    public static class Look
    {
        // Colours as they are written in Godot.
        static readonly Color haze = new Color(0.70f, 0.77f, 0.85f), shade = new Color(0.56f, 0.57f, 0.60f);
        static readonly Color sky = new Color(0.52f, 0.66f, 0.83f);     // between its top and its horizon
        const float Ambient = 0.75f, SkyShare = 0.22f;                  // Underground.AMBIENT and SKY_SHARE
        const float HazeBegins = 900f;                                  // metres

        public const float SunEnergy = 1.45f;
        public static readonly Color SunColor = new Color(1f, 0.97f, 0.9f);
        public static readonly Vector3 SunAngles = new Vector3(42, 35, 0);   // Godot's (-42, -35, 0), north being +z here

        /// `see`: how far there is land; the haze hides where it ends.
        public static void Apply(float see)
        {
            Shader.SetGlobalVector("_HazeColor", haze.linear);
            Shader.SetGlobalVector("_Haze", new Vector4(Mathf.Min(HazeBegins, see * 0.7f), see, 0, 0));
            Shader.SetGlobalVector("_ShadeColor", shade.linear * (Ambient * (1 - SkyShare)));
            Shader.SetGlobalVector("_SkyLight", sky.linear * (Ambient * SkyShare));
        }
    }
}