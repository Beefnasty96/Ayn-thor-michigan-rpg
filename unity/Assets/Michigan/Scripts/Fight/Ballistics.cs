using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// How a bullet slows down and drops, in air and in flesh (ballistics.gd). SI units throughout.
    public static class Ballistics
    {
        public const double Fps = 0.3048, Yard = 0.9144, Gravity = 9.80665, Air = 1.225, Sound = 340.3, Grain = 0.00006479891, Psi = 703.07; public const string Common = "ammo_45";
        const double Flesh = 1040, FleshDrag = 0.35, FleshHold = 1.836e6, Push = 0.5 * Flesh * FleshDrag;

        /// Drag of the G1 standard projectile by Mach number.
        static readonly double[] mach = { 0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.55, 0.6, 0.7, 0.725, 0.75, 0.775, 0.8, 0.825, 0.85, 0.875, 0.9, 0.925, 0.95, 0.975, 1, 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.8, 2, 2.2, 2.5, 2.8, 3, 3.5 },
            drag = { 0.2629, 0.2487, 0.2344, 0.2214, 0.2104, 0.2032, 0.2020, 0.2034, 0.2165, 0.2230, 0.2313, 0.2417, 0.2546, 0.2706, 0.2901, 0.3136, 0.3415, 0.3734, 0.4084, 0.4448, 0.4805, 0.5883, 0.6393, 0.6589, 0.6625, 0.6573, 0.6474, 0.6210, 0.5934, 0.5685, 0.5397, 0.5211, 0.5133, 0.5040 };
        static readonly Dictionary<string, double> wide = new Dictionary<string, double>();

        public static double G1(double m) { for (int i = 1; i < mach.Length; i++) if (m <= mach[i]) return drag[i - 1] + (drag[i] - drag[i - 1]) * (m - mach[i - 1]) / (mach[i] - mach[i - 1]); return drag[drag.Length - 1]; }
        public static double Mass(string load) => Guns.Loads[load].Grains * Grain;
        static Vector3 Pull(Vector3 v, double bc) { double speed = v.magnitude; return v * (float)-(Air * Math.PI / 8 * G1(speed / Sound) / (bc * Psi) * speed) + Vector3.down * (float)Gravity; }

        /// Moves a bullet on. Small shot slows down too fast for one step.
        public static void Step(ref Vector3 p, ref Vector3 v, double dt, string load)
        {
            double bc = Guns.Loads[load].Bc; int parts = Math.Clamp((int)Math.Ceiling(v.magnitude * dt / 7 * 0.05 / bc), 1, 8); float t = (float)(dt / parts);
            for (int k = 0; k < parts; k++) { var mid = v + Pull(v, bc) * (t * 0.5f); p += mid * t; v += Pull(mid, bc) * t; }
        }

        /// Where a level shot is after so many metres: how long it takes, how far it dropped, how fast it still is.
        public static (double time, double drop, double speed) Level(double metres, double speed, string load)
        {
            Vector3 p = Vector3.zero, v = new Vector3((float)speed, 0, 0); double t = 0; while (p.x < metres && t < 10) { Step(ref p, ref v, 0.0005, load); t += 0.0005; } return (t, -p.y, v.magnitude);
        }
        /// How far the barrel points above the line of sight, in radians, for a gun sighted in at so many metres with its sights so high above the barrel.
        public static double Elevation(double height, double metres, double speed, string load) => (Level(metres, speed, load).drop + height) / metres;

        /// How wide it is in flesh, which follows from how deep it goes into gelatin.
        static double Across(string load)
        {
            if (wide.TryGetValue(load, out double w)) return w; var l = Guns.Loads[load]; double v = l.Fps * Fps; return wide[load] = Mass(load) / (2 * Push * l.Gel * 0.0254) * Math.Log(1 + Push * v * v / FleshHold);
        }
        /// Speed left after going through so much flesh. 0: it stopped inside.
        public static double ThroughFlesh(double speed, double thick, string load) { double hold = FleshHold / Push; return Math.Sqrt(Math.Max((speed * speed + hold) * Math.Exp(-2 * Push * Across(load) * thick / Mass(load)) - hold, 0)); }
        /// How far into flesh it gets at this speed.
        public static double Depth(double speed, string load) => Mass(load) / (2 * Push * Across(load)) * Math.Log(1 + Push * speed * speed / FleshHold);
        public static double Energy(double speed, string load) => 0.5 * Mass(load) * speed * speed;
    }
}
