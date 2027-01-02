using System.Collections.Generic;
using System.IO;
using System.Linq;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// No library has more than 1,000 books (Chris), and they stand all over its shelves.
    public class LibraryTests
    {
        [Test]
        public void NoLibraryHasMoreThanAThousandBooks()
        {
            FurnishTests.Ready(); FloorPlanner.AsGodot = false; var said = new List<string>(); var files = MapFiles.Open(); List<Vector2Int> keys; int libraries = 0, most = 0; var wrong = new List<string>();
            using (var catalog = new MapCatalog(files, Path.Combine(Application.temporaryCachePath, "ride-test"), false)) keys = DoorTests.Keys(catalog);
            try
            {
                foreach (var key in keys)
                {
                    var t = RoomTests.Load(key);
                    for (int b = 0; b < t.Mesh.Plans.Length; b++)
                    {
                        var plan = t.Mesh.Plans[b]; if (plan == null || plan.Kind != "library" && !plan.Units.Exists(u => u.Kind == "library")) continue;
                        Librarian.AsBefore = true; var before = Count(Make(t, b), $"{key.x}_{key.y}_{b}"); Librarian.AsBefore = false; var clock = System.Diagnostics.Stopwatch.StartNew(); var o = Make(t, b); var now = Count(o, $"{key.x}_{key.y}_{b}"); if (o == null) continue;
                        libraries++; most = Mathf.Max(most, now.all); string line = $"{key.x}_{key.y}_{b}: {before.all} -> {now.all} books ({now.shelves} on its shelves, {now.rooms} in {o.Jobs.Count} other rooms, {now.loose} lying around), {o.Floors} floors, {now.racks} shelves, {now.some} with books, longest stretch without {now.bare}, {now.shown} shown of {now.shelves}"; said.Add(line);
                        if (now.all > Librarian.Most || now.all < 200 && before.all > 5000 || now.shelves > 0 && now.shown < now.shelves || before.shelves > 500 && (now.some < now.racks * 0.2 && now.shelves < 400)) wrong.Add(line);
                    }
                }
                // There are few libraries: shops and offices of all sizes as if they were some.
                int made = 0, full = 0, floors = 0;
                foreach (var key in new[] { new Vector2Int(529, 467), new Vector2Int(528, 468) })
                {
                    var t = RoomTests.Load(key); var kinds = new HashSet<string> { "store", "grocery", "office", "museum", "bank", "gym" };
                    for (int b = 0; b < t.Mesh.Plans.Length; b++)
                    {
                        var plan = t.Mesh.Plans[b]; if (plan == null || plan.Units.Count > 0 || !kinds.Contains(plan.Kind)) continue; string was = plan.Kind; plan.Kind = "library";
                        try { var o = Make(t, b); if (o == null) continue; var n = Count(o, $"{key.x}_{key.y}_{b}"); made++; floors = Mathf.Max(floors, o.Floors); full = Mathf.Max(full, n.all); if (n.all > Librarian.Most) wrong.Add($"{was} {key} {b} as a library: {n.all} ({n.shelves}, {n.rooms} in {o.Jobs.Count} rooms, {n.loose} loose)"); } finally { plan.Kind = was; }
                    }
                }
                said.Add($"{made} other buildings as libraries, up to {floors} floors: at most {full} books"); Assert.Greater(made, 40);
            }
            finally { Librarian.AsBefore = false; FloorPlanner.AsGodot = true; }
            Debug.Log($"AUTOTEST library: {libraries} in {keys.Count} tiles, at most {most} books\n" + string.Join("\n", said.Select(s => "AUTOTEST library " + s))); Assert.Greater(libraries, 0); Assert.IsEmpty(wrong);
        }

        static Inside Make(RoomTests.Town t, int b) => Inside.Build(t.Map.Buildings[b], t.Mesh.Plans[b], t.Mesh.Looks[b], t.Tile, true);

        static (int all, int shelves, int rooms, int loose, int racks, int some, int bare, int shown) Count(Inside o, string house)
        {
            if (o == null) return default; var w = FurnitureWork.Make(o.Jobs, true, house, null, null, o.Blocks.Racks, o.Blocks.frame, o.Blocks.Number); if (w.Error != null) throw w.Error; int shelves = 0, rooms = 0, racks = 0, some = 0, bare = 0, row = 0, shown = 0;
            foreach (var c in w.Searchables)
            {
                var l = Stash.Fresh(c.Place(house)); int n = Librarian.Count(l); if (c.Design.Id != "plain_rack") { rooms += n; continue; }
                shelves += n; if (c.Name != "bookshelf") continue; racks++; if (n > 0) { some++; row = 0; } else bare = Mathf.Max(bare, ++row); if (racks % 1 == 0) shown += ShelfStock.Place(l, c.Spots).Count(s => BookItems.IsA(s.It));
            }
            int loose = w.Loose.Sum(t => Items.Known(t.Id) ? Librarian.Count(Items.Make(t.Id, t.Number & 7)) : 0); w.Dispose(); return (shelves + rooms + loose, shelves, rooms, loose, racks, some, bare, shown);
        }
    }
}
