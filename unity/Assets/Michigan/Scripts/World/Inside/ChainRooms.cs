using System;
using UnityEngine;
using S = Michigan.Surfaces;

namespace Michigan
{
    /// The rooms of the chains (room_finish.gd).
    public sealed partial class RoomFinish
    {
        int theme; bool clowns, tacos, royal; Garage garage;

        /// A chain is in the building: its own rooms look as it does outside.
        public void Serve(Building b)
        {
            if (b.Shop != null) { theme = b.Shop.Style; clowns = b.Shop.Brand == McFatface.CLOWN; tacos = b.Shop.Brand == McFatface.TACO; royal = b.Shop.Brand == McFatface.QUEEN; }
            if (b.Mart != null) theme = b.Mart.Style;
            garage = b.Garage;
        }

        /// A room of a chain; false: it is none.
        bool Chain(Finish f, string role)
        {
            if (role.Length < 4 || role[2] != '_') return false;
            switch (role.Substring(0, 3))
            {
                case "mf_": Burgers(f, role); return true;
                case "wd_": Weed(f, role); return true;
                case "gp_": GunStore(f, role, theme - GunPawn.FIRST); return true;
                case "dl_": CarDealer(f, role, Math.Min(Math.Max(theme - Dealer.FIRST, 0), Dealer.NAMES.Length - 1)); return true;
                case "vv_": Mechanic(f, role); return true;
                case "am_": BigStore(f, role); return true;
            }
            return false;
        }

        void Burgers(Finish f, string role)
        {
            var RED = C(0.66, 0.12, 0.10);
            var CREAM = C(0.92, 0.87, 0.74);
            f.Skirt = Skirting.None;
            switch (role)
            {
                case "mf_dining":
                    f.Skirt = Skirting.Dark;
                    if (clowns)
                    {
                        Circus(f);
                        return;
                    }
                    if (tacos)
                    {
                        Cantina(f);
                        return;
                    }
                    if (royal)
                    {
                        Ballroom(f);
                        return;
                    }
                    switch (theme)
                    {
                        case McFatface.MANSARD:
                            f.Wall = T(S.OrangePeel, CREAM);
                            f.Lower(S.TileSquare, Pick(C(0.62, 0.30, 0.20), RED, C(0.86, 0.66, 0.28)), 1.05);
                            f.Floor = T(S.TerracottaFloor, C(0.60, 0.34, 0.24));
                            break;
                        case McFatface.MODERN:
                            f.Wall = T(S.Paint, Pick(C(0.40, 0.41, 0.42), C(0.88, 0.87, 0.84), C(0.90, 0.68, 0.20)));
                            f.Lower(Pick(S.WoodSlats, S.WoodPanel), C(0.60, 0.44, 0.30), 1.2);
                            f.Floor = T(S.TileLarge, C(0.56, 0.55, 0.53));
                            break;
                        case McFatface.RETRO:
                            f.Wall = T(S.Paint, C(0.93, 0.92, 0.88));
                            f.Lower(S.TileSubway, Pick(C(0.92, 0.92, 0.90), RED), 1.35);
                            f.Floor = T(S.Checker, White);
                            break;
                        default:
                            f.Wall = T(S.Paint, Pick(C(0.86, 0.76, 0.56), C(0.78, 0.42, 0.26), C(0.62, 0.66, 0.50)));
                            f.Lower(S.Brick, C(0.60, 0.36, 0.27), 1.1);
                            f.Floor = T(S.TileLarge, C(0.66, 0.56, 0.46));
                            break;
                    }
                    break;
                case "mf_kitchen":
                    f.Wall = T(S.TileSquare, C(0.91, 0.91, 0.89));
                    f.Floor = T(S.TerracottaFloor, C(0.50, 0.28, 0.22));
                    break;
                case "mf_cooler":
                    f.Wall = T(S.MetalPanel, C(0.80, 0.82, 0.83));
                    f.Floor = T(S.DiamondPlate, C(0.60, 0.61, 0.62));
                    f.Ceiling = T(S.MetalPanel, C(0.82, 0.84, 0.85));
                    break;
                case "mf_restroom":
                    f.Lower(S.TileSquare, Pick(C(0.90, 0.90, 0.88), C(0.84, 0.74, 0.52), C(0.66, 0.72, 0.74)), 2.1);
                    f.Floor = T(S.TileMosaic, Pick(tiles));
                    break;
                case "mf_stock":
                    f.Wall = T(S.Paint, Pick(Pale));
                    f.Floor = T(S.TerracottaFloor, C(0.50, 0.28, 0.22));
                    break;
                default:
                    f.Wall = T(S.Paint, Pick(Pale));
                    f.Floor = T(S.Vct, Pick(Vct));
                    break;
            }
        }

        void Circus(Finish f)
        {
            var PINK = C(0.86, 0.30, 0.52);
            var TEAL = C(0.22, 0.58, 0.58);
            var CANVAS = C(0.95, 0.90, 0.82);
            switch (theme)
            {
                case 0:
                    f.Wall = T(S.Paint, CANVAS);
                    f.Lower(S.TileSquare, Pick(PINK, TEAL), 1.05);
                    f.Floor = T(S.Checker, C(0.98, 0.80, 0.86));
                    break;
                case 1:
                    f.Wall = T(S.Paint, Pick(C(0.38, 0.24, 0.42), C(0.88, 0.86, 0.84), TEAL));
                    f.Lower(S.WoodSlats, C(0.62, 0.48, 0.36), 1.2);
                    f.Floor = T(S.TileLarge, C(0.60, 0.56, 0.60));
                    break;
                case 2:
                    f.Wall = T(S.Paint, Pick(C(0.96, 0.82, 0.86), C(0.80, 0.91, 0.89)));
                    f.Lower(S.TileSubway, Pick(C(0.94, 0.93, 0.90), TEAL), 1.35);
                    f.Floor = T(S.CementTile, C(0.92, 0.86, 0.90));
                    break;
                default:
                    f.Wall = T(S.Paint, Pick(C(0.95, 0.86, 0.62), CANVAS, C(0.72, 0.84, 0.80)));
                    f.Lower(S.Beadboard, Pick(PINK, TEAL), 1.1);
                    f.Floor = T(S.TileLarge, C(0.72, 0.60, 0.54));
                    break;
            }
        }

        void Cantina(Finish f)
        {
            var LIME = C(0.50, 0.64, 0.22);
            var CHILI = C(0.62, 0.24, 0.16);
            var CORN = C(0.90, 0.70, 0.34);
            switch (theme)
            {
                case 0:
                    f.Wall = T(S.OrangePeel, Pick(C(0.90, 0.76, 0.54), C(0.86, 0.60, 0.40)));
                    f.Lower(S.TileSquare, Pick(CHILI, C(0.30, 0.46, 0.46), CORN), 1.05);
                    f.Floor = T(S.TerracottaFloor, C(0.60, 0.36, 0.26));
                    break;
                case 1:
                    f.Wall = T(S.KnottyPine, Pick(C(0.62, 0.48, 0.34), C(0.54, 0.52, 0.42)));
                    f.Lower(S.MetalPanel, Pick(C(0.58, 0.59, 0.56), LIME), 1.1);
                    f.Floor = T(S.ConcreteFloor, C(0.62, 0.60, 0.55));
                    break;
                case 2:
                    f.Wall = T(S.Paint, Pick(C(0.94, 0.86, 0.62), CORN, C(0.82, 0.88, 0.62)));
                    f.Lower(S.TileSquare, Pick(LIME, CHILI), 1.2);
                    f.Floor = T(S.Checker, C(0.98, 0.88, 0.62));
                    break;
                default:
                    f.Wall = T(S.Paint, Pick(C(0.42, 0.39, 0.36), LIME, C(0.84, 0.80, 0.72)));
                    f.Lower(S.WoodPanel, C(0.54, 0.40, 0.28), 1.1);
                    f.Floor = T(S.Vct, C(0.64, 0.58, 0.48));
                    break;
            }
        }

        void Ballroom(Finish f)
        {
            var ROYAL = C(0.55, 0.30, 0.64);
            var GILT = C(0.88, 0.70, 0.34);
            var WINE = C(0.68, 0.24, 0.31);
            f.Ceiling = T(S.Coffered, C(0.94, 0.90, 0.84));
            switch (theme)
            {
                case 0:
                    f.Wall = T(S.WpDamask, Pick(ROYAL, WINE));
                    f.Lower(S.RaisedPanel, C(0.50, 0.32, 0.23), 1.15);
                    f.Floor = T(S.CarpetHotel, Pick(C(0.44, 0.16, 0.26), C(0.36, 0.20, 0.44)));
                    break;
                case 1:
                    f.Wall = T(S.WpDamask, Pick(C(0.94, 0.78, 0.80), C(0.92, 0.84, 0.66), C(0.80, 0.74, 0.88)));
                    f.Lower(S.RaisedPanel, C(0.95, 0.92, 0.86), 1.05);
                    f.Floor = T(S.Marble, C(0.90, 0.88, 0.85));
                    break;
                case 2:
                    f.Wall = T(S.WpDeco, Pick(WINE, GILT));
                    f.Lower(S.WoodPanel, C(0.46, 0.25, 0.19), 1.2);
                    f.Floor = T(S.Checker, C(0.96, 0.92, 0.92));
                    break;
                default:
                    f.Wall = T(S.WpScallop, Pick(C(0.90, 0.56, 0.66), C(0.52, 0.32, 0.58)));
                    f.Lower(S.RaisedPanel, C(0.40, 0.24, 0.45), 1.1);
                    f.Floor = T(S.Marble, C(0.86, 0.80, 0.82));
                    break;
            }
        }

        void Weed(Finish f, string role)
        {
            f.Skirt = Skirting.None;
            switch (role)
            {
                case "wd_sales": case "wd_lounge":
                    f.Skirt = Skirting.Dark;
                    var lounge = role == "wd_lounge";
                    switch (theme)
                    {
                        case WeedShop.NIGHT:
                            f.Wall = T(S.Paint, !lounge ? Pick(C(0.32, 0.20, 0.42), C(0.24, 0.20, 0.30)) : C(0.44, 0.22, 0.50));
                            f.Lower(S.WoodSlats, C(0.36, 0.25, 0.20), 1.1);
                            f.Floor = !lounge ? T(S.ConcreteFloor, C(0.46, 0.45, 0.47)) : T(S.CarpetGeo, C(0.48, 0.28, 0.52));
                            f.Ceiling = T(S.Paint, C(0.24, 0.22, 0.27));
                            break;
                        case WeedShop.SUNSET:
                            f.Wall = T(S.Paint, Pick(C(0.94, 0.66, 0.30), C(0.90, 0.50, 0.28), C(0.92, 0.80, 0.56)));
                            f.Lower(Pick(S.TileSquare, S.WoodPanel), Pick(C(0.52, 0.20, 0.40), C(0.66, 0.24, 0.20)), 1.05);
                            f.Floor = !lounge ? T(S.TileLarge, C(0.60, 0.46, 0.38)) : T(S.CarpetLoop, C(0.60, 0.32, 0.26));
                            break;
                        case WeedShop.DEPOT:
                            f.Wall = T(S.Paint, C(0.88, 0.83, 0.66));
                            f.Lower(S.Beadboard, C(0.24, 0.42, 0.30), 1.25);
                            f.Floor = !lounge ? T(S.Checker, White) : T(S.OldPlanks, C(0.50, 0.36, 0.24));
                            f.Ceiling = T(S.CeilingBoards, C(0.80, 0.74, 0.60));
                            break;
                        default:
                            f.Wall = T(S.Paint, Pick(C(0.70, 0.82, 0.62), C(0.90, 0.88, 0.80)));
                            f.Lower(S.MetalPanel, C(0.76, 0.78, 0.78), 1.05);
                            f.Floor = !lounge ? T(S.Terrazzo, C(0.68, 0.70, 0.62)) : T(S.CarpetHotel, C(0.26, 0.44, 0.30));
                            break;
                    }
                    break;
                case "wd_back": case "wd_stock":
                    f.Wall = T(S.BlockSmooth, C(0.86, 0.87, 0.82));
                    f.Floor = T(S.Epoxy, C(0.62, 0.64, 0.62));
                    break;
                case "wd_vault":
                    f.Wall = T(S.MetalPanel, C(0.52, 0.54, 0.56));
                    f.Floor = T(S.DiamondPlate, C(0.52, 0.53, 0.55));
                    f.Ceiling = T(S.MetalDeck, C(0.60, 0.61, 0.62));
                    break;
                case "wd_grow":
                    f.Wall = T(S.MetalPanel, C(0.86, 0.78, 0.88));
                    f.Floor = T(S.Epoxy, C(0.70, 0.66, 0.72));
                    f.Ceiling = T(S.MetalDeck, C(0.78, 0.68, 0.82));
                    break;
                case "wd_dry":
                    f.Wall = T(S.MetalPanel, C(0.62, 0.60, 0.56));
                    f.Floor = T(S.ConcreteFloor, C(0.46, 0.45, 0.43));
                    f.Ceiling = T(S.MetalDeck, C(0.44, 0.43, 0.42));
                    break;
                case "wd_restroom":
                    f.Lower(S.TileSquare, theme >= WeedShop.DEPOT ? C(0.56, 0.72, 0.56) : C(0.62, 0.46, 0.70), 2.1);
                    f.Floor = T(S.TileMosaic, Pick(tiles));
                    break;
            }
        }

        void GunStore(Finish f, string role, int chain)
        {
            f.Skirt = Skirting.None;
            switch (role)
            {
                case "gp_sales": case "gp_hall": case "gp_loans": case "gp_class":
                    f.Skirt = Skirting.Dark;
                    switch (chain)
                    {
                        case GunPawn.BARE_ARMS:
                            f.Wall = T(S.KnottyPine, C(0.80, 0.58, 0.38));
                            f.Lower(role != "gp_loans" ? S.Fieldstone : S.WoodPanel, C(0.60, 0.56, 0.52), 0.95);
                            f.Floor = T(S.WidePlank, C(0.56, 0.38, 0.24));
                            f.Ceiling = T(S.CeilingBoards, C(0.66, 0.46, 0.30));
                            break;
                        case GunPawn.GRANNY:
                            f.Wall = T(S.WpRoses, C(0.98, 0.84, 0.88));
                            f.Lower(S.Beadboard, C(0.96, 0.94, 0.93), 1.0);
                            f.Floor = T(S.CarpetHotel, C(0.86, 0.54, 0.64));
                            f.Ceiling = T(S.Paint, C(0.97, 0.93, 0.94));
                            break;
                        case GunPawn.MINT:
                            f.Wall = T(S.WpStripe, C(0.72, 0.94, 0.84));
                            f.Lower(S.RaisedPanel, C(0.95, 0.97, 0.95), 1.0);
                            f.Floor = T(S.Checker, C(0.80, 1.0, 0.90));
                            f.Ceiling = T(S.Tin, C(0.94, 0.97, 0.95));
                            break;
                        case GunPawn.COMPENSATOR:
                            f.Wall = T(S.Paint, C(0.24, 0.23, 0.23));
                            f.Lower(S.DiamondPlate, C(0.60, 0.61, 0.63), 1.15);
                            f.Floor = T(S.Epoxy, C(0.30, 0.30, 0.31));
                            f.Ceiling = T(S.MetalDeck, C(0.30, 0.30, 0.31));
                            break;
                        case GunPawn.PRAWN:
                            f.Wall = T(S.Beadboard, C(0.62, 0.84, 0.86));
                            f.Lower(S.Shiplap, C(0.92, 0.94, 0.93), 1.0);
                            f.Floor = T(S.OldPlanks, C(0.66, 0.60, 0.52));
                            f.Ceiling = T(S.CeilingBoards, C(0.86, 0.90, 0.90));
                            break;
                        case GunPawn.DEAD:
                            f.Wall = T(S.WpDamask, C(0.44, 0.34, 0.54));
                            f.Lower(S.RaisedPanel, C(0.24, 0.18, 0.24), 1.1);
                            f.Floor = T(role != "gp_loans" ? S.Flagstone : S.OldPlanks, C(0.48, 0.48, 0.52));
                            f.Ceiling = T(S.PlasterCracked, C(0.44, 0.44, 0.46));
                            break;
                        case GunPawn.PAWNO:
                            f.Wall = T(S.WpDeco, C(0.62, 0.16, 0.34));
                            f.Lower(S.Paint, C(0.16, 0.09, 0.13), 1.0);
                            f.Floor = T(S.CarpetArcade, C(0.84, 0.50, 0.74));
                            f.Ceiling = T(S.Paint, C(0.16, 0.12, 0.16));
                            break;
                        default:
                            f.Wall = T(S.BarnBoard, C(0.76, 0.58, 0.42));
                            f.Lower(S.WoodPanel, C(0.52, 0.34, 0.22), 1.0);
                            f.Floor = T(S.OldPlanks, C(0.58, 0.43, 0.29));
                            f.Ceiling = T(S.CeilingBoards, C(0.60, 0.44, 0.30));
                            break;
                    }
                    break;
                case "gp_smith": case "gp_bench":
                    f.Wall = T(S.CmuPainted, C(0.80, 0.80, 0.76));
                    f.Floor = T(S.ConcreteFloor, C(0.56, 0.55, 0.52));
                    f.Ceiling = T(S.MetalDeck, C(0.72, 0.72, 0.70));
                    break;
                case "gp_armory": case "gp_pledges":
                    f.Wall = T(S.MetalPanel, C(0.52, 0.54, 0.56));
                    f.Floor = T(S.DiamondPlate, C(0.52, 0.53, 0.55));
                    f.Ceiling = T(S.MetalDeck, C(0.60, 0.61, 0.62));
                    break;
                case "gp_ammo": case "gp_odd":
                    f.Wall = T(S.Cmu, C(0.70, 0.69, 0.66));
                    f.Floor = T(S.ConcreteFloor, C(0.52, 0.51, 0.48));
                    f.Ceiling = T(S.MetalDeck, C(0.62, 0.62, 0.60));
                    break;
                case "gp_range":
                    f.Wall = T(S.Acoustic, C(0.30, 0.31, 0.32));
                    f.Lower(S.CmuPainted, C(0.50, 0.50, 0.48), 1.0);
                    f.Floor = T(S.Rubber, C(0.32, 0.32, 0.33));
                    f.Ceiling = T(S.Acoustic, C(0.26, 0.26, 0.27));
                    break;
                case "gp_restroom":
                    f.Lower(S.TileSquare, new[] { C(0.60, 0.48, 0.36), C(0.94, 0.66, 0.76), C(0.60, 0.88, 0.76), C(0.24, 0.24, 0.26), C(0.36, 0.66, 0.70), C(0.42, 0.52, 0.36), C(0.74, 0.22, 0.46), C(0.70, 0.56, 0.36) }[(chain & 7)], 2.1);
                    f.Floor = T(S.TileMosaic, Pick(tiles));
                    break;
                default:
                    f.Floor = T(role == "gp_office" ? S.CarpetTiles : S.Vct, C(0.60, 0.58, 0.55));
                    if (role == "gp_office")
                    {
                        f.Lower(S.WoodPanel, C(0.50, 0.34, 0.22), 1.1);
                    }
                    break;
            }
        }

        void CarDealer(Finish f, string role, int who)
        {
            var c = DealerArt.First(who);
            var accent = Stores.Mixed(c, 0.5f, 0.25f);
            var used = who >= Dealer.MAKES;
            f.Skirt = Skirting.None;
            switch (role)
            {
                case "dl_show": case "dl_sales": case "dl_lounge": case "dl_finance":
                    f.Skirt = Skirting.Dark;
                    f.Wall = T(S.Paint, !used ? C(0.92, 0.92, 0.90) : C(0.88, 0.84, 0.72));
                    f.Ceiling = T(S.Ceiling2X4, White);
                    if (role == "dl_show" && !used)
                    {
                        f.Floor = T(new[] { S.TileLarge, S.TileLarge, S.Epoxy }[who % 3], new[] { C(0.88, 0.88, 0.87), C(0.72, 0.72, 0.73), C(0.62, 0.63, 0.65) }[who % 3]);
                    }
                    else if (used)
                    {
                        f.Lower(new[] { S.WoodPanel, S.Paint }[who % 2], new[] { C(0.52, 0.36, 0.22), accent }[who % 2], 1.0);
                        f.Floor = new[] { T(S.Checker, White), T(S.Linoleum, C(0.72, 0.62, 0.46)), T(S.Vct, C(0.70, 0.70, 0.66)) }[who % 3];
                    }
                    else
                    {
                        f.Lower(S.Paint, accent, 1.0);
                        f.Floor = T(S.Vct, C(0.74, 0.74, 0.74));
                    }
                    break;
                case "dl_service": case "dl_parts": case "dl_store":
                    f.Wall = T(S.CmuPainted, C(0.88, 0.88, 0.86));
                    if (role == "dl_service")
                    {
                        f.Lower(S.CmuPainted, accent, 1.25);
                    }
                    f.Floor = T(role == "dl_service" && !used ? S.Epoxy : S.ConcreteFloor, C(0.56, 0.56, 0.55));
                    f.Ceiling = T(S.MetalDeck, C(0.82, 0.82, 0.81));
                    break;
                case "dl_restroom":
                    f.Wall = T(S.Paint, C(0.88, 0.88, 0.84));
                    f.Lower(S.TileSquare, C(0.82, 0.83, 0.82), 1.5);
                    f.Floor = T(S.TileMosaic, C(0.58, 0.58, 0.59));
                    break;
                default:
                    f.Wall = T(used ? S.WoodPanel : S.Paint, used ? C(0.48, 0.34, 0.22) : Pick(Pale));
                    f.Floor = T(S.Vct, Pick(Vct));
                    break;
            }
        }

        void Mechanic(Finish f, string role)
        {
            bool vulva = garage.Brand == 0;
            int look = (int)(garage.Seed / 11 % 12);
            var stripe = vulva ? C(0.15, 0.24, 0.42) : C(0.14, 0.42, 0.43);
            var light = vulva ? C(0.87, 0.88, 0.88) : C(0.90, 0.85, 0.72);
            f.Skirt = Skirting.None;
            switch (role)
            {
                case "vv_bay": case "vv_store":
                    f.Wall = T(new[] { S.CmuPainted, S.CmuPainted, S.Cmu, S.BoxRib }[look % 4], light);
                    f.Floor = new[] { T(S.ConcreteFloor, C(0.56, 0.55, 0.53)), T(S.Epoxy, C(0.50, 0.52, 0.54)), T(S.ConcreteCracked, C(0.54, 0.52, 0.49)) }[vulva ? look % 3 : (look % 3 + look % 2) % 3];
                    f.Ceiling = T(S.MetalDeck, C(0.80, 0.80, 0.79));
                    if (role == "vv_bay")
                    {
                        f.Lower(new[] { S.CmuPainted, S.CmuPainted, S.Cmu, S.DiamondPlate }[look % 4], look % 4 != 3 ? stripe : C(0.62, 0.63, 0.64), 1.25);
                    }
                    break;
                case "vv_paint":
                    f.Wall = T(S.MetalPanel, C(0.93, 0.94, 0.94));
                    f.Floor = look % 2 == 0 ? T(S.MetalPanel, C(0.70, 0.71, 0.71)) : T(S.ConcreteFloor, C(0.66, 0.66, 0.64));
                    f.Ceiling = T(S.MetalPanel, C(0.94, 0.95, 0.95));
                    break;
                case "vv_lobby":
                    f.Skirt = Skirting.Dark;
                    f.Wall = T(S.Paint, light);
                    if (vulva)
                    {
                        f.Lower(S.Paint, stripe, 1.0);
                        f.Floor = new[] { T(S.TileLarge, C(0.64, 0.65, 0.66)), T(S.Vct, C(0.76, 0.77, 0.78)), T(S.Checker, White) }[look % 3];
                    }
                    else
                    {
                        f.Lower(new[] { S.WoodPanel, S.KnottyPine, S.Paint }[look % 3], new[] { C(0.44, 0.30, 0.20), C(0.66, 0.46, 0.28), stripe }[look % 3], 1.1);
                        f.Floor = new[] { T(S.Checker, White), T(S.Linoleum, C(0.70, 0.60, 0.44)), T(S.Vct, C(0.72, 0.66, 0.54)) }[look % 3];
                    }
                    f.Ceiling = T(S.Ceiling2X4, White);
                    break;
                case "vv_restroom":
                    f.Wall = T(S.Paint, light);
                    f.Lower(S.TileSquare, vulva ? C(0.80, 0.82, 0.82) : C(0.72, 0.74, 0.62), 1.5);
                    f.Floor = T(S.TileMosaic, C(0.56, 0.57, 0.58));
                    break;
                default:
                    f.Wall = T(vulva ? S.Paint : S.WoodPanel, vulva ? light : C(0.46, 0.33, 0.22));
                    f.Floor = T(S.Vct, C(0.66, 0.64, 0.60));
                    break;
            }
        }

        void BigStore(Finish f, string role)
        {
            f.Skirt = Skirting.None;
            f.Wall = T(S.Paint, C(0.90, 0.90, 0.87));
            f.Floor = T(S.Vct, C(0.80, 0.79, 0.75));
            switch (role)
            {
                case "am_sales":
                    f.Floor = theme == AllMart.GRAY ? T(S.ConcreteFloor, C(0.74, 0.72, 0.68)) : f.Floor;
                    f.Ceiling = T(S.MetalDeck, C(0.74, 0.75, 0.76));
                    if (theme >= AllMart.RED_BRICK)
                    {
                        f.Wall = T(S.Paint, new[] { C(0.93, 0.88, 0.76), C(0.90, 0.86, 0.78), C(0.80, 0.84, 0.76) }[theme % 3]);
                        f.Floor = new[] { T(S.Vct, C(0.84, 0.78, 0.66)), T(S.TileLarge, C(0.78, 0.72, 0.62)), T(S.Vct, C(0.80, 0.77, 0.70)) }[theme % 3];
                        f.Ceiling = T(S.MetalDeck, C(0.88, 0.87, 0.83));
                    }
                    if (theme >= AllMart.SB_WHITE)
                    {
                        f.Wall = T(S.Paint, new[] { C(0.90, 0.89, 0.86), C(0.93, 0.84, 0.70), C(0.62, 0.63, 0.65) }[theme % 3]);
                        f.Floor = new[] { T(S.TileLarge, C(0.74, 0.73, 0.70)), T(S.Vct, C(0.80, 0.76, 0.68)), T(S.TileSquare, C(0.56, 0.55, 0.54)) }[theme % 3];
                        f.Ceiling = T(S.Ceiling2X4, C(0.90, 0.90, 0.88));
                    }
                    break;
                case "am_stock": case "am_back":
                    f.Wall = T(S.CmuPainted, C(0.84, 0.84, 0.81));
                    f.Floor = T(S.ConcreteFloor, C(0.58, 0.57, 0.54));
                    f.Ceiling = T(S.MetalDeck, C(0.70, 0.71, 0.72));
                    break;
                case "am_cooler":
                    f.Wall = T(S.MetalPanel, C(0.82, 0.84, 0.85));
                    f.Floor = T(S.DiamondPlate, C(0.60, 0.61, 0.62));
                    break;
                case "am_restroom":
                    f.Lower(S.TileSquare, C(0.84, 0.86, 0.88), 2.0);
                    f.Floor = T(S.TileMosaic, C(0.62, 0.64, 0.66));
                    break;
            }
        }
    }
}
