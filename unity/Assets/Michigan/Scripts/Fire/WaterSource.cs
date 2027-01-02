using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Where water comes from. New, the old game had none; the numbers that decide are here.
    public sealed class WaterSource
    {
        /// Taps run for the first 10 hours of play. A water heater in a cellar then still has its 40 gallons (5,120 oz). Both are safe to drink; lakes and rivers have to be boiled.
        public const double TapsRun = 10 * 3600, Heater = 5120;
        /// What was taken out of each water heater, by its name; see ThingsKept.
        public static readonly Dictionary<string, double> Taken = new Dictionary<string, double>();

        public string Name, Key = "", What; public Vector3 At; public bool Raw => What == "open";
        public double Left => What == "tap" ? Food.Clock < TapsRun ? double.MaxValue : 0 : What == "heater" ? Math.Max(Heater - (Taken.TryGetValue(Key, out double t) ? t : 0), 0) : double.MaxValue;
        public bool Runs => Left > 0.05;
        public void Take(double oz) { if (What == "heater") Taken[Key] = (Taken.TryGetValue(Key, out double t) ? t : 0) + oz; }
        public string Says() => What == "tap" ? Runs ? "The water still runs" : "The water has stopped running everywhere" : What == "heater" ? FormattableString.Invariant($"{Left / 128:0.0} of 40 gallons left in the tank") : "As much as you want, but boil it before you drink it";
    }
}
