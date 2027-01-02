using System;
using System.Collections.Generic;
using System.IO;
using UnityEngine;

namespace Michigan.Tests
{
    /// A tile with its streets and all that stands beside them, made as TileBuilder makes it, for tests that look at the parts.
    sealed class StreetBuilt
    {
        public Vector2Int Key; public TileData Tile; public TileMap Map; public List<Road> Around; public BuildingGrid Grid; public BuildingMesh Houses; public Outside.Lanes Lanes; public StreetEdges Edges; public Outside Out; public StreetSigns.Data Signs; public List<Vector2> StoreSigns = new List<Vector2>();

        /// The packs of Lansing and St. Johns, if they are on this computer: MICHIGAN_MAPS is a folder with map4/packs in it.
        public static MapCatalog Catalog(MapFiles files)
        {
            string folder = Environment.GetEnvironmentVariable("MICHIGAN_MAPS");
            return new MapCatalog(files, string.IsNullOrEmpty(folder) || !Directory.Exists(folder) ? Path.Combine(Application.temporaryCachePath, "streets") : folder, false);
        }

        /// fixedUp: as the game has it. Else as in the Godot game.
        public static StreetBuilt Of(MapCatalog catalog, WorldData data, Vector2Int key, bool fixedUp = true)
        {
            var o = new StreetBuilt { Key = key, Tile = TileData.Decode(catalog.ReadTile(key), key, data.Beds), Map = catalog.ReadMap(key), Around = catalog.Around(key) };
            data.Sites?.Shape(o.Tile, o.Map);
            BridgeEnds.Prepare(o.Tile, o.Map, o.Around, () => catalog.HousesAround(key), fixedUp);
            GroundPaint.Paint(o.Tile, data.Farms, 1); data.Stores?.Open(o.Tile, o.Map);
            o.Grid = new BuildingGrid(o.Map.Buildings);
            o.Houses = BuildingMesh.Make(o.Tile, o.Map, o.Grid, data.Homes, true); if (data.Stores != null) GasStation.Settle(o.Tile, o.Map, o.Grid, o.Houses.Plans, data.Stores.CanopiesOn(o.Tile));
            o.Lanes = Outside.Lanes.Plan(o.Tile, o.Map, o.Grid, o.Houses.Plans, data.Streets, data.Sites);
            o.Edges = StreetEdges.Plan(o.Tile, o.Map, o.Around, o.Grid, data.Streets, o.Lanes.Front.Homes);
            o.Lanes.Ground = new GroundDrape(o.Tile);
            o.Out = Outside.Plan(o.Tile, o.Map, catalog.HousesAround(key), o.Grid, o.Houses.Plans, o.Houses.Looks, o.Edges, data.Streets, o.Lanes, fixedUp);
            o.Signs = o.Out.Signs ?? data.Streets.Signs(key);
            var stand = new List<RoadSign>(); foreach (var b in o.Map.Buildings) if (b.Shop?.Sign != null) stand.Add(b.Shop.Sign); if (data.Stores != null) foreach (var m in data.Stores.SignsOn(o.Tile)) stand.Add(m.Sign);
            foreach (var s in stand) if (o.Out.Posts == null || o.Out.Posts.Clear(s, o.Out.Lines.Poles, o.Signs)) o.StoreSigns.Add(s.At);
            return o;
        }
    }
}