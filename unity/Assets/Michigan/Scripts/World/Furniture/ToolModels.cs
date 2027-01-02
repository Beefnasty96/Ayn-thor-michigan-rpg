// Made from tool_models.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public static class ToolModels
    {
        /// Models of the tools in CarTools, for whatever draws them: lists and floors (ItemMaker), tool boards, benches and carts (VulvaleanMaker).
        /// Each lies on its flat side around (0, 0, 0), what is long along x, few faces and plain colors.
        public static readonly Col STEEL = St.NICKEL;
        public static readonly Col SHINY = St.CHROME;
        public static readonly Col DARK = new Col(0.12, 0.12, 0.13, K.PLASTIC / 255.0);
        public static readonly Col IRON = new Col(0.24, 0.24, 0.26, K.STEEL / 255.0);
        public static readonly Col RED = new Col(0.72, 0.11, 0.08, K.ENAMEL / 255.0);
        public static readonly Col YELLOW = new Col(0.92, 0.72, 0.10, K.PLASTIC / 255.0);
        public static readonly Col WOOD = new Col(0.60, 0.42, 0.24, K.PLASTIC / 255.0);
        public static readonly Col SCREEN = new Col(0.42, 0.56, 0.44, K.ENAMEL / 255.0);
        public static readonly Col[] COLORS = new[] { new Col(0.72, 0.11, 0.08), new Col(0.92, 0.66, 0.10), new Col(0.14, 0.32, 0.62), new Col(0.16, 0.44, 0.26), new Col(0.88, 0.42, 0.10) };
        /// Those that hang on boards, and how far they reach up and down there, in meters.
        public static readonly Dictionary<string, double> HANG = new Dictionary<string, double> { ["adjustable_wrench"] = 0.26, ["breaker_bar"] = 0.60, ["torque_wrench"] = 0.48, ["rubber_mallet"] = 0.34, ["hacksaw"] = 0.44, ["caliper_tool"] = 0.24, ["spring_compressor"] = 0.36, ["pipe_cutter"] = 0.34, ["glass_cups"] = 0.32, ["slim_jim"] = 0.60, ["trim_tool"] = 0.24, ["wrench"] = 0.26, ["pliers"] = 0.20, ["hammer"] = 0.32, ["screwdriver"] = 0.24, ["jumper_cables"] = 0.36 };
        public static Col Color(int v, int skin = K.PLASTIC)
        {
            return new Col(COLORS[PosMod(v, COLORS.Size())], skin / 255.0);
        }
        /// Draws a tool. c: the color of its handle.
        public static void Draw(FurnitureKit m, string id, Col c)
        {
            switch (id)
            {
                case "wrench": Wrench(m, 0.24, 0.0); break;
                case "pliers":
                {
                    foreach (double s in new double[] { -1.0, 1.0 })
                    {
                        m.Rod(new V3(-0.10, 0.012, s * 0.032), new V3(0.03, 0.012, -s * 0.004), 0.010, c, 5);
                        m.Rod(new V3(0.03, 0.012, -s * 0.004), new V3(0.09, 0.012, s * 0.007), 0.010, STEEL, 5);
                    }
                    break;
                }
                case "hammer":
                {
                    m.Rod(new V3(-0.15, 0.016, 0), new V3(0.12, 0.016, 0), 0.013, c, 6);
                    m.Box(0.11, 0.145, 0.002, 0.032, -0.05, 0.055, IRON);
                    break;
                }
                case "screwdriver":
                {
                    m.Rod(new V3(-0.12, 0.014, 0), new V3(-0.02, 0.014, 0), 0.014, c, 6);
                    m.Rod(new V3(-0.02, 0.014, 0), new V3(0.12, 0.014, 0), 0.0045, SHINY, 5);
                    break;
                }
                case "adjustable_wrench":
                {
                    m.Soft(-0.125, 0.07, 0, 0.012, -0.011, 0.011, 0.003, c);
                    m.Soft(0.06, 0.105, 0, 0.016, -0.026, 0.026, 0.004, STEEL);
                    m.Box(0.10, 0.135, 0, 0.014, 0.010, 0.026, STEEL);
                    m.Box(0.10, 0.130, 0, 0.012, -0.018, -0.004, SHINY);
                    m.Rod(new V3(0.082, 0.017, -0.012), new V3(0.082, 0.017, 0.010), 0.005, SHINY, 6);
                    break;
                }
                case "wrench_set":
                {
                    // A roll of cloth laid open.
                    m.Soft(-0.17, 0.17, 0, 0.006, -0.15, 0.15, 0.002, new Col(c, K.CLOTH / 255.0));
                    m.Box(-0.17, 0.17, 0.006, 0.010, 0.03, 0.15, new Col(c.Darkened(0.25), K.CLOTH / 255.0));
                    for (int k = 0; k < 7; k++)
                    {
                        var l = 0.13 + 0.021 * k;
                        m.Inside(new Xf(new Basis(V3.Up, Math.PI * 0.5), new V3(-0.14 + k * 0.046, 0.007, 0.13 - l * 0.5)), () => Wrench(m, l - 0.03, 0.0));
                    }
                    break;
                }
                case "screwdriver_set":
                {
                    m.Box(-0.15, 0.15, 0, 0.018, -0.125, 0.125, DARK);
                    for (int k = 0; k < 6; k++)
                    {
                        var x = -0.12 + k * 0.048;
                        m.Rod(new V3(x, 0.026, 0.115), new V3(x, 0.026, 0.02), k % 2 == 0 ? 0.013 : 0.010, k < 4 ? c : YELLOW, 6);
                        m.Rod(new V3(x, 0.024, 0.02), new V3(x, 0.024, -0.11 + 0.012 * k), 0.004, SHINY, 5);
                    }
                    break;
                }
                case "breaker_bar":
                {
                    m.Rod(new V3(-0.29, 0.016, 0), new V3(-0.15, 0.016, 0), 0.015, c, 7);
                    m.Rod(new V3(-0.15, 0.016, 0), new V3(0.25, 0.016, 0), 0.010, SHINY, 7);
                    m.Box(0.24, 0.295, 0.003, 0.029, -0.015, 0.015, SHINY);
                    m.Box(0.262, 0.286, 0.026, 0.046, -0.010, 0.010, SHINY);
                    break;
                }
                case "torque_wrench":
                {
                    m.Rod(new V3(-0.235, 0.018, 0), new V3(-0.09, 0.018, 0), 0.017, DARK, 8);
                    m.Rod(new V3(-0.09, 0.018, 0), new V3(-0.07, 0.018, 0), 0.018, c, 8);
                    m.Rod(new V3(-0.07, 0.018, 0), new V3(0.18, 0.018, 0), 0.012, SHINY, 8);
                    m.Turned(0.205, 0, new[] { new V2(0.026, 0.004), new V2(0.030, 0.010), new V2(0.030, 0.026), new V2(0.024, 0.032), new V2(0, 0.032) }, 10, SHINY);
                    m.Box(0.195, 0.215, 0.030, 0.048, -0.010, 0.010, SHINY);
                    break;
                }
                case "rubber_mallet":
                {
                    m.Rod(new V3(-0.17, 0.034, 0), new V3(0.12, 0.034, 0), 0.014, WOOD, 7);
                    m.Rod(new V3(0.13, 0.034, -0.055), new V3(0.13, 0.034, 0.055), 0.034, DARK, 10);
                    break;
                }
                case "hacksaw":
                {
                    m.Bar(new[] { new V3(-0.09, 0.012, -0.005), new V3(-0.09, 0.012, -0.085), new V3(0.20, 0.012, -0.085), new V3(0.21, 0.012, -0.005) }, 0.008, SHINY, 6);
                    m.Box(-0.10, 0.215, 0.011, 0.013, -0.008, 0.008, STEEL);
                    m.Bar(new[] { new V3(-0.09, 0.014, 0.01), new V3(-0.19, 0.014, 0.025), new V3(-0.21, 0.014, -0.055), new V3(-0.09, 0.014, -0.075) }, 0.013, c, 6);
                    break;
                }
                case "pipe_cutter":
                {
                    m.Rod(new V3(-0.17, 0.014, 0.015), new V3(0.03, 0.014, 0.012), 0.013, c, 6);
                    m.Rod(new V3(-0.17, 0.014, -0.035), new V3(0.03, 0.014, -0.012), 0.013, c, 6);
                    m.Box(0.02, 0.07, 0.002, 0.028, -0.024, 0.024, IRON);
                    var ring = new List<V3>();
                    for (int k = 0; k < 11; k++)
                    {
                        var t = -2.5 + 5.0 * k / 10.0;
                        ring.Add(new V3(0.115 + Math.Cos(t) * 0.05, 0.014, Math.Sin(t) * 0.05));
                    }
                    m.Bar(ring, 0.010, STEEL, 5);
                    break;
                }
                case "bottle_jack":
                {
                    m.Soft(-0.065, 0.065, 0, 0.022, -0.055, 0.055, 0.004, IRON);
                    m.Turned(-0.012, 0, new[] { new V2(0.044, 0.022), new V2(0.046, 0.030), new V2(0.046, 0.150), new V2(0.036, 0.165), new V2(0.022, 0.166) }, 10, new Col(c, K.ENAMEL / 255.0));
                    m.Turned(-0.012, 0, new[] { new V2(0.018, 0.160), new V2(0.018, 0.192), new V2(0.026, 0.194), new V2(0.026, 0.206), new V2(0, 0.206) }, 9, SHINY);
                    m.Rod(new V3(0.047, 0.022, 0), new V3(0.047, 0.100, 0), 0.012, new Col(c, K.ENAMEL / 255.0), 7);
                    m.Rod(new V3(0.040, 0.095, 0), new V3(0.115, 0.125, 0), 0.008, STEEL, 6);
                    break;
                }
                case "floor_jack":
                {
                    var paint = new Col(c, K.ENAMEL / 255.0);
                    foreach (double s in new double[] { -1.0, 1.0 })
                    {
                        m.Box(-0.27, 0.27, 0.045, 0.125, s * 0.105 - 0.012, s * 0.105 + 0.012, paint);
                        foreach (double x in new double[] { -0.23, 0.23 }) m.Rod(new V3(x, 0.045, s * 0.118), new V3(x, 0.045, s * 0.152), x > 0.0 ? 0.045 : 0.036, IRON, 10);
                    }
                    m.Box(-0.24, 0.05, 0.065, 0.135, -0.055, 0.055, IRON);
                    m.Post(new V3(0.0, 0.10, 0), new V2(0.04, 0.05), new V3(0.21, 0.145, 0), new V2(0.035, 0.04), paint);
                    m.Turned(0.21, 0, new[] { new V2(0.050, 0.140), new V2(0.056, 0.170), new V2(0.046, 0.172), new V2(0, 0.160) }, 10, DARK);
                    m.Rod(new V3(-0.24, 0.12, 0), new V3(-0.66, 0.30, 0), 0.015, SHINY, 7);
                    m.Rod(new V3(-0.54, 0.249, 0), new V3(-0.68, 0.309, 0), 0.020, DARK, 7);
                    break;
                }
                case "caliper_tool":
                {
                    m.Bar(new[] { new V3(0.105, 0.014, 0.05), new V3(0.105, 0.014, -0.05), new V3(-0.03, 0.014, -0.05), new V3(-0.03, 0.014, 0.05) }, 0.012, new Col(c, K.ENAMEL / 255.0), 6);
                    m.Rod(new V3(-0.115, 0.014, 0.05), new V3(0.06, 0.014, 0.05), 0.008, SHINY, 6);
                    m.Rod(new V3(0.055, 0.014, 0.05), new V3(0.067, 0.014, 0.05), 0.024, SHINY, 10);
                    m.Rod(new V3(-0.115, 0.014, 0.005), new V3(-0.115, 0.014, 0.095), 0.006, SHINY, 6);
                    break;
                }
                case "spring_compressor":
                {
                    foreach (double s in new double[] { -1.0, 1.0 })
                    {
                        m.Rod(new V3(-0.18, 0.018, s * 0.05), new V3(0.17, 0.018, s * 0.05), 0.010, SHINY, 6);
                        m.Rod(new V3(-0.185, 0.018, s * 0.05), new V3(-0.165, 0.018, s * 0.05), 0.017, SHINY, 6);
                        foreach (double x in new double[] { -0.10, 0.12 })
                        {
                            m.Box(x - 0.02, x + 0.02, 0.002, 0.034, s * 0.05 - 0.018, s * 0.05 + 0.018, new Col(c, K.ENAMEL / 255.0));
                            m.Bar(new[] { new V3(x, 0.03, s * 0.05), new V3(x, 0.062, s * 0.056), new V3(x + (x < 0.0 ? 0.022 : -0.022), 0.060, s * 0.060) }, 0.009, IRON, 5);
                        }
                    }
                    break;
                }
                case "glass_cups":
                {
                    foreach (double x in new double[] { -0.10, 0.10 })
                    {
                        m.Turned(x, 0, new[] { new V2(0.058, 0), new V2(0.060, 0.008), new V2(0.034, 0.022), new V2(0.030, 0.045), new V2(0, 0.047) }, 12, DARK);
                    }
                    m.Bar(new[] { new V3(-0.10, 0.045, 0), new V3(-0.075, 0.072, 0), new V3(0.075, 0.072, 0), new V3(0.10, 0.045, 0) }, 0.013, c, 7);
                    foreach (double s in new double[] { -1.0, 1.0 }) m.Box(s * 0.10 - 0.012, s * 0.10 + 0.012, 0.045, 0.056, -0.006, 0.042, c);
                    break;
                }
                case "trim_tool":
                {
                    for (int k = 0; k < 3; k++)
                    {
                        var z = -0.032 + k * 0.032;
                        m.Box(-0.11, 0.06, 0, 0.007, z - 0.011, z + 0.011, c);
                        m.Post(new V3(0.06, 0, z), new V2(0.001, 0.011), new V3(0.105, 0.012, z), new V2(0.001, 0.007 + 0.003 * k), c.Lightened(0.08));
                        m.Post(new V3(0.075, 0.001, z), new V2(0.018, 0.011), new V3(0.075, 0.007, z), new V2(0.016, 0.009), c);
                    }
                    break;
                }
                case "multimeter":
                {
                    m.Soft(-0.085, 0.085, 0, 0.034, -0.044, 0.044, 0.008, YELLOW);
                    m.Soft(-0.074, 0.074, 0.030, 0.038, -0.036, 0.036, 0.004, DARK);
                    m.Flat(0.026, 0.066, -0.028, 0.028, 0.0392, SCREEN);
                    m.Turned(-0.012, 0, new[] { new V2(0.019, 0.037), new V2(0.018, 0.046), new V2(0, 0.046) }, 10, IRON);
                    m.Box(-0.026, 0.0, 0.046, 0.048, -0.002, 0.002, new Col(0.9, 0.9, 0.88, K.PLASTIC / 255.0));
                    foreach (double s in new double[] { -1.0, 1.0 })
                    {
                        var w = s > 0.0 ? RED : DARK;
                        m.Bar(new[] { new V3(-0.060, 0.038, s * 0.016), new V3(-0.095, 0.030, s * 0.020), new V3(-0.12, 0.005, s * 0.045), new V3(-0.05, 0.005, s * 0.075) }, 0.003, w, 4);
                        m.Rod(new V3(-0.05, 0.007, s * 0.075), new V3(0.04, 0.007, s * 0.066), 0.007, w, 6);
                        m.Rod(new V3(0.04, 0.007, s * 0.066), new V3(0.07, 0.007, s * 0.063), 0.0018, SHINY, 4);
                    }
                    break;
                }
                case "scan_tool":
                {
                    m.Soft(-0.10, 0.10, 0, 0.030, -0.052, 0.052, 0.010, c);
                    m.Soft(-0.055, 0.082, 0.026, 0.034, -0.042, 0.042, 0.004, DARK);
                    m.Flat(-0.012, 0.072, -0.034, 0.034, 0.0352, SCREEN);
                    for (int k = 0; k < 4; k++)
                    {
                        m.Box(-0.046 + (k / 2) * 0.016, -0.034 + (k / 2) * 0.016, 0.034, 0.038, -0.022 + (k % 2) * 0.026, -0.006 + (k % 2) * 0.026, new[] { RED, SCREEN, YELLOW, IRON }[k]);
                    }
                    m.Bar(new[] { new V3(0.10, 0.014, 0), new V3(0.14, 0.008, 0.01), new V3(0.13, 0.008, 0.075), new V3(0.0, 0.008, 0.085), new V3(-0.05, 0.008, 0.085) }, 0.005, DARK, 5);
                    m.Box(-0.095, -0.05, 0, 0.018, 0.068, 0.102, DARK);
                    break;
                }
                case "jumper_cables":
                {
                    for (int q = 0; q < 2; q++)
                    {
                        var w = q == 0 ? RED : DARK;
                        var loop = new List<V3>();
                        for (int k = 0; k < 25; k++)
                        {
                            var t = Tau * k / 12.0;
                            loop.Add(new V3(Math.Cos(t) * (0.125 - 0.012 * q), 0.010 + 0.0085 * (k / 12) * 1.6 + 0.010 * q, Math.Sin(t) * (0.115 - 0.012 * q)));
                        }
                        m.Bar(loop, 0.0075, w, 5);
                        foreach (double s in new double[] { -1.0, 1.0 })
                        {
                            var z = (q == 0 ? 0.035 : -0.035);
                            var x = s * 0.14;
                            m.Rod(new V3(s * 0.112, 0.024, z * 0.6), new V3(x + s * 0.012, 0.014, z), 0.0075, w, 5);
                            m.Post(new V3(x + s * 0.012, 0.004, z), new V2(0.004, 0.009), new V3(x + s * 0.075, 0.004, z + 0.010), new V2(0.008, 0.006), w);
                            m.Box(Math.Min(x + s * 0.01, x + s * 0.07), Math.Max(x + s * 0.01, x + s * 0.07), 0.0, 0.018, z - 0.012, z + 0.012, w);
                            m.Box(Math.Min(x + s * 0.07, x + s * 0.105), Math.Max(x + s * 0.07, x + s * 0.105), 0.002, 0.014, z - 0.009, z + 0.009, new Col(0.72, 0.42, 0.22, K.BRUSHED / 255.0));
                        }
                    }
                    break;
                }
                case "jump_pack":
                {
                    m.Soft(-0.11, 0.11, 0, 0.15, -0.05, 0.05, 0.012, c);
                    m.Box(-0.095, 0.095, 0.035, 0.115, 0.050, 0.053, DARK);
                    m.Front(-0.06, -0.01, 0.06, 0.09, 0.0540, SCREEN);
                    m.Rod(new V3(0.045, 0.075, 0.050), new V3(0.045, 0.075, 0.064), 0.015, RED, 9);
                    m.Bar(new[] { new V3(-0.07, 0.148, 0), new V3(-0.06, 0.182, 0), new V3(0.06, 0.182, 0), new V3(0.07, 0.148, 0) }, 0.011, DARK, 6);
                    foreach (double s in new double[] { -1.0, 1.0 })
                    {
                        var w = s > 0.0 ? RED : DARK;
                        m.Box(Math.Min(s * 0.110, s * 0.130), Math.Max(s * 0.110, s * 0.130), 0.045, 0.125, -0.012, 0.012, w);
                        m.Bar(new[] { new V3(s * 0.12, 0.045, 0), new V3(s * 0.135, 0.015, 0), new V3(s * 0.105, 0.010, 0) }, 0.006, w, 5);
                    }
                    break;
                }
                case "slim_jim":
                {
                    m.Box(-0.29, 0.29, 0, 0.0025, -0.013, 0.013, SHINY);
                    m.Box(-0.29, -0.235, 0, 0.0028, 0.011, 0.024, SHINY);
                    m.Box(0.20, 0.30, 0, 0.010, -0.017, 0.017, c);
                    break;
                }
                case "tire_pump":
                {
                    m.Box(-0.115, 0.115, 0, 0.010, -0.045, 0.045, IRON);
                    m.Turned(0, 0, new[] { new V2(0.024, 0.010), new V2(0.022, 0.016), new V2(0.022, 0.400), new V2(0.026, 0.402), new V2(0.026, 0.420), new V2(0, 0.420) }, 9, new Col(c, K.ENAMEL / 255.0));
                    m.Rod(new V3(0, 0.42, 0), new V3(0, 0.475, 0), 0.006, SHINY, 6);
                    m.Rod(new V3(-0.10, 0.485, 0), new V3(0.10, 0.485, 0), 0.014, DARK, 7);
                    m.Bar(new[] { new V3(0.022, 0.03, 0), new V3(0.07, 0.05, 0.02), new V3(0.075, 0.22, 0.02), new V3(0.05, 0.34, 0.01), new V3(0.026, 0.36, 0) }, 0.006, DARK, 5);
                    break;
                }
                case "tire_plugs":
                {
                    m.Soft(-0.085, 0.085, 0, 0.028, -0.055, 0.055, 0.006, c);
                    m.Box(-0.076, 0.076, 0.028, 0.031, -0.046, 0.046, DARK);
                    for (int k = 0; k < 4; k++)
                    {
                        m.Rod(new V3(-0.066, 0.034, -0.036 + k * 0.011), new V3(0.004, 0.034, -0.036 + k * 0.011), 0.004, new Col(0.34, 0.20, 0.12, K.PLASTIC / 255.0), 5);
                    }
                    foreach (double x in new double[] { 0.026, 0.058 })
                    {
                        m.Rod(new V3(x, 0.036, 0.040), new V3(x, 0.036, -0.030), 0.003, SHINY, 5);
                        m.Rod(new V3(x - 0.014, 0.038, 0.036), new V3(x + 0.014, 0.038, 0.036), 0.007, RED, 6);
                    }
                    break;
                }
            }
        }
        /// A wrench with an open and a ring end, w long.
        static void Wrench(FurnitureKit m, double l, double y)
        {
            var k = l / 0.24;
            m.Box(-l * 0.5, l * 0.42, y, y + 0.007 * k, -0.009 * k, 0.009 * k, STEEL);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                m.Box(-l * 0.5 - 0.024 * k, -l * 0.5 + 0.004 * k, y, y + 0.009 * k, s * 0.014 * k - 0.007 * k, s * 0.014 * k + 0.007 * k, STEEL);
            }
            m.Turned(l * 0.5, 0, new[] { new V2(0.010 * k, y), new V2(0.020 * k, y), new V2(0.020 * k, y + 0.010 * k), new V2(0.010 * k, y + 0.010 * k), new V2(0.010 * k, y) }, 8, STEEL);
        }
        /// On a board at x, y (its middle), z in front of it, its head up.
        public static Xf Hung(double x, double y, double z)
        {
            return new Xf(new Basis(V3.Up, V3.Back, V3.Right), new V3(x, y, z));
        }
    }
}
