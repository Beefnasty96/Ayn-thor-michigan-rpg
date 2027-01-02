using System.Collections.Generic;

namespace Michigan
{
    /// Letters as lines, thick ones: each a list of lines through points (x, y, x, y ...) in a box of 1 by 1, y up (Godot: SchoolMaker.GLYPHS).
    public static class StrokeLetters
    {
        public static readonly Dictionary<string, double[][]> GLYPHS = new Dictionary<string, double[][]>
        {
            ["A"] = new double[][] { new double[] { 0, 0, 0, 0.8, 0.22, 1, 0.78, 1, 1, 0.8, 1, 0 }, new double[] { 0, 0.42, 1, 0.42 } }, ["B"] = new double[][] { new double[] { 0, 0, 0.78, 0, 1, 0.16, 1, 0.36, 0.8, 0.52, 0, 0.52 }, new double[] { 0.8, 0.52, 0.96, 0.66, 0.96, 0.86, 0.76, 1, 0, 1, 0, 0 } },
            ["C"] = new double[][] { new double[] { 1, 0.24, 0.76, 0, 0.24, 0, 0, 0.22, 0, 0.78, 0.24, 1, 0.76, 1, 1, 0.76 } }, ["D"] = new double[][] { new double[] { 0, 0, 0.7, 0, 1, 0.26, 1, 0.74, 0.7, 1, 0, 1, 0, 0 } }, ["E"] = new double[][] { new double[] { 1, 0, 0, 0, 0, 1, 1, 1 }, new double[] { 0, 0.5, 0.8, 0.5 } },
            ["F"] = new double[][] { new double[] { 0, 0, 0, 1, 1, 1 }, new double[] { 0, 0.5, 0.8, 0.5 } }, ["G"] = new double[][] { new double[] { 1, 0.76, 0.76, 1, 0.24, 1, 0, 0.78, 0, 0.22, 0.24, 0, 0.76, 0, 1, 0.22, 1, 0.48, 0.58, 0.48 } }, ["H"] = new double[][] { new double[] { 0, 0, 0, 1 }, new double[] { 1, 0, 1, 1 }, new double[] { 0, 0.5, 1, 0.5 } },
            ["I"] = new double[][] { new double[] { 0.5, 0, 0.5, 1 }, new double[] { 0.15, 0, 0.85, 0 }, new double[] { 0.15, 1, 0.85, 1 } }, ["J"] = new double[][] { new double[] { 0, 0.24, 0.24, 0, 0.7, 0, 0.94, 0.24, 0.94, 1 } }, ["K"] = new double[][] { new double[] { 0, 0, 0, 1 }, new double[] { 1, 1, 0.1, 0.46 }, new double[] { 0.34, 0.6, 1, 0 } }, ["L"] = new double[][] { new double[] { 0, 1, 0, 0, 1, 0 } },
            ["M"] = new double[][] { new double[] { 0, 0, 0, 1, 0.5, 0.4, 1, 1, 1, 0 } }, ["N"] = new double[][] { new double[] { 0, 0, 0, 1, 1, 0, 1, 1 } }, ["O"] = new double[][] { new double[] { 0.24, 0, 0.76, 0, 1, 0.22, 1, 0.78, 0.76, 1, 0.24, 1, 0, 0.78, 0, 0.22, 0.24, 0 } },
            ["P"] = new double[][] { new double[] { 0, 0, 0, 1, 0.76, 1, 1, 0.82, 1, 0.6, 0.76, 0.42, 0, 0.42 } }, ["Q"] = new double[][] { new double[] { 0.24, 0, 0.76, 0, 1, 0.22, 1, 0.78, 0.76, 1, 0.24, 1, 0, 0.78, 0, 0.22, 0.24, 0 }, new double[] { 0.6, 0.3, 1, -0.06 } },
            ["R"] = new double[][] { new double[] { 0, 0, 0, 1, 0.76, 1, 1, 0.82, 1, 0.62, 0.76, 0.46, 0, 0.46 }, new double[] { 0.5, 0.46, 1, 0 } }, ["S"] = new double[][] { new double[] { 0, 0.2, 0.24, 0, 0.76, 0, 1, 0.18, 1, 0.38, 0.76, 0.52, 0.24, 0.52, 0, 0.66, 0, 0.84, 0.24, 1, 0.76, 1, 1, 0.82 } },
            ["T"] = new double[][] { new double[] { 0.5, 0, 0.5, 1 }, new double[] { 0, 1, 1, 1 } }, ["U"] = new double[][] { new double[] { 0, 1, 0, 0.22, 0.24, 0, 0.76, 0, 1, 0.22, 1, 1 } }, ["V"] = new double[][] { new double[] { 0, 1, 0.5, 0, 1, 1 } }, ["W"] = new double[][] { new double[] { 0, 1, 0.2, 0, 0.5, 0.62, 0.8, 0, 1, 1 } }, ["X"] = new double[][] { new double[] { 0, 0, 1, 1 }, new double[] { 0, 1, 1, 0 } },
            ["Y"] = new double[][] { new double[] { 0, 1, 0.5, 0.5, 1, 1 }, new double[] { 0.5, 0.5, 0.5, 0 } }, ["Z"] = new double[][] { new double[] { 0, 1, 1, 1, 0, 0, 1, 0 } }, ["0"] = new double[][] { new double[] { 0.24, 0, 0.76, 0, 1, 0.22, 1, 0.78, 0.76, 1, 0.24, 1, 0, 0.78, 0, 0.22, 0.24, 0 } }, ["1"] = new double[][] { new double[] { 0.2, 0.8, 0.5, 1, 0.5, 0 }, new double[] { 0.15, 0, 0.85, 0 } },
            ["2"] = new double[][] { new double[] { 0, 0.8, 0.24, 1, 0.76, 1, 1, 0.8, 1, 0.62, 0, 0, 1, 0 } }, ["3"] = new double[][] { new double[] { 0, 0.82, 0.24, 1, 0.76, 1, 1, 0.8, 0.8, 0.52, 1, 0.24, 0.76, 0, 0.24, 0, 0, 0.18 } }, ["4"] = new double[][] { new double[] { 0.8, 0, 0.8, 1, 0, 0.32, 1, 0.32 } },
            ["5"] = new double[][] { new double[] { 1, 1, 0, 1, 0, 0.56, 0.76, 0.56, 1, 0.38, 1, 0.2, 0.76, 0, 0, 0 } }, ["6"] = new double[][] { new double[] { 1, 0.84, 0.76, 1, 0.24, 1, 0, 0.78, 0, 0.22, 0.24, 0, 0.76, 0, 1, 0.2, 1, 0.38, 0.76, 0.54, 0, 0.54 } }, ["7"] = new double[][] { new double[] { 0, 1, 1, 1, 0.36, 0 } },
            ["8"] = new double[][] { new double[] { 0.24, 0.52, 0, 0.7, 0, 0.84, 0.24, 1, 0.76, 1, 1, 0.84, 1, 0.7, 0.76, 0.52, 0.24, 0.52, 0, 0.34, 0, 0.18, 0.24, 0, 0.76, 0, 1, 0.18, 1, 0.34, 0.76, 0.52 } },
            ["9"] = new double[][] { new double[] { 0, 0.16, 0.24, 0, 0.76, 0, 1, 0.22, 1, 0.78, 0.76, 1, 0.24, 1, 0, 0.8, 0, 0.62, 0.24, 0.46, 1, 0.46 } }, ["-"] = new double[][] { new double[] { 0.15, 0.45, 0.85, 0.45 } }, ["/"] = new double[][] { new double[] { 0, 0, 1, 1 } }, ["."] = new double[][] { new double[] { 0.4, 0.04, 0.6, 0.04 } }, ["'"] = new double[][] { new double[] { 0.5, 0.75, 0.5, 1 } },
            ["&"] = new double[][] { new double[] { 1, 0, 0.2, 0.74, 0.34, 1, 0.62, 1, 0.74, 0.8, 0, 0.3, 0.2, 0, 0.6, 0, 1, 0.44 } },
        };
    }
}
