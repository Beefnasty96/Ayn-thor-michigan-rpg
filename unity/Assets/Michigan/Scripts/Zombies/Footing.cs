using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// What the player walks on, and how loud that is (footing.gd). Every kind of ground and road has its own loudness; how fast somebody
    /// goes decides the rest. Floors of rooms come with the rooms, and the sound of the steps with the other sounds.
    public sealed class Footing
    {
        /// Metres at which a zombie hears somebody who goes so fast (m/s) over asphalt. Half of it through walls.
        static readonly (double speed, double far)[] pace = { (0.3, 0), (1.2, 2), (3.0, 5), (4.5, 7), (6.5, 11), (8.0, 14), (10.0, 17) };
        const double Sneaks = 0.3, Lands = 2.0, Ask = 0.2;     // so much of that when crouched; metres per m/s when coming down; seconds between two looks at the ground

        /// Times what asphalt has.
        public static readonly Dictionary<string, double> Loud = new Dictionary<string, double>
        {
            ["carpet"] = 0.35, ["moss"] = 0.50, ["sand"] = 0.55, ["needles"] = 0.60, ["lawn"] = 0.65, ["soil"] = 0.70, ["dirt"] = 0.80, ["rubber"] = 0.80, ["grass"] = 0.85, ["asphalt"] = 1.0, ["concrete"] = 1.05, ["mud"] = 1.10, ["rock"] = 1.10,
            ["tile"] = 1.25, ["brush"] = 1.30, ["wood"] = 1.35, ["crops"] = 1.40, ["marsh"] = 1.50, ["leaves"] = 1.60, ["old_wood"] = 1.60, ["gravel"] = 1.75, ["water"] = 1.80, ["stones"] = 1.90, ["metal"] = 2.0
        };
        /// By the numbers of GroundLayers.
        static readonly string[] ground =
        {
            "grass", "brush", "lawn", "lawn", "lawn", "grass", "brush", "dirt", "leaves", "leaves", "needles", "brush", "brush", "brush", "moss", "marsh", "sand", "sand", "stones", "stones", "rock", "dirt", "gravel", "mud",
            "needles", "soil", "crops", "crops", "crops", "crops", "grass", "asphalt", "concrete", "grass", "grass", "crops", "crops", "crops", "crops", "crops", "lawn", "lawn", "moss", "leaves", "grass", "needles", "moss", "leaves",
            "brush", "mud", "brush", "lawn", "marsh"
        };
        static readonly string[] drives = { "concrete", "concrete", "asphalt", "rock", "gravel", "dirt" };     // by DriveLook.Kind

        /// What a road is made of.
        public static string OfRoad(Road r)
        {
            if (r.Drive != null) return r.Drive.Kind < drives.Length ? drives[r.Drive.Kind] : "concrete";
            if (r.Boards || r.Bridge && r.Class is "footway" or "path" or "cycleway" or "bridleway" or "steps" && r.Bridge) return "wood";
            return r.Class switch { "track" or "path" or "bridleway" => "dirt", "rail" => "gravel", "footway" or "sidewalk" or "pedestrian" or "steps" => "concrete", _ => "asphalt" };
        }

        /// Metres at which steps are heard.
        public static double Reach(string what, double speed, bool low)
        {
            double far = pace[pace.Length - 1].far;
            if (speed <= pace[0].speed) far = pace[0].far;
            else for (int k = 0; k + 1 < pace.Length; k++) if (speed <= pace[k + 1].speed) { far = Shapes.Lerp(pace[k].far, pace[k + 1].far, (speed - pace[k].speed) / (pace[k + 1].speed - pace[k].speed)); break; }
            return far * Loud[what] * (low ? Sneaks : 1);
        }

        public string On { get; private set; } = "asphalt";    // what is under the feet now
        public double Heard { get; private set; }              // metres
        double wait, air, falls;

        /// Once a frame. Gives back how far somebody was heard who just came down, or 0.
        public double Tread(FirstPersonPlayer player, WorldStreamer world, double dt)
        {
            Heard = 0;
            if (player.Flying) { air = falls = wait = 0; return 0; }
            var v = player.Velocity; double speed = Math.Sqrt(v.x * v.x + v.z * v.z), far = 0;
            if (!player.OnGround) { air += dt; falls = Math.Max(falls, -v.y); if (air < 0.2) Heard = Reach(On, speed, player.Sneaking); return 0; }      // (over a bump it goes on)
            bool down = air > 0.2 && falls > 2.5; wait -= dt;
            if (down || wait <= 0 && speed > 0.2) { wait = Ask; On = UnderFeet(player.transform.position, world); }
            if (down) far = Lands * Math.Min(falls, 12) * Loud[On];
            air = falls = 0; Heard = Reach(On, speed, player.Sneaking);
            return far;
        }

        string UnderFeet(Vector3 feet, WorldStreamer world)
        {
            var w = world.ToWorld(feet);
            if (!world.SurfaceAt(w, feet.y + 0.5, out var s)) return On;
            if (world.WaterAt(w, out var wet) && wet.Level - feet.y > 0.06) return "water";
            if (Physics.Raycast(feet + Vector3.up * 0.4f, Vector3.down, out var hit, 1, ZombiePaths.Walls, QueryTriggerInteraction.Ignore))
            {
                if (hit.collider.gameObject.layer == Kit.BoardsLayer || hit.collider.name == "Boardwalks solid") return "wood";
            }
            return feet.y > s.Height + 0.25 ? "concrete" : world.GroundKind(w, feet.y + 0.5);      // on a roof or steps
        }

        /// Roads, paths, sidewalks, driveways and the ground at (u, v) of a tile.
        public static string Outdoors(TileData t, RideSurface ride, double u, double v, double from)
        {
            var here = new Vector2((float)u, (float)v); string road = ride.RoadAt(here, from);
            if (road != null) return road;
            if (StreetParking.LiftAt(ride.Edges, here) >= 0) return "asphalt";
            if (ride.Edges.PavedAt(here)) return "concrete";
            if (t.Yards != null) foreach (var k in t.Yards) if (k.On(here, FrontYards.OnWalk) || k.On(here, FrontYards.OnDrive)) return "concrete";
            int x = Math.Min(Math.Max((int)(u / 1000 * t.M), 0), t.M - 1), y = Math.Min(Math.Max((int)(v / 1000 * t.M), 0), t.M - 1), layer = t.Layers[y * t.M + x] & 63;
            return layer < ground.Length ? ground[layer] : "grass";
        }
    }
}
