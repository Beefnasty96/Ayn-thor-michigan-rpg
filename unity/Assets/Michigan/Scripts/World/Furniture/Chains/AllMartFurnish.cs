// Made from allmart_furnish.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;
using Cat = Michigan.FurnitureCatalog;
using S = Michigan.RoomSurvey;

namespace Michigan
{
    /// The rooms of an All-Mart, a Weijer or a Speedball. The sales floor and the stock room come as finished blocks from
    /// AllMartFloor; the crew's room, the office, the cooler and the restrooms are arranged like McFatface's.
    public class AllMartFurnish : McFatFurnish
    {
        protected override Household Taste(RoomJob e)
        {
            _store = new ShopBrief { style = (int)(e.home % 4), seed = e.home, share = true };
            return Company(e.home, "restaurant");
        }
        protected override void Fill(RoomJob e)
        {
            switch (e.use)
            {
                case "am_crew":
                {
                    CrewRoom();
                    Add("vending", 1.0);
                    Add("vending", 0.7);
                    if (s.area > 30.0) Table(new[] { "breaktable" }, "stackchair", 0.38, "tableset", Anywhere());
                    break;
                }
                case "am_back":
                {
                    StockRoom();
                    AddAll(new[] { ("am_coolerrack", 0.7), ("mf_boxes", 0.8), ("mf_milk", 0.6), ("janitorsmall", 0.6) });
                    break;
                }
                case "am_restroom":
                {
                    Restroom();
                    Add("mf_stall", 1.0, "corner");
                    Add("mf_stall", 0.8);
                    break;
                }
                case "am_cooler":
                {
                    for (int n = 0; n < Clamp((int)(s.area / 5.0), 2, 9); n++) Add("am_coolerrack", 1.0);
                    AddAll(new[] { ("mf_milk", 1.0), ("mf_boxes", 0.9), ("mf_milk", 0.6) });
                    break;
                }
                default: Manager(); break;
            }
        }
    }
}
