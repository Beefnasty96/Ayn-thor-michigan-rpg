// Written from the constants of the Godot game's scripts of the same names.
namespace Michigan
{
    public static partial class Dealer
    {
        public const int FJORD = 0, CHEVROLAME = 1, PUICK = 2, CADAVERLAC = 3, CRISISLER = 4, TOYOYO = 5, HONDONT = 6, MISSAN = 7, HYUNDIE = 8, KILLA = 9, VOLKSWRECK = 10, SUBARUDE = 11, MAZDUMB = 12, SNOBWORTH = 13, LEMON = 14, CARL = 15, SHARK = 16, CARMESS = 17;
        public static readonly string[] NAMES = { "Fjord", "Chevrolame", "Puick GMSick", "Cadaverlac", "Crisisler Dodgy Creep Ram-It", "Toyoyo", "Hondon't", "Missan", "Hyundie", "Killa", "Volkswreck", "Subarude", "Mazdumb", "Snobworth Imports", "Lemon Aid Motors", "Crooked Carl's Used Cars", "Loan Shark Motors", "CarMess" };
        public static readonly string[] SIGNS = { "FJORD", "CHEVROLAME", "PUICK GMSICK", "CADAVERLAC", "CRISISLER", "TOYOYO", "HONDON'T", "MISSAN", "HYUNDIE", "KILLA", "VOLKSWRECK", "SUBARUDE", "MAZDUMB", "SNOBWORTH", "LEMON AID", "CROOKED CARL'S", "LOAN SHARK", "CARMESS" };
        public static readonly string[] UNDER = { "", "", "", "", "DODGY CREEP RAM-IT", "", "", "", "", "", "", "", "", "IMPORTS", "MOTORS", "USED CARS", "MOTORS", "" };
        public static readonly string[] SLOGANS = { "BUILT FJORD ROUGH", "LIKE A ROCK: IT WON'T MOVE", "WE ARE PROFESSIONALLY SICK", "YOUR LAST RIDE", "GRAB LIFE BY THE DEBT", "PRICES GO UP AND DOWN", "HONDON'T ASK", "SOMETHING'S MISSAN", "HYUNDIE SOONER OR LATER", "IT'S TO DIE FOR", "FARTVERGNUGEN", "IT'S WHAT MAKES A SUBARUDE", "ZOOM DOOM", "YOU CAN'T AFFORD IT", "ALL SALES FINAL", "WOULD I LIE TO YOU?", "BUY HERE PAY FOREVER", "ONE BIG PILE OF CARS" };
        public static readonly string[] POSTERS = { "0% DOWN|400% INTEREST", "NO CREDIT?|NO KNEECAPS?|NO PROBLEM!", "FREE CAR*|*NOT FREE|*NOT A CAR", "WE FINANCE|ANYBODY|TWICE", "YOUR TRADE-IN|IS WORTH|A SANDWICH", "UNDERCOATING|$1,999|IT'S PAINT", "TEST DRIVES|ENDED AT|THE LAKE", "96 MONTHS|THEN YOU MAY|SMILE", "ZERO DOWN|ZERO CLUE", "CHECK ENGINE|LIGHT IS A|FEATURE", "BLINKER FLUID|HALF PRICE", "HONEST DEALS|SOLD OUT", "SALE ENDS|WHEN THE|WORLD DOES", "ASK ABOUT|OUR FEES|FEE" };
        public const int FIRST = 40;
        public const string KIND = "dealer";
        public static readonly string[] ROLES = { "dl_show", "dl_sales", "dl_service", "dl_lounge", "dl_finance", "dl_office", "dl_parts", "dl_store", "dl_restroom" };
        public const int MAKES = 14;
        public const int FEWEST = 2;
        public const int MOST = 10;
        public const double BIG = 1500.0;
        public const double TALLEST = 14.0;
        public const double SHACK = 135.0;
        public const double DOOR_WIDE = 3.4;
        public const double DOOR_HIGH = 2.95;
        public const double PITCH = 4.4;
        public const int MOST_BAYS = 6;
        public const double STEEP = 1.5;
        public const double SHOW_WALL = 4.6;
        public const double SHOW_LONG = 5.4;
    }
    public static partial class GunPawn
    {
        public static bool SellsGuns(int style) => style - FIRST < PRAWN;
        public const int BARE_ARMS = 0, GRANNY = 1, MINT = 2, COMPENSATOR = 3, PRAWN = 4, DEAD = 5, PAWNO = 6, LOOGIE = 7;
        public static readonly string[] NAMES = { "Right to Bare Arms", "Granny Get Your Gun", "The Second Amendmint", "The Compensator", "The Prawn Shop", "Pawn of the Dead", "Pawnography", "Hock-a-Loogie" };
        public const int FIRST = 20;
        public const string KIND = "gunpawn";
        public const string LISTING = "gunpawn_shop";
        public static readonly string[] ROLES = { "gp_sales", "gp_hall", "gp_smith", "gp_armory", "gp_ammo", "gp_range", "gp_class", "gp_bench", "gp_pledges", "gp_odd", "gp_loans", "gp_crew", "gp_office", "gp_restroom" };
        public const double NEXT_DOOR = 7.0;
        public const double WIDEST = 45.0;
        public const double LOWEST = 3.0;
        public const double COURTYARD = 1500.0;
        public const double BIG = 1500.0;
        public const double BIG_HIGH = 8.2;
        public const double BIG_CEILING = 5.4;
        public const double TILE_OF_HALL = 17.0;
        public const double ENTRANCE = 12.0;
    }
    public static partial class WeedShop
    {
        public const int BLAZE = 0, EXPRESS = 1, NIGHT = 10, SUNSET = 11, DEPOT = 12, RAILCAR = 13;
        public static readonly string[] NAMES = { "420 Blaze It", "Pothead Express" };
        public const string KIND = "weed";
        public const string LISTING = "weed_shop";
        public static readonly string[] FRONT = { "wd_sales", "wd_lounge" };
        public static readonly string[] ROLES = { "wd_sales", "wd_lounge", "wd_back", "wd_vault", "wd_grow", "wd_dry", "wd_stock", "wd_crew", "wd_office", "wd_restroom" };
        public const double NEXT_DOOR = 7.0;
        public const double WIDEST = 45.0;
        public const double LOWEST = 3.0;
        public const double COURTYARD = 1500.0;
    }
    public static partial class Vulvalean
    {
        public const int REPAIR = 0, BODY = 1, LUBE = 2, TIRES = 3;
        public static readonly string[] NAMES = { "Vulvalean", "The Family Steal Mechanic" };
        public const string CATEGORY = "vulvalean";
        public const double CEILING = 4.6;
        public const double TALL = 8.5;
        public const double DOOR_WIDE = 3.3;
        public const double DOOR_HIGH = 3.1;
        public const double PITCH = 4.2;
        public const int MOST_BAYS = 8;
        public const double STEEP = 1.5;
    }
    public static class AllMart
    {
        public static readonly string[] NAMES = { "All-Mart", "Weijer", "Speedball" };
        public const string KIND = "allmart";
        public const int GRAY = 0, BLUE = 1, TAN = 2, RED_BRICK = 3, STONE = 4, WHITE = 5, SB_WHITE = 6, SB_BRICK = 7, SB_DARK = 8;
        public const double HEIGHT = 7.8, CEILING = 5.6, ENTRANCE = 13.0;
        public static bool IsFloor(string role) => role == "am_sales" || role == "am_stock";
        public static bool IsSmall(string role) => role == "am_back" || role == "am_cooler" || role == "am_crew" || role == "am_office" || role == "am_restroom";
    }
    public static partial class Speedball
    {
        public const int BRAND = 2;
        public const double HEIGHT = 4.5;
        public const double CEILING = 3.2;
        public const double SHALLOW = 8.8;
        public const double BAY = 3.0;
    }
    public static partial class McFatface
    {
        public const string KIND = "mcfatface"; public static string NameOf(int brand) => brand == CLOWN ? "Clown Bitch" : brand == TACO ? "Taco Shell" : brand == QUEEN ? "Burger Queen" : "McFatface";
        public const int CLOWN = 3, TACO = 4, QUEEN = 5, MANSARD = 0, MODERN = 1, RETRO = 2, BRICK = 3; public const double HEIGHT = 4.7, CEILING = 3.4, TALL = 8.5, LANE_W = 3.4, LANE_OUT = 2.75, LANE_BACK = 5.2;
    }
}
