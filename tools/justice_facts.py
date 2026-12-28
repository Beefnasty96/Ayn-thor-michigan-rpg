"""Every police station, sheriff's office, jail and prison in Michigan by name, for tools/justice.py.

Put together in December 2026 by hand and from:
  - the directory of law enforcement agencies of the state's Commission on Law Enforcement Standards (MCOLES),
    which has the address of each,
  - the list of State Police posts (michigan.gov/msp), the state's jail statistics (JPIS, fiscal year 2020) for how
    many beds the county jails have, and the pages of the Department of Corrections on each of its prisons,
  - Overture Maps and OpenStreetMap for where the buildings are.

A line of SITES: kind | name | address | city, empty if it is in the name | x y (EPSG:3078) | what else is known | who
else is in the same building. Kinds:
  p police department           m State Police post       h, a, l State Police headquarters, academy, crime laboratory
  s sheriff's office           j the same with the county's jail            c a jail of its own
  y juvenile detention         b Border Patrol station
What else: hall = in the city, village or township hall; fire = together with the fire department; tribal, campus,
airport; beds=N in the jail; closed=YEAR: empty since then, but it still stands; use=X Y/X Y: these buildings are the ones, the
first has the entrance (else: the nearest that fits, justice.choose); new=X Y/X Y/X Y: the outline of one that the map lacks;
floors=N of one built after the laser scan; in=college, in=airport: only some rooms of a building that is something else.

PRISONS has the state's prisons, two of the federal government's and a private one: "= name | city | security levels | what
else is known" and below it a letter with places x y (EPSG:3078) that say which building is what:
  A administration and gate   C housing unit with cells   S segregation unit   D dormitory   B old block with tiers of
  cells   F kitchen, dining hall, health care   G gym and programs   E school and library   I factory   H health   L laundry
  R reception   T chapel   W warehouse, workshop, power house   M all of it in one building
  t gun towers   w a wall, f a fence (both traced in the laser scans)   b the box (x0 y0 x1 y1) in which the fences on the
  map are the prison's
"""
from __future__ import annotations

SITES = """
p|Adrian Police Department|155 E Maumee St||662947 151755|
p|Adrian Township Police Department|2907 Tipton Hwy||660407 154789|hall
p|Akron Police Department|4380 Beach St||700148 338062|hall,fire
p|Albion Department of Public Safety|112 W Cass St||602602 189243|fire
p|Allegan Police Department|170 Monroe St||512147 220030|
p|Allen Park Police Department|15915 Southfield Rd||729910 193756|hall,use=729900 193748
p|Alma Department of Public Safety|525 E Superior St||608848 315156|hall,fire
p|Almont Police Department|817 N Main St||740805 268437|
p|Alpena Police Department|501 W Chisholm St||701554 504813|fire
p|Ann Arbor Police Department|301 E Huron St||685762 194921|hall
p|Argentine Township Police Department|8274 Silver Lake Rd|Linden|676861 251862|
p|Armada Police Department|74274 Burk St||754510 259691|hall
p|Au Gres Police Department|124 E Huron St||684361 391104|
p|Auburn Hills Police Department|1899 N Squirrel Rd||727440 239206|use=727538 239385
p|Augusta Police Department|109 W Clinton St||553244 198411|hall
p|Bad Axe Police Department|100 S Hanselman St||741369 365568|
p|Bancroft Police Department|120 Warren St||657927 260155|hall
p|Bangor Police Department|257 W Monroe St||490516 195906|hall
p|Baraga Police Department|100 Hemlock St||310415 695865|hall,fire
p|Baroda-Lake Township Police Department|3169 Shawnee Rd|Bridgman|455967 154839|
p|Barry Township Police Department|11300 S M 43 Hwy|Delton|548149 215537|
p|Barryton Police Department|94 Angel St||568556 355564|use=568551 355599
p|Bath Township Police Department|14480 Webster Rd||626677 251851|fire
p|Battle Creek Police Department|34 N Division St||567583 196693|
p|Bay Mills Tribal Police Department|12449 W Lakeshore Dr|Brimley|605858 657589|tribal
p|Beaverton Police Department|126 W Brown St||621356 371246|
p|Belding Police Department|120 S Pleasant St||562572 283207|hall,fire
p|Bellaire Police Department|202 N Bridge St||562146 491975|hall
p|Belleville Police Department|6 Main St||707445 187020|hall
p|Bellevue Police Department|201 N Main St||580603 210981|hall
p|Benton Harbor Police Department|251 E Market St||462421 173922|
p|Benton Township Police Department|1725 Territorial Rd|Benton Harbor|465446 174866|hall
p|Berkley Department of Public Safety|2395 12 Mile Rd||731322 220875|fire
p|Berrien Springs-Oronoko Township Police Department|4411 E Snow Rd|Berrien Springs|470718 154226|fire
p|Beverly Hills Department of Public Safety|18600 W 13 Mile Rd||727441 222327|fire
p|Big Rapids Department of Public Safety|435 N Michigan Ave||541527 350335|fire
p|Birch Run Police Department|12060 Heath St||679160 302239|hall
p|Birmingham Police Department|151 Martin St||728460 225500|hall
p|Bishop International Airport Public Safety|3425 W Bristol Rd|Flint|684285 271718|airport,in=airport
p|Blackman-Leoni Township Public Safety|1996 W Parnall Rd|Jackson|629898 194704|
p|Blissfield Police Department|130 S Lane St||677294 144724|hall
p|Bloomfield Hills Department of Public Safety|45 E Long Lake Rd||726027 229754|hall,fire
p|Bloomfield Township Police Department|4200 Telegraph Rd|Bloomfield Hills|722858 228874|
p|Boyne City Police Department|319 N Lake St||577169 518916|hall,fire
p|Breckenridge Police Department|104 E Saginaw St||623007 318544|hall
p|Bridgeport Township Police Department|6740 Dixie Hwy||674078 312448|
p|Bridgman Police Department|9765 Maple St||453825 154703|hall,fire
p|Brighton Police Department|440 S 3rd St||681464 221863|
p|Bronson Police Department|124 S Matteson St||566680 147240|
p|Brown City Police Department|4205 Main St||744504 300129|hall
p|Brownstown Township Police Department|23125 King Rd|Brownstown Twp|726412 181787|
p|Buchanan Police Department|720 E Front St||470710 141892|
p|Buena Vista Township Police Department|3438 Genei St|Saginaw|670232 321410|fire
p|Burton Police Department|4090 Manor Dr||692971 271061|fire
p|Cadillac Police Department|200 N Lake St||547594 411182|hall,fire
p|Cambridge Township Police Department|9990 W M 50|Onsted|649763 167028|hall
p|Canton Police Department|1150 S Canton Center Rd||706970 197390|hall
p|Capital Region Airport Authority Police|4100 Capital City Blvd|Lansing|615235 248138|airport,in=airport
p|Carleton Police Department|1143 Monroe St||715700 171035|
p|Caro Police Department|317 S State St||710227 329557|hall,fire
p|Carrollton Township Police Department|1645 Mapleridge Rd|Saginaw|666538 326029|hall
p|Carson City Police Department|123 E Main St||593639 292469|hall
p|Caseville Police Department|6767 Main St||718741 380013|hall
p|Caspian Police Department|1 Museum Rd||296592 616451|fire
p|Cass City Police Department|6506 Main St||727899 342750|hall
p|Cassopolis Police Department|121 N Disbrow St||498747 151353|hall
p|Center Line Department of Public Safety|7070 E 10 Mile Rd||743735 218393|hall,fire
p|Central Lake Police Department|1622 N M 88||557858 501060|hall
p|Central Michigan University Police|1720 East Campus Dr|Mount Pleasant|599101 337918|campus
p|Charlevoix Police Department|210 State St||557816 529669|hall,fire
p|Charlotte Police Department|111 E Lawrence Ave||595502 224405|hall,fire
p|Cheboygan Department of Public Safety|403 N Huron St||618710 567421|fire
p|Chelsea Police Department|311 S Main St||663046 198072|
p|Chesaning Police Department|218 N Front St||653069 294486|hall
p|Chesterfield Township Police Department|46525 Continental Dr|Chesterfield Twp|759284 237399|
p|Chikaming Township Police Department|13535 Red Arrow Hwy|Harbert|448056 147126|hall
p|Chocolay Township Police Department|5010 US 41 S|Marquette|395852 660838|fire
p|Clare Police Department|207 W 5th St||598631 363859|fire
p|Clawson Police Department|425 N Main St||734152 224715|hall
p|Clay Township Police Department|4710 Pointe Tremble Rd|Algonac|780928 235971|hall
p|Clayton Township Police Department|2011 S Morrish Rd|Swartz Creek|676698 274470|
p|Clinton Police Department|322 E Michigan Ave||668176 171470|
p|Clinton Township Police Department|37985 S Groesbeck Hwy|Clinton Twp|753832 230300|
p|Clio Police Department|505 W Vienna St||683517 294299|hall
p|Coldwater Police Department|57 Division St||582748 154733|
p|Coleman Police Department|201 E Railway St||613536 357177|
p|Coloma Township Police Department|4919 Paw Paw Lake Rd||475558 183378|
p|Colon Police Department|127 E State St||555857 156741|
p|Columbia Township Police Department|8500 Jefferson Rd|Brooklyn|643911 174604|hall,fire
p|Constantine Police Department|115 White Pigeon St||527533 143626|hall
p|Corunna Police Department|402 N Shiawassee St||653314 271995|hall,fire
p|Covert Township Police Department|33805 M 140||478272 193878|fire
p|Croswell Police Department|100 N Howard Ave||773991 308346|hall
p|Crystal Falls Police Department|401 Superior Ave||319537 618735|hall,fire
p|Davison Police Department|200 E Flint St||702150 279005|hall
p|Davison Township Police Department|1280 N Irish Rd||699085 278085|
p|DeWitt Police Department|414 E Main St||617161 255577|hall
p|DeWitt Township Police Department|1401 W Herbison Rd||618105 253984|fire
p|Dearborn Heights Police Department|25637 Michigan Ave||723314 197629|
p|Dearborn Police Department|16099 Michigan Ave||730584 199824|use=730594 199790
p|Decatur Police Department|114 N Phelps St||501996 173169|hall
p|Deckerville Police Department|2521 Black River St||763732 335810|
p|Delta College Public Safety|1961 Delta Rd|University Center|662570 336162|campus,in=college
p|Denton Township Police Department|2559 S Gladwin Rd|Prudenville|607369 417126|
p|Detroit Police 10th Precinct|12000 Livernois Ave|Detroit|735415 206957|
p|Detroit Police 11th Precinct|5100 E Nevada St|Detroit|742430 212654|
p|Detroit Police 12th Precinct|1441 W 7 Mile Rd|Detroit|736854 213122|
p|Detroit Police 2nd Precinct|13530 Lesure St|Detroit|732017 207869|
p|Detroit Police 3rd Precinct|2875 W Grand Blvd|Detroit|740177 206139|
p|Detroit Police 4th Precinct|4700 W Fort St|Detroit|739422 199855|
p|Detroit Police 5th Precinct|3500 Conner St|Detroit|749589 208041|
p|Detroit Police 6th Precinct|11450 Warwick St|Detroit|728180 206183|
p|Detroit Police 7th Precinct|3501 Chene St|Detroit|744065 204901|
p|Detroit Police 8th Precinct|21555 W McNichols Rd|Detroit|725760 210816|
p|Detroit Police 9th Precinct|11187 Gratiot Ave|Detroit|747112 211010|
p|Detroit Police Communications|13331 Lyndon St|Detroit|732283 208817|
p|Detroit Police Harbormaster|7 Picnic Way|Detroit|747222 203290|
p|Detroit Police Mounted Unit|910 Merrill Plaisance St|Detroit|737312 212089|
p|Detroit Public Safety Headquarters|1301 3rd St|Detroit|742245 202030|
p|Detroit Public Schools Community District Police|8500 Cameron St|Detroit|741339 207773|
p|Douglas Police Department|415 Wiley Rd||482631 231679|hall
p|Dowagiac Police Department|241 S Front St||490866 158968|hall
p|Dryden Township Police Department|4849 Dryden Rd||732215 270115|
p|Dundee Police Department|350 W Monroe St||693936 159054|
p|Durand Police Department|215 W Clinton St||664175 264378|hall,fire
p|East Grand Rapids Department of Public Safety|770 Lakeside Dr SE||531631 266443|fire
p|East Jordan Police Department|326 Main St||568448 512131|
p|East Lansing Police Department|409 Park Ln||624050 244047|
p|East Tawas Police Department|760 Newman St||699846 418275|hall
p|Eastern Michigan University Police|1200 Oakwood St|Ypsilanti|695526 192096|campus
p|Eastpointe Police Department|16083 E 9 Mile Rd||750077 217269|
p|Eaton Rapids Police Department|101 Line St||609896 219031|
p|Eau Claire Police Department|6625 E Main St||475267 159470|hall
p|Ecorse Police Department|3869 W Jefferson Ave||735859 193408|fire
p|Elk Rapids Police Department|321 Bridge St||546325 482858|use=546325 482858
p|Elkton Police Department|57 N Main St||726495 366981|hall
p|Ellsworth Police Department|6520 Center St||559190 512917|hall
p|Elsie Police Department|125 W Main St||631055 283232|hall
p|Emmett Township Department of Public Safety|617 Cliff St|Battle Creek|570096 195874|fire
p|Erie Township Police Department|2065 Erie Rd||707771 141336|hall
p|Escanaba Department of Public Safety|1900 3rd Ave N||416207 578097|fire
p|Essexville Department of Public Safety|1107 Woodside Ave||673710 342591|fire
p|Evart Police Department|137 N River St||559396 372518|
p|Fairhaven Township Police Department|9811 Main St|Bay Port|710918 369820|
p|Farmington Department of Public Safety|23600 Liberty St||715427 216119|hall,fire
p|Farmington Hills Police Department|31655 W 11 Mile Rd||716812 218298|
p|Fennville Police Department|177 N Maple St||491297 227112|
p|Fenton Police Department|311 S Leroy St||687559 251811|
p|Ferndale Police Department|310 E 9 Mile Rd||735748 216260|
p|Ferris State University Public Safety|1319 Cramer Cir|Big Rapids|541100 348149|campus
p|Flat Rock Police Department|25500 Gibraltar Rd||724660 175345|
p|Flint Police Department|210 E 5th St||688501 276105|
p|Flint Police Service Center||Flint|686305 276197|
p|Flint Township Police Department|5200 Norko Dr||680954 272261|
p|Flushing Police Department|725 E Main St||675567 281572|hall
p|Flushing Township Police Department|6524 N Seymour Rd||673347 285819|
p|Forsyth Township Police Department|99 N Pine St|Gwinn|388996 637319|
p|Fowlerville Police Department|213 S Grand Ave||657810 236135|hall
p|Frankenmuth Police Department|218 W Genesee St||683004 311941|
p|Frankfort Police Department|412 Main St||481518 453416|
p|Franklin-Bingham Farms Police Department|32311 Franklin Rd|Franklin|721100 222947|
p|Fraser Department of Public Safety|33000 Garfield Rd||750579 225425|fire,use=750406 225482,hall,fire
p|Freeport Police Department|209 S State St||555718 246286|
p|Fremont Police Department|101 E Main St||504483 324029|
p|Fruitport Township Police Department|5825 Airline Rd||487011 288315|
p|Gagetown Police Department|6437 South St||721983 348863|
p|Galien Police Department|121 S Cleveland Ave||458450 139041|hall
p|Garden City Police Department|6000 Middlebelt Rd||719892 201210|
p|Garfield Township Police Department|466 W Sharon Rd|Fife Lake|566078 448285|
p|Gaylord Police Department|305 E Main St||604537 498219|hall
p|Genesee Township Police Department|7244 N Genesee Rd||693746 287447|
p|Gerald R. Ford International Airport Police|5500 44th St SE|Grand Rapids|538381 259769|airport
p|Gerrish Township Police Department|3075 E Higgins Lake Dr|Roscommon|602418 434189|
p|Gibraltar Police Department|29450 Munro St||732283 175303|hall
p|Gladstone Department of Public Safety|144 4th Ave NE||420347 589506|fire,use=420449 589327,fire
p|Gladwin Police Department|1000 W Cedar Ave||620769 381987|hall
p|Grand Beach-Michiana Police Department|4000 Cherokee Dr|Michiana|432584 134835|
p|Grand Blanc Police Department|203 E Grand Blanc Rd||693164 266688|hall
p|Grand Blanc Township Police Department|5405 S Saginaw St|Grand Blanc Twp|690974 269473|
p|Grand Haven Department of Public Safety|525 Washington Ave||481562 279074|fire
p|Grand Ledge Police Department|310 Greenwood St||602954 245752|hall
p|Grand Rapids Community College Police|25 Lyon St NE|Grand Rapids|527032 268596|campus,use=526971 268603
p|Grand Rapids Police Department|1 Monroe Center St NW||526886 268137|
p|Grand Traverse Band Tribal Police|2605 N West Bay Shore Dr|Suttons Bay|530977 496640|tribal
p|Grand Valley State University Police|1 Campus Dr|Allendale|508945 267978|campus,in=college
p|Grandville Police Department|3181 Wilson Ave SW||519182 261806|
p|Grant Police Department|280 S Maple St||515234 308939|hall
p|Grayling Police Department|1020 City Blvd||601101 458385|hall
p|Green Oak Township Police Department|9400 Whitmore Lake Rd|Brighton|684044 215505|
p|Greenville Department of Public Safety|415 S Lafayette St||560546 292078|fire
p|Grosse Ile Township Police Department|24525 Meridian Rd||734714 179400|fire
p|Grosse Pointe Department of Public Safety|17145 Maumee Ave||754051 208702|fire
p|Grosse Pointe Farms Department of Public Safety|90 Kerby Rd||755563 211018|hall,fire
p|Grosse Pointe Park Department of Public Safety|15115 E Jefferson Ave||751965 207531|hall,fire
p|Grosse Pointe Shores Department of Public Safety|795 Lake Shore Rd||756755 214411|hall,fire
p|Grosse Pointe Woods Department of Public Safety|20025 Mack Plaza Dr||754037 213789|hall,fire
p|Gun Lake Tribe Public Safety|2869 Mno-Bmadzewen Way|Shelbyville|528568 230847|tribal
p|Hamburg Township Police Department|10409 Merrill Rd||679101 213522|
p|Hampton Township Department of Public Safety|745 W Center Rd|Essexville|676740 340412|fire
p|Hamtramck Police Department|3401 Evaline St||742428 209738|hall
p|Hancock Police Department|399 Quincy St||303821 733764|hall
p|Hannahville Tribal Police Department|N14911 Hannahville B1 Rd|Wilson|395041 568143|tribal
p|Harbor Beach Police Department|766 State St||768067 370989|hall
p|Harbor Springs Police Department|170 Zoll St||579886 542704|
p|Harper Woods Police Department|19617 Harper Ave||752851 213853|hall
p|Hart Police Department|407 S State St||470482 349780|hall
p|Hartford Police Department|19 W Main St||486061 184041|hall
p|Hastings Police Department|201 E State St||558412 233404|hall
p|Hazel Park Police Department|111 E 9 Mile Rd||737992 216553|hall
p|Hesperia Police Department|33 E Michigan Ave||496694 335626|hall
p|Highland Park Police Department|12050 Woodward Ave||739377 209169|hall
p|Hillsdale Police Department|97 N Broad St||613354 153502|hall
p|Holland Department of Public Safety|89 W 8th St||490757 248856|fire,use=490757 248856
p|Holly Police Department|315 S Broad St||694031 251484|
p|Home Township Police Department|1251 E Howard City Edmore Rd|Edmore|576049 317898|
p|Houghton Police Department|616 Shelden Ave||305171 733180|hall
p|Howell Police Department|611 E Grand River Ave||670180 230372|
p|Hudson Police Department|205 Railroad St||636409 146471|
p|Huntington Woods Department of Public Safety|12755 W 11 Mile Rd||732030 219310|fire
p|Huron Potawatomi Tribal Police Department|2221 1 1/2 Mile Rd|Fulton|560994 173060|tribal
p|Huron Township Police Department|36500 S Huron Rd|New Boston|715111 179866|
p|Imlay City Police Department|395 E 3rd St||738372 279051|
p|Indianfields Township Police Department|1633 Mertz Rd|Caro|711304 326930|hall
p|Inkster Police Department|26279 Michigan Ave||722668 197541|
p|Ionia Department of Public Safety|239 E Adams St||576668 270558|fire
p|Iron Mountain Police Department|111 E Fleshiem St||339323 587645|
p|Iron River Police Department|106 W Genesee St||295993 618905|hall,use=295836 618931
p|Ironwood Department of Public Safety|123 W McLeod Ave||179710 664048|fire
p|Ishpeming Police Department|100 E Division St||371587 661081|fire
p|Ishpeming Township Police Department|1575 US 41 W||368568 660960|use=368430 660962,hall
p|Jackson Police Department|216 E Washington Ave||631675 189667|
p|Jonesville Police Department|116 W Chicago St||610438 160049|hall
p|Kalamazoo Department of Public Safety|150 E Crosstown Pkwy||534405 192216|hall,fire
p|Kalamazoo Township Police Department|1720 Riverview Dr||535385 195451|hall,fire
p|Kalamazoo Valley Community College Public Safety|6767 W O Ave|Kalamazoo|526205 186273|campus,in=college
p|Kalkaska Department of Public Safety|200 Hyde St||564807 464376|hall,fire
p|Keego Harbor Police Department|2025 Beechmont St||717874 232224|
p|Kellogg Community College Public Safety|450 North Ave|Battle Creek|567566 198407|campus,in=college
p|Kentwood Police Department|4742 Walma Ave SE||532919 258547|
p|Keweenaw Bay Tribal Police Department|16429 Beartown Rd|Baraga|308354 695033|tribal,use=308375 694924
p|Kinde Police Department|405 Main St||741100 380856|hall
p|Kingsford Department of Public Safety|510 S Westwood Ave||336826 585769|fire
p|Kingston Police Department|3655 Ross St||727810 321722|fire
p|Kinross Township Police Department|4884 W Curtis St|Kincheloe|618118 635771|hall
p|L'Anse Police Department|101 N Main St||312487 692499|hall,fire
p|Lac Vieux Desert Tribal Police Department|E23924 Pow Wow Trl|Watersmeet|255276 641176|tribal
p|Laingsburg Police Department|114 S Woodhull Rd||634556 261280|hall
p|Lake Angelus Police Department|3575 Baldwin Rd||720230 241885|
p|Lake Linden Police Department|401 Calumet St||317360 740595|
p|Lake Odessa Police Department|839 4th Ave||570339 248157|hall
p|Lake Orion Police Department|21 E Church St||725629 252272|hall
p|Lakeview Police Department|315 Lincoln Ave||558207 321580|hall
p|Lansing Community College Police|411 N Grand Ave|Lansing|618480 244041|campus,use=618427 244114,in=college
p|Lansing Police Department|120 W Michigan Ave||618306 243600|fire,use=618317 243629/618337 243626
p|Lansing Police Operations Center|5815 Wise Rd|Lansing|615426 236897|
p|Lansing Township Police Department|3209 W Michigan Ave||615032 243539|
p|Lapeer Police Department|2300 W Genesee St||717194 281251|fire
p|Lapeer Township Police Department|1500 Morris Rd||721190 277449|
p|Lathrup Village Police Department|27400 Southfield Rd||728189 219479|
p|Laurium Police Department|310 Hecla St||314922 745621|hall
p|Lawrence Police Department|157 N Paw Paw St||495638 185503|hall
p|Lawton Police Department|125 S Main St||512350 179619|hall,fire
p|Lennon Police Department|11910 E Lennon Rd||665515 272511|fire
p|Leslie Police Department|151 Commercial St||628908 212309|hall
p|Lexington Police Department|7227 Huron Ave||781251 307844|
p|Lincoln Park Police Department|1427 Cleophus Pkwy||732419 192830|
p|Lincoln Township Police Department|5599 Cleveland Ave|Stevensville|458953 162957|
p|Linden Police Department|132 E Broad St||681243 253978|hall,fire
p|Litchfield Police Department|221 Jonesville St||602753 166657|hall,fire
p|Little River Band Public Safety|3031 Domres Rd|Manistee|480524 417121|tribal,use=480487 417208
p|Little Traverse Bay Bands Tribal Police|7500 Odawa Cir|Harbor Springs|584356 543455|tribal
p|Livonia Police Department|15050 Farmington Rd||716174 208281|
p|Lowell Police Department|111 N Monroe St||553994 265166|
p|Ludington Police Department|408 S Harrison St||463982 377912|
p|Luna Pier Police Department|4357 Buckeye St||712329 143265|hall
p|Mackinac Island Police Department|7374 Market St||607043 589528|
p|Mackinac Island Police Substation||Mackinac Island|606240 590817|
p|Mackinaw City Police Department|102 S Huron Ave||598853 581805|hall,use=598866 581832
p|Macomb Community College Police|14500 E 12 Mile Rd|Warren|748436 221894|campus
p|Madison Heights Police Department|280 W 13 Mile Rd||737284 223162|
p|Madison Township Police Department|4008 S Adrian Hwy|Adrian|662368 147411|hall,fire
p|Mancelona Police Department|120 W State St||573856 483878|hall
p|Manistee Police Department|70 Maple St||473971 410676|hall
p|Manistique Department of Public Safety|300 N Maple St||480927 601369|hall,fire
p|Manton Police Department|402 N Michigan Ave||547756 429407|hall,fire
p|Marenisco Township Police Department|314 Hall St||215672 654080|
p|Marine City Police Department|375 S Parker St||786386 246591|
p|Marlette Police Department|6436 Morris St||736652 312625|hall
p|Marquette Police Department|300 W Baraga Ave||392571 666511|hall
p|Marshall Police Department|714 Old US 27 N||585389 193250|hall|Michigan State Police Marshall Post, Calhoun County Sheriff's Office
p|Marysville Police Department|1355 Delaware Ave||787684 268368|fire
p|Mason Police Department|201 W Ash St||627429 226588|
p|Mattawan Police Department|24221 Front Ave||517426 184210|hall
p|Mayville Police Department|5950 Fox St||714308 313123|
p|Melvindale Police Department|3100 Oakwood Blvd||731773 196285|hall,use=731812 196309
p|Memphis Police Department|80688 Union St||763740 265673|
p|Mendon Police Department|160 W Main St||545291 162014|
p|Menominee Police Department|2509 10th St||372929 509022|
p|Meridian Township Police Department|5151 Marsh Rd|Okemos|629674 243272|hall
p|Metamora Township Police Department|736 W Dryden Rd||719437 269551|
p|Metro Police Authority of Genesee County|5420 Hill 23 Dr|Flint|685342 268751|
p|Michigan State University Police|1120 Red Cedar Rd|East Lansing|624066 242336|campus
p|Michigan Tech Public Safety|206 MacInnes Dr|Houghton|307000 732478|new=306989 732473/307009 732467/307013 732480/306993 732486
p|Milan Police Department|147 Wabash St||691435 172792|
p|Milford Police Department|1100 Atlantic St||697723 229099|hall
p|Millington Police Department|8569 State Rd||700287 306156|
p|Minden City Police Department|1585 1st St||759789 351681|fire
p|Montague Police Department|8778 Ferry St||471108 318593|hall
p|Montrose Township Police Department|11444 N Seymour Rd||672232 293748|hall,fire
p|Morenci Police Department|118 Orchard St||648273 131425|hall
p|Morrice Police Department|401 Main St||648740 255894|hall,fire
p|Mott Community College Public Safety|1401 E Court St|Flint|689638 276864|campus
p|Mount Morris Police Department|11649 N Saginaw St||687341 287885|hall
p|Mount Morris Township Police Department|5447 Bicentennial Dr||683872 284398|hall
p|Mount Pleasant Police Department|804 E High St||599398 339173|hall
p|Munising Police Department|301 E Superior St||449727 651057|hall
p|Muskegon Heights Police Department|2715 Baker St||480096 294586|fire
p|Muskegon Police Department|980 Jefferson St||479815 298231|hall
p|Muskegon Township Police Department|1990 E Apple Ave||484046 298229|
p|Napoleon Township Police Department|6755 Brooklyn Rd||643488 181127|
p|Nashville Police Department|203 N Main St||574259 228568|hall
p|Negaunee Police Department|319 W Case St||376185 662111|hall
p|New Baltimore Police Department|37885 Green St||768572 242676|
p|New Buffalo Police Department|224 W Buffalo St||437843 138317|hall
p|New Era Police Department|4775 1st St||472006 334292|
p|New Lothrop Police Department|7507 Orchard St||665004 287094|
p|Newaygo Police Department|28 N State Rd||516152 318792|hall
p|Niles Police Department|1600 Silverbrook Ave||480285 140792||Michigan State Police Niles Post
p|North Muskegon Police Department|1114 Ruddiman Dr||477761 300268|
p|Northern Michigan University Police|1401 Presque Isle Ave|Marquette|392439 668105|campus,in=college
p|Northfield Township Police Department|8350 Main St|Whitmore Lake|684131 208855|fire
p|Northville Police Department|215 W Main St||706727 212051|hall,fire
p|Northville Township Department of Public Safety|41600 6 Mile Rd|Northville|709948 211317|fire
p|Norton Shores Police Department|4814 Henry St||478439 290459|hall
p|Norway Police Department|915 Main St||351557 583713|hall
p|Novi Police Department|45125 W 10 Mile Rd||706600 215830|hall
p|Oak Park Department of Public Safety|13800 Oak Park Blvd||731371 216811|fire
p|Oakland Community College Public Safety|2900 Featherstone Rd|Auburn Hills|727362 236651|campus,use=727467 236680
p|Oakland University Police|201 Meadow Brook Rd|Rochester|727735 239469|campus
p|Oakley Police Department|318 S Main St||648751 289379|hall
p|Old Detroit Police Headquarters|1300 Beaubien St|Detroit|743477 202751|closed=2013
p|Olivet Police Department|117 S Main St||588405 211207|hall
p|Ontwa Township-Edwardsburg Police Department|26296 US 12|Edwardsburg|493765 138709|
p|Orchard Lake Police Department|3955 Orchard Lake Rd||716544 229147|
p|Oscoda Township Police Department|110 S State St||712343 433270|
p|Otisville Police Department|300 East St||701562 293972|
p|Otsego Police Department|127 Court St||524946 212363|
p|Ovid Police Department|114 E Front St||632637 274008|hall,fire
p|Owendale Police Department|7010 Main St||719866 356774|use=719729 356700,hall,fire
p|Owosso Department of Public Safety|202 S Water St||648797 273394|fire
p|Oxford Police Department|22 W Burdick St||723253 256282|hall
p|Paw Paw Police Department|114 Harry L Bush Blvd||508792 184949|
p|Peck Police Department|30 E Lapeer St||758242 305813|hall
p|Pentwater Police Department|326 S Hancock St||465017 358682|
p|Perry Police Department|203 W Polly St||645246 254456|
p|Petoskey Department of Public Safety|101 E Lake St||581245 536469|hall,fire
p|Pigeon Police Department|29 S Main St||719298 367883|hall
p|Pinckney Police Department|220 S Howell St||668725 213792|hall
p|Pittsfield Township Police Department|6227 W Michigan Ave|Ann Arbor|689499 185615|fire
p|Plainwell Department of Public Safety|119 Island Ave||528876 210696|fire
p|Pleasant Ridge Police Department|23925 Woodward Ave||734719 217392|hall
p|Plymouth Police Department|201 S Main St||708404 205584|hall,fire
p|Plymouth Township Police Department|9955 N Haggerty Rd||710214 204434|fire
p|Pokagon Band Tribal Police|58620 Sink Rd|Dowagiac|483546 154986|tribal
p|Port Austin Police Department|17 W State St||740620 392544|fire,use=740584 392539,hall
p|Port Huron Police Department|100 McMorran Blvd||791713 276059|hall,fire
p|Portage Department of Public Safety|7810 Shaver Rd||533733 183794|fire
p|Portland Police Department|773 E Grand River Ave||590121 258114|fire
p|Potterville Police Department|319 N Nelson St||603157 231679|hall
p|Prairieville Township Police Department|10115 S Norris Rd|Delton|544727 217596|hall
p|Quincy Police Department|47 Cole St||591963 155723|
p|Raisin Township Police Department|5525 Occidental Hwy|Tecumseh|668819 159155|
p|Reading Police Department|109 S Main St||603894 144056|
p|Redford Township Police Department|25833 Elsinore St||722298 208972|
p|Reed City Police Department|227 E Lincoln Ave||539466 369052|hall
p|Reese Police Department|2073 Gates St||686255 324584|hall
p|Richfield Township Department of Public Safety|1410 N St Helen Rd|St Helen|626630 423818|fire
p|Richfield Township Police Department|5381 N State Rd|Davison|701698 284979|hall
p|Richland Police Department|8100 N 32nd St||544748 203160|hall
p|Richland Township Police Department|1180 N Hemlock Rd|Hemlock|643220 320802|
p|Richmond Police Department|36725 Division Rd||765761 256265|hall
p|River Rouge Police Department|10600 W Jefferson Ave||736130 195468|hall,fire
p|Riverview Police Department|14100 Civic Park Dr||731543 184636|hall
p|Rochester Police Department|400 6th St||734362 241017|hall
p|Rockford Department of Public Safety|7 S Monroe St||535751 285463|hall,fire
p|Rockwood Police Department|32409 Fort Rd||727572 172710|hall,fire
p|Rogers City Police Department|193 E Michigan Ave||670725 543325|hall,fire
p|Romeo Police Department|121 W St Clair St||743962 254570|hall
p|Romulus Police Department|11165 Olive St||714693 188994|
p|Roosevelt Park Police Department|900 Oak Ridge Rd||478285 294501|
p|Rose City Police Department|310 N Williams St||649796 431980|fire
p|Roseville Police Department|29753 Gratiot Ave||752381 223065|
p|Rothbury Police Department|7804 S Michigan Ave||471816 328096|hall
p|Royal Oak Police Department|450 E 11 Mile Rd||734877 219480|use=734877 219480
p|Saginaw Chippewa Tribal Police Department|6954 E Broadway Rd|Mount Pleasant|604051 339993|tribal
p|Saginaw Police Department|612 Federal Ave||667004 322037|
p|Saginaw Township Police Department|4930 Shattuck Rd||660573 324218|
p|Saginaw Valley State University Police|7400 Bay Rd|University Center|664340 331204|campus,use=664344 331160
p|Saline Police Department|100 N Harris St||683353 182332|hall
p|Sandusky Police Department|26 W Speaker St||756361 323614|hall
p|Sault Ste. Marie Police Department|401 Hursley St|Sault Ste Marie|626914 661382|hall
p|Sault Tribe Police Department|2175 Shunk Rd|Sault Ste Marie|628693 659528|tribal
p|Schoolcraft College Police|18600 Haggerty Rd|Livonia|711632 210805|campus,use=711432 210622
p|Schoolcraft Police Department|442 N Grand St||529935 174346|
p|Scottville Police Department|105 N Main St||477413 378235|hall
p|Sebewaing Police Department|125 W Main St||704919 356592|
p|Shelby Police Department|218 N Michigan Ave||470498 340174|
p|Shelby Township Police Department|52530 Van Dyke Ave|Shelby Twp|743043 241011|
p|Shepherd Police Department|251 W Wright Ave||605356 331180|hall
p|Silver Creek Township Police Department|32764 Dixon St|Dowagiac|483315 167370|hall
p|Somerset Township Police Department|12715 E Chicago Rd|Somerset Center|631730 167831|
p|South Haven Police Department|90 Blue Star Hwy||478479 206538|
p|South Lyon Police Department|219 Whipple St||692759 215045|
p|South Rockwood Police Department|5676 Carleton Rockwood Rd||725628 171739|hall
p|Southfield Police Department|26000 Evergreen Rd||726926 218268|
p|Southgate Police Department|14710 Reaume Pkwy||730323 187513|
p|Sparta Police Department|260 W Division St||522906 289970|
p|Spring Arbor Township Police Department|107 E Main St||619308 184913|
p|Springport Township Police Department|137 E Main St||607116 203952|hall
p|St. Charles Police Department|110 W Spruce St|St Charles|650401 307073|hall
p|St. Clair Police Department|547 N Carney Dr|St Clair|785603 259432|hall
p|St. Clair Shores Police Department|27665 Jefferson Ave|St Clair Shores|755437 220945|
p|St. Ignace Police Department|396 N State St|St Ignace|598112 591932|hall
p|St. Johns Police Department|409 S Whittemore St|St Johns|618027 272864|
p|St. Joseph Department of Public Safety|700 Broad St|St Joseph|460122 173120|hall,fire
p|St. Joseph Township Police Department|3000 Washington Ave|St Joseph|459608 168105|hall,fire
p|St. Louis Police Department|300 N Mill St|St Louis|612538 318754|hall
p|Stanton Police Department|225 S Camburn St||574396 304810|hall
p|Sterling Heights Police Department|40333 Dodge Park Rd||744946 231122|
p|Stockbridge Police Department|1009 S Clinton St||649660 211627|fire
p|Sturgis Police Department|122 N Nottawa St||548191 139074|
p|Sumpter Township Police Department|23501 Sumpter Rd|Belleville|708056 178816|
p|Sylvan Lake Police Department|1820 Inverness St||718909 232620|hall
p|Tawas Police Authority|810 W Westover St|East Tawas|699270 417232|
p|Taylor Police Department|23515 Goddard Rd||725754 189846|
p|Tecumseh Police Department|309 E Chicago Blvd||670462 163752|hall
p|Thomas Township Police Department|8215 Shields Dr|Saginaw|655633 320431|fire
p|Three Oaks Police Department|14 E Maple St||449323 139192|
p|Three Rivers Police Department|333 W Michigan Ave||530075 154786|hall,fire
p|Tittabawassee Township Police Department|355 Church St|Freeland|651857 332024|fire
p|Traverse City Police Downtown Substation||Traverse City|529492 468000|use=529464 467966
p|Trenton Police Department|2872 W Jefferson Ave||733018 180561|
p|Troy Police Department|500 W Big Beaver Rd||733325 227765|hall,use=733325 227765
p|Tuscarora Township Police Department|3546 S Straits Hwy|Indian River|608361 540841|
p|Ubly Police Department|2272 Bingham St||747147 355692|
p|Unadilla Township Police Department|126 Webb St|Gregory|657483 213871|
p|Union City Police Department|101 S Broadway St||571596 168747|
p|Unionville Police Department|6454 Merry St||704254 347785|hall
p|University of Michigan Public Safety|1239 Kipke Dr|Ann Arbor|685947 193071|campus
p|University of Michigan-Dearborn Police|4901 Evergreen Rd|Dearborn|727795 200446|campus,use=727762 200476,in=college
p|University of Michigan-Flint Public Safety|602 Mill St|Flint|688428 277170|campus
p|Utica Police Department|7550 Auburn Rd||742872 234904|hall
p|Van Buren Township Police Department|46425 Tyler Rd|Belleville|706611 190102|hall,fire
p|Vassar Police Department|287 E Huron Ave||695896 316172|
p|Vernon Police Department|120 E Main St||660418 267279|hall
p|Vicksburg Police Department|126 N Kalamazoo Ave||538701 174583|
p|Walker Police Department|4343 Remembrance Rd NW||518171 273035|fire
p|Walkerville Police Department|121 S East St||489893 351401|hall
p|Walled Lake Police Department|1499 E West Maple Rd||707431 224102|hall
p|Warren Police Department|29900 S Civic Center Blvd||744298 222447|
p|Washtenaw Community College Public Safety|4800 E Huron River Dr|Ann Arbor|692205 193196|campus
p|Waterford Township Police Department|5150 Civic Center Dr||713685 238981|
p|Watersmeet Township Police Department|N4684 US 45||254862 640070|
p|Watervliet Police Department|158 W Pleasant St||478308 181973|hall
p|Wayland Police Department|160 W Superior St||528998 235962|fire
p|Wayne County Airport Authority Public Safety|31399 E Service Dr|Romulus|718925 189241|airport
p|Wayne County Community College Police|1001 W Fort St|Detroit|742410 201652|campus,in=college
p|Wayne Police Department|33701 Michigan Ave||716588 195723|
p|Wayne State University Police|6050 Cass Ave|Detroit|740999 205865|campus
p|West Bloomfield Township Police Department|4530 Walnut Lake Rd||715539 226640|
p|West Branch Police Department|130 Page St||641055 415249|
p|Western Michigan University Police|511 Monroe St|Kalamazoo|532573 193032|campus
p|Westland Police Department|36701 Ford Rd||713837 200370|hall
p|White Cloud Police Department|12 N Charles St||518327 333684|hall
p|White Lake Township Police Department|7525 Highland Rd||703831 236317|hall
p|White Pigeon Police Department|103 S Kalamazoo St||529605 138663|hall
p|Whitehall Police Department|405 E Colby St||472133 317637|hall
p|Williamston Police Department|175 E Grand River Ave||640683 239053|
p|Wixom Police Department|49045 Pontiac Trl||702512 222273|hall
p|Wolverine Lake Police Department|425 Glengary Rd||706360 226573|hall
p|Woodhaven Police Department|21869 West Rd||727475 180094|hall
p|Woodland Township Police Department|156 S Main St||570713 242099|fire
p|Wyandotte Police Department|2015 Biddle Ave||735235 188827|
p|Wyoming Police Department|2300 De Hoop Ave SW||524586 263484|
p|Yale Police Department|111 W Mechanic St||760126 291470|hall
p|Ypsilanti Police Department|505 W Michigan Ave||696303 190584|
p|Zeeland Police Department|29 W Main Ave||498222 251333|fire
p|Zilwaukee Police Department|319 Tittabawassee Rd||668017 327454|
m|Michigan State Police Alpena Post|3283 W Washington Ave|Alpena|698975 504271|
m|Michigan State Police Brighton Post|4803 S Old US 23|Brighton|684859 223570|
m|Michigan State Police Cadillac Post|7711 US 131|Cadillac|548156 408567|
m|Michigan State Police Calumet Post|55195 US 41|Calumet|313615 743506|
m|Michigan State Police Caro Post|1485 Cleaver Rd|Caro|710896 332023|
m|Michigan State Police Cheboygan Detachment|977 Pine St|Cheboygan|618473 564991|
m|Michigan State Police Coldwater Detachment|186 E State St|Coldwater|583461 156693|
m|Michigan State Police Corunna Detachment|706 W Corunna Ave|Corunna|652096 272094|
m|Michigan State Police Flint Post|4481 Corunna Rd|Flint|681555 274739|
m|Michigan State Police Gaylord Post|563 S Otsego Ave|Gaylord|604040 497515|
m|Michigan State Police Gladstone Post|922 Lake Shore Dr|Gladstone|420743 588239|
m|Michigan State Police Grand Haven Detachment|1622 S Beacon Blvd|Grand Haven|481984 277190|use=482038 277111
m|Michigan State Police Grand Rapids Post|345 Northland Dr NE|Rockford|536399 286332|
m|Michigan State Police Groveland Detachment|14645 Dixie Hwy|Holly|700322 254731|
m|Michigan State Police Hart Post|3793 W Polk Rd|Hart|469766 348625|
m|Michigan State Police Houghton Lake Post|9011 W Lake City Rd|Houghton Lake|595977 421144|
m|Michigan State Police Iron Mountain Post|1916 N Stephenson Ave|Iron Mountain|340711 590147|
m|Michigan State Police Iron River Detachment|897 Lalley Rd|Iron River|296784 619508|use=296776 619482
m|Michigan State Police Jackson Post|3401 Cooper St|Jackson|632048 194759|
m|Michigan State Police Jonesville Detachment|476 E Chicago St|Jonesville|611553 160570|
m|Michigan State Police Lakeview Post|10300 Howard City Edmore Rd|Lakeview|557479 320318|
m|Michigan State Police Lansing Post|7119 N Canal Rd|Lansing|609446 236485|
m|Michigan State Police Lapeer Post|975 S Main St|Lapeer|717982 279736|
m|Michigan State Police Manistique Detachment|5900 US 2 W|Manistique|480983 600043|
m|Michigan State Police Metro North Post|14350 W 10 Mile Rd|Oak Park|730785 217693|
m|Michigan State Police Metro South Post|12111 Telegraph Rd|Taylor|725345 189086|
m|Michigan State Police Monroe Post|300 Jones Ave|Monroe|715461 153996|
m|Michigan State Police Mount Pleasant Post|3580 S Isabella Rd|Mount Pleasant|600868 338287|
m|Michigan State Police Negaunee Post|180 US 41 E|Negaunee|380832 665312|
m|Michigan State Police Newberry Detachment|7942 M 123|Newberry|537577 643897|
m|Michigan State Police Paw Paw Post|43255 60th Ave|Paw Paw|502432 183319|
m|Michigan State Police Petoskey Detachment|1200 M 119|Petoskey|584993 538175|
m|Michigan State Police Sault Ste. Marie Post|3900 I 75 Business Spur|Sault Ste Marie|624855 658315|
m|Michigan State Police Second District Headquarters|18050 Deering Ave|Livonia|720384 211140|
m|Michigan State Police St. Ignace Post|917 Boulevard Dr|St Ignace|598840 589285|
m|Michigan State Police Sylvan Detachment|18027 W Old US 12|Chelsea|658801 195016|
m|Michigan State Police Traverse City Post|218 W 14th St|Traverse City|529478 466762|
m|Michigan State Police Tri-City Post|2402 W Salzburg Rd|Freeland|649593 338647|
m|Michigan State Police Wakefield Post|500 Lake Shore Dr|Wakefield|197410 665929|
m|Michigan State Police Wayland Post|544 N Main St|Wayland|529124 236669|
m|Michigan State Police West Branch Post|496 E Houghton Ave|West Branch|642476 415446|
h|Michigan State Police Headquarters|7150 Harris Dr|Dimondale|609223 236423|
a|Detroit Police Firing Range|9081 Spinoza Dr|Detroit|726281 204868|
a|Detroit Police Training Center|6050 Linwood St|Detroit|739033 204932|
a|Michigan State Police Training Academy|7426 N Canal Rd|Lansing|609622 236929|
a|Troy Fire and Police Training Center|4850 John R Rd|Troy|737064 230804|
l|Michigan State Police Bridgeport Forensic Laboratory|6296 Dixie Hwy|Bridgeport|672067 313804|
l|Michigan State Police Grand Rapids Forensic Laboratory|720 Fuller Ave NE|Grand Rapids|529335 269385|
l|Michigan State Police Grayling Forensic Laboratory|103 S James St|Grayling|602026 457213|
l|Michigan State Police Lansing Forensic Laboratory|7320 N Canal Rd|Lansing|609660 236763|
l|Michigan State Police Marquette Forensic Laboratory|1924 Industrial Pkwy|Marquette|391378 669310|
l|Michigan State Police Sterling Heights Forensic Laboratory|42800 Merrill Rd|Sterling Heights|742186 232860|
s|Charlevoix County Sheriff's Boyne Falls Substation|2290 Railroad St|Boyne Falls|585192 513957|
s|Eaton County Sheriff's Delta Township Substation|7736 Administration Dr|Lansing|609269 244400|
s|Genesee County Sheriff's Fenton Township Station|12060 Mantawauka Dr|Fenton|686381 258443|
s|Grand Traverse County Sheriff's Office|851 Woodmere Ave|Traverse City|530950 466781||Traverse City Police Department
s|Ingham County Sheriff's Delhi Division|2045 Cedar St|Holt|621471 233407|
s|Kent County Sheriff's North Substation|790 17 Mile Rd NW|Kent City|524926 296526|
s|Kent County Sheriff's South Substation|8557 Kalamazoo Ave SE|Caledonia|530431 251155|
s|Livingston County Sheriff's Hartland Substation|10490 Highland Rd|Hartland|684824 233936|
s|Luce County Sheriff's Office|411 W Harrie St|Newberry|537174 644644|
s|Macomb County Sheriff's Marine Division|33125 S River Rd|Harrison Twp|764169 232146|
s|Midland County Sheriff's Office|2727 Rodd St||642842 342951||Midland Police Department
s|Monroe County Sheriff's Bedford Substation|8100 Jackman Rd|Temperance|700637 137742|
s|Monroe County Sheriff's Petersburg Substation||Petersburg|689588 152850|
s|Oakland County Sheriff's Brandon Substation|15 South St|Ortonville|708632 258921|
s|Oakland County Sheriff's Highland Substation|165 N John St|Highland|695015 234806|
s|Oakland County Sheriff's Lyon Substation|58000 Grand River Ave|New Hudson|694724 221079|
s|Oakland County Sheriff's Oakland Township Substation|4391 Collins Rd|Rochester|732221 246610|
s|Oakland County Sheriff's Office|1200 N Telegraph Rd|Pontiac|718464 237976|
s|Oakland County Sheriff's Orion Substation|2525 Joslyn Rd|Lake Orion|722352 247178|
s|Oakland County Sheriff's Pontiac Substation|110 E Pike St|Pontiac|722240 235477|
s|Oakland County Sheriff's Rochester Hills Substation|750 Barclay Cir|Rochester Hills|735498 236200|
s|Ottawa County Sheriff's Office|12220 Fillmore St|West Olive|492740 265750|
s|Presque Isle County Sheriff's Onaway Substation||Onaway|638463 535586|
s|Washtenaw County Sheriff's Superior Township Station|3040 N Prospect Rd|Ypsilanti|697390 197897|
s|Wayne County Sheriff's Marine Division|4 Grosse Ile Pkwy|Trenton|733056 179215|
s|Wayne County Sheriff's Office|4747 Woodward Ave|Detroit|741659 204816|
s|Wayne County Sheriff's Parks Division||Westland|712991 205166|
s|Wayne County Sheriff's Westland Station|3100 Henry Ruff Rd|Westland|719209 196595|
s|Ypsilanti Township Law Enforcement Center|1501 S Huron Rd|Ypsilanti|696496 188260|
j|Alcona County Sheriff's Office|214 W Main St|Harrisville|714124 459655|beds=31
j|Alger County Sheriff's Office|101 E Varnum St|Munising|449249 650816|fire,beds=25,use=449249 650830
j|Allegan County Sheriff's Office|640 River St||512408 221178|beds=225
j|Alpena County Sheriff's Office|320 Johnson St||692680 504021|beds=69
j|Antrim County Sheriff's Office|207 E Cayuga St|Bellaire|562318 491860|beds=54
j|Arenac County Sheriff's Office|126 N Grove St|Standish|663726 383451|beds=46
j|Baraga County Sheriff's Office|940 US 41|L'Anse|313424 691436|beds=26
j|Barry County Sheriff's Office|1212 W State St|Hastings|556998 233179|beds=98
j|Bay County Sheriff's Office|503 3rd St|Bay City|670531 341108|beds=249|Bay City Department of Public Safety
j|Benzie County Sheriff's Office|505 S Michigan Ave|Beulah|492447 452543|beds=47
j|Berrien County Sheriff's Office|919 Port St|St Joseph|460503 173308|beds=341
j|Branch County Sheriff's Office|580 N Marshall Rd|Coldwater|582676 157969|beds=142,use=582510 157829/582657 157851
j|Calhoun County Sheriff's Office|161 E Michigan Ave|Battle Creek|567787 196559|beds=630
j|Cass County Sheriff's Office|321 M 62|Cassopolis|498361 152097|beds=116
j|Charlevoix County Sheriff's Office|1000 Grant St||557578 528987|beds=89
j|Cheboygan County Sheriff's Office|870 S Main St||618251 565320|beds=82
j|Chippewa County Sheriff's Office|325 Court St|Sault Ste Marie|626799 661960|beds=175
j|Clare County Sheriff's Office|255 W Main St|Harrison|595674 385997|beds=172
j|Clinton County Sheriff's Office|1347 E Townsend Rd|St Johns|619331 271931|beds=236
j|Crawford County Sheriff's Office|200 W Michigan Ave|Grayling|601595 457307|beds=51
j|Delta County Sheriff's Office|2800 College Ave|Escanaba|415269 580994|beds=85
j|Dickinson County Sheriff's Office|300 E D St|Iron Mountain|339536 586971|beds=71
j|Eaton County Sheriff's Office|1025 Independence Blvd|Charlotte|594579 226145|beds=374
j|Emmet County Sheriff's Office|450 Bay St|Petoskey|581794 536530|beds=104
j|Genesee County Sheriff's Office|1002 S Saginaw St|Flint|688323 275961|beds=580
j|Gladwin County Sheriff's Office|501 W Cedar Ave||620773 382103|beds=84
j|Gogebic County Sheriff's Office|100 W Iron St|Bessemer|188765 666947|beds=32
j|Gratiot County Sheriff's Office|226 E Center St|Ithaca|613009 305443|beds=70
j|Hillsdale County Sheriff's Office|165 W Fayette St||612271 154222|beds=67
j|Houghton County Sheriff's Office|403 E Houghton Ave||304968 732906|beds=54,use=305029 732967
j|Huron County Sheriff's Office|120 S Heisterman St|Bad Axe|741250 365528|beds=70
j|Ingham County Sheriff's Office|630 N Cedar St|Mason|626524 227631|beds=665,use=626678 227821,floors=2
j|Ionia County Sheriff's Office|133 E Adams St||576361 270575|beds=141,use=576383 270518
j|Iosco County Sheriff's Office|428 W Lake St|Tawas City|698008 415984|beds=63
j|Iron County Sheriff's Office|2 S 6th St|Crystal Falls|319368 618732|beds=50,use=319333 618772
j|Isabella County Sheriff's Office|207 N Court St|Mount Pleasant|598665 340153|beds=196
j|Jackson County Sheriff's Office|212 W Wesley St||631089 189544|beds=442
j|Kalamazoo County Sheriff's Office|1500 Lamont Ave||537066 191802|beds=327
j|Kalkaska County Sheriff's Office|605 N Birch St||564390 465720|beds=61,use=564365 465775
j|Kent County Sheriff's Office|701 Ball Ave NE|Grand Rapids|529869 269335|beds=1471,use=529820 269411/529917 269482/529820 269506
j|Keweenaw County Sheriff's Office|5105 4th St|Mohawk|326786 764930|beds=6
j|Lake County Sheriff's Office|1153 Michigan Ave|Baldwin|511778 372129|beds=48
j|Lapeer County Sheriff's Office|3231 John Conley Dr||715516 279263|beds=123
j|Leelanau County Sheriff's Office|8525 E Government Center Dr|Suttons Bay|524526 493822|beds=80,use=524325 493625
j|Lenawee County Sheriff's Office|405 N Winter St|Adrian|662801 152271|beds=287
j|Livingston County Sheriff's Office|150 S Highlander Way|Howell|667648 231247|beds=411
j|Mackinac County Sheriff's Office|100 S Marley St|St Ignace|598186 591266|beds=28,use=598150 591246
j|Macomb County Sheriff's Office|43565 Elizabeth Rd|Mount Clemens|755001 234401|beds=1238
j|Manistee County Sheriff's Office|1525 E Parkdale Ave||478160 413303|
j|Marquette County Sheriff's Office|236 W Baraga Ave||392664 666512|
j|Mason County Sheriff's Office|302 N Delia St|Ludington|464294 378602|
j|Mecosta County Sheriff's Office|225 S Stewart Ave|Big Rapids|541881 349551|
j|Menominee County Sheriff's Office|831 10th Ave||372977 507467|
j|Missaukee County Sheriff's Office|110 S Pine St|Lake City|562587 420528|
j|Monroe County Sheriff's Office|100 E 2nd St||715725 154900||Monroe Police Department
j|Montcalm County Sheriff's Office|659 N State St|Stanton|573998 306058|
j|Montmorency County Sheriff's Office|11045 M 32|Atlanta|643866 496610|
j|Muskegon County Sheriff's Office|990 Terrace St||480032 298195|
j|Newaygo County Sheriff's Office|300 Williams St|White Cloud|517981 333030|
j|Oceana County Sheriff's Office|216 Lincoln St|Hart|470631 350029|
j|Ogemaw County Sheriff's Office|806 W Wright St|West Branch|639824 415241|fire
j|Ontonagon County Sheriff's Office|620 Conglomerate St||247093 707898|
j|Osceola County Sheriff's Office|325 W Upton Ave|Reed City|538845 369487|
j|Oscoda County Sheriff's Office|301 S Morenci Ave|Mio|648167 457036|
j|Otsego County Sheriff's Office|124 S Court Ave|Gaylord|604096 498072|
j|Presque Isle County Sheriff's Office|267 N 2nd St|Rogers City|670654 543416|fire
j|Roscommon County Sheriff's Office|111 S 2nd St||611575 439274|new=611575 439296/611590 439300/611666 439246/611648 439219/611618 439243/611576 439274
j|Saginaw County Sheriff's Office|311 S Harrison St||664370 320501|use=664399 320497/664363 320569,floors=2
j|Sanilac County Sheriff's Office|65 N Elk St|Sandusky|756365 323992|use=756325 323968
j|Schoolcraft County Sheriff's Office|300 Main St|Manistique|480952 600647|
j|Shiawassee County Sheriff's Office|201 E McArthur St|Corunna|653428 271769|
j|St. Clair County Sheriff's Office|1170 Michigan Rd|Port Huron|786988 271837|
j|St. Joseph County Sheriff's Office|650 E Main St|Centreville|540142 152597|
j|Tuscola County Sheriff's Office|420 Court St|Caro|710690 329900|
j|Van Buren County Sheriff's Office|205 S Kalamazoo St|Paw Paw|508920 185066|
j|Washtenaw County Sheriff's Office|2201 Hogback Rd|Ann Arbor|691369 192215|
j|Wexford County Sheriff's Office|1015 Lincoln St|Cadillac|549142 411726|
c|Grand Traverse County Correctional Facility|320 Washington St|Traverse City|530168 467761|beds=194
c|Jackson County Jail Chanter Road|1995 Chanter Rd|Jackson|632519 193776|use=632599 193716/632567 193775/632634 193810/632564 193850/632620 193851
c|Midland County Jail|101 Fast Ice Dr|Midland|647564 340292|
c|Monroe County Jail Dormitory|7000 E Dunbar Rd|Monroe|716115 152896|
c|Oakland County Jail|1201 N Telegraph Rd|Pontiac|719253 237336|
c|Old Wayne County Jail|525 Clinton St|Detroit|743431 202810|closed=2024
c|Otsego County Sheriff's Work Camp|204 Livingston Blvd|Gaylord|604682 500039|
c|Ottawa County Jail|12130 Fillmore St|West Olive|492915 265466|
c|Wayne County Jail|5301 Russell St|Detroit|742438 205871|beds=2280,use=742474 205865/742389 205875/742423 205824,floors=5
c|William Dickerson Detention Facility|3501 Hamtramck Dr|Hamtramck|742981 208609|closed=2024
y|Allegan County Juvenile Detention Center|2243 33rd St|Allegan|510673 225694|
y|Bay County Juvenile Home|520 W Hampton Rd|Essexville|677304 342960|
y|Bay Pines Center|2425 N 30th St|Escanaba|415006 581209|
y|Berrien County Juvenile Center|6414 Deans Hill Rd|Berrien Center|474648 156077|
y|Calhoun County Juvenile Home|14555 18 1/2 Mile Rd|Marshall|587457 193266|use=587526 193140
y|Genesee Valley Regional Center|4287 W Pasadena Ave|Flint|682003 279580|
y|Ingham County Youth Center|700 E Jolly Rd|Lansing|619277 237785|
y|Jackson County Youth Center|930 Fleming Ave|Jackson|632890 191580|
y|Kalamazoo County Juvenile Home|1424 Gull Rd|Kalamazoo|536004 194956|
y|Kent County Juvenile Detention|1501 Cedar St NE|Grand Rapids|529747 270128|
y|Macomb County Juvenile Justice Center|400 N Rose St|Mount Clemens|754612 234227|
y|Marquette County Youth Home|2111 Division St|Marquette|392166 664643|
y|Midland County Juvenile Care Center|3712 E Ashman St|Midland|646573 343226|
y|Monroe County Youth Center|3600 S Custer Rd|Monroe|710560 156694|
y|Muskegon County Juvenile Transition Center|1830 White Lake Dr|Whitehall|476584 314879|new=476555 314852/476585 314852/476585 314865/476608 314865/476608 314885/476555 314885
y|Oakland County Children's Village|1200 N Telegraph Rd|Waterford|718165 237827|
y|Ottawa County Juvenile Detention Center|12110 Fillmore St|West Olive|492897 265637|
y|Saginaw County Juvenile Center|3360 Hospital Rd|Saginaw|657521 324812|
y|Shawono Center|10 N Howes Lake Rd|Grayling|593873 460046|
y|Spectrum Juvenile Justice Calumet Center|330 Glendale St|Highland Park|738056 209282|
y|Spectrum Juvenile Justice Lincoln Center|1961 Lincoln St|Highland Park|737951 209440|
y|Washtenaw County Juvenile Detention Center|4125 Washtenaw Ave|Ann Arbor|691401 192042|
y|Wayne County Juvenile Detention Facility|1326 St Antoine St|Detroit|743641 202859|closed=2024
b|U.S. Border Patrol Detroit Station|11700 E Jefferson Ave|Detroit|749626 206467|
b|U.S. Border Patrol Gibraltar Station|14801 Middle Gibraltar Rd|Gibraltar|731294 175440|
b|U.S. Border Patrol Marysville Station|2600 Wills St|Marysville|786841 265058|
b|U.S. Border Patrol Sault Ste. Marie Station|208 Bingham Ave|Sault Ste Marie|626916 662181|
"""


PRISONS = """
= Alger Correctional Facility | Munising | II,IV,seg | opened=1990
A 450706 647510
F 450729 647597
G 450624 647528
S 450539 647491, 450747 647801
C 450587 647594, 450621 647660, 450660 647724, 450699 647791
t 450673 647870, 450806 647650, 450629 647374, 450494 647573
b 450466 647206 451366 648106
= Baraga Correctional Facility | Baraga | I,V,seg | opened=1993,beds=868
A 308025 693277
F 308064 693175
G 308147 693126
S 308136 692991, 308173 693032
C 308044 693087, 307975 693094, 307979 693190, 307973 692998, 308042 692996
H 307950 693174
W 308371 693221, 308252 693249
b 307860 692900 308480 693300
= Richard A. Handlon Correctional Facility | Ionia | II | opened=1958
A 572734 270433
F 572801 270561
E 572816 270685
I 572758 270787
C 572693 270779, 572607 270710, 572594 270626, 572676 270553, 572678 270499, 572850 270518
T 572692 270999
W 572910 270688, 572933 270694, 572945 270611
b 572480 270330 572905 271090
= Ionia Correctional Facility | Ionia | II,V | opened=1987
A 573066 270647
G 573079 270785
F 572985 270722
I 572963 270799
D 572989 270910
S 573160 270681, 573238 270683
C 573158 270757, 573235 270759, 573268 270723
t 573047 270980, 573302 270803, 573200 270622
b 572890 270560 573360 271060
= Bellamy Creek Correctional Facility | Ionia | I,II,IV,seg | opened=2001
A 572603 269996
F 572756 270122
I 572636 270078
G 572688 269979
S 572949 270244
C 572752 269985, 572908 270082, 572878 270038, 573016 270081, 573036 270197, 572911 270194
W 572424 270026
b 572480 269700 573200 270400
= Carson City Correctional Facility | Carson City | I,II,IV | opened=1989,beds=2406
A 591430 290709, 591857 290718
F 591505 290674, 591906 290653
G 591495 290565, 591899 290522
I 591649 290680
C 591585 290519, 591398 290499, 591424 290629, 591618 290578, 591359 290565, 591525 290779
D 591973 290498, 592061 290516, 591969 290592, 591873 290597
E 591830 290656
W 591706 290794, 591750 290750
f 591378.0 290722.7, 591884.7 290719.5, 592054.2 290589.0, 592119.3 290591.7, 592119.3 290514.7, 592035.1 290432.6, 591342.2 290431.6, 591287.3 290504.0, 591287.3 290589.3, 591378.0 290680.0, 591378.0 290722.7
= St. Louis Correctional Facility | St. Louis | IV,seg | opened=1999
A 614025 319351
F 613955 319398
G 613953 319310
S 613730 319355
C 613855 319444, 613742 319426, 613797 319436, 613857 319271, 613744 319269, 613801 319278
W 613989 319565
t 614125 319201, 614450 319201, 614125 319461
b 613440 319200 614080 319540
= Central Michigan Correctional Facility | St. Louis | I | opened=1990,beds=2560
b 613400 318800 614150 319195
A 613940 318885, 613912 318900
D 613810 318975, 613635 318998, 613509 319006, 613950 319042, 613905 319125, 613551 319103, 613634 319105, 613807 319093
F 613537 318903, 613954 318957
E 613681 318905
W 613834 318885, 614047 319003
H 613609 318891
T 613623 318858
= Charles Egeler Reception and Guidance Center | Jackson | reception | opened=1934
B 632494 195256, 632503 195143
I 632862 195374, 632827 195162, 632829 195117
R 632670 195690
E 632665 195594
H 632739 195545
D 632510 195546
C 632827 195863
W 632523 195701, 632755 195182, 632994 195286, 632653 195309
t 632746 195490, 632904 195383, 633021 195308, 633072 195260, 632909 195140, 632757 195030
w 632701.3 195030.1, 632756.8 195030.1, 633026.7 195226.4, 633072.5 195228.5, 633069.3 195307.5, 633021.3 195307.5, 632744.7 195490.8, 632692.7 195488.7
f 632421.5 195484.5, 632445.1 195607.5, 632545.2 195715.7, 632613.5 195817.6, 632700.0 195910.0, 632800.0 195934.0, 632880.0 195890.0, 632863.3 195670.9, 632746.2 195495.7
b 632150 194990 633100 195640
= Parnall Correctional Facility | Jackson | I | opened=1926,beds=1696
A 632703 194802
D 632287 194999, 632356 194940, 632778 194920
E 632654 194929, 632758 194864
F 632564 194944
H 632433 194952, 632575 194854
W 632381 194891
I 632889 194965, 632895 194687
f 632420.0 195024.4, 632280.8 195067.5, 632238.4 194962.9, 632340.0 194874.0, 632501.3 194789.3, 632537.0 194844.2, 632596.0 194843.5, 632656.0 194842.0, 632720.4 194831.8, 632845.1 194905.8, 632844.7 194921.1, 632780.0 194958.0, 632732.0 194990.0
= Cooper Street Correctional Facility | Jackson | I | opened=1997,beds=1752
A 631946 195135
D 631871 195246, 632164 195203, 632125 195112, 632105 195323, 632019 195342, 632032 195116, 631942 195299
F 632098 195256
W 631931 195110, 631835 195162
f 631980.7 195387.7, 632218.0 195362.9, 632221.5 195275.8, 632129.6 195047.6, 631818.4 195196.9, 631859.3 195297.3, 631980.7 195387.7
= G. Robert Cotton Correctional Facility | Jackson | I,II,IV | opened=1985
A 632798 194412
F 632775 194504
I 632668 194536
G 632665 194437
C 632754 194307, 632695 194321, 632603 194449
T 632616 194381
D 632531 194489, 632521 194564, 632590 194590
t 632736 194144, 632466 194585
f 632462.9 194583.9, 632561.7 194649.5, 632583.6 194648.5, 632636.5 194595.6, 632680.9 194596.1, 632807.6 194463.9, 632840.8 194404.9, 632805.3 194365.8, 632803.7 194212.9, 632735.1 194141.4, 632624.7 194140.4, 632469.1 194289.7, 632462.9 194583.9
= Chippewa Correctional Facility | Kincheloe | I,II,IV | opened=1989
A 619111 635209, 618688 635242
F 619047 635175, 618723 635120
G 619046 635063
I 618931 635151
C 619014 634996, 618939 634994, 619131 635000, 619193 635079, 619147 635150, 619053 635262
D 618578 635173, 618576 635228, 618633 635119, 618688 635065
E 618742 635177, 618730 635232
W 618903 635267, 618837 635272
b 618450 634850 619330 635320
= Kinross Correctional Facility | Kincheloe | I,II | beds=1600
A 618961 634340
F 619025 634303
E 618906 634298
D 618848 634221, 618908 634143, 619024 634145, 619082 634225
G 618888 634086
b 618435 633834 619475 634874
= Muskegon Correctional Facility | Muskegon | II | opened=1974
A 485154 295574
F 485250 295401
E 485329 295421
S 485055 295376
C 485152 295420, 485090 295487, 485245 295560, 485417 295524, 485338 295603
W 484992 295432, 484956 295472
t 485276 295650, 485482 295542, 485372 295330, 485172 295329, 485144 295545
b 484950 295280 485660 295700
= Earnest C. Brooks Correctional Facility | Muskegon Heights | I,II,IV | opened=1989
A 485882 295313
F 485791 295324
G 485784 295399
I 485707 295352
C 485905 295364, 485722 295456, 485954 295434, 485871 295498, 485721 295536, 485822 295250
L 485782 295508
W 485712 295236
t 485855 295666, 485675 295275
b 485640 295180 486080 295740
= Gus Harrison Correctional Facility | Adrian | I,II,IV | opened=1991
A 665319 150664, 665353 150241
F 665299 150585, 665341 150147
G 665213 150552
I 665341 150448
C 665123 150561, 665127 150475, 665211 150725, 665147 150743, 665156 150635, 665422 150633
D 665155 150125, 665209 150238, 665121 150205, 665267 150130
E 665290 150246
W 665424 150322, 665424 150477
t 665218 150784, 665370 150096
f 665105.9 150773.7, 665225.2 150779.8, 665293.1 150714.4, 665303.1 150644.6, 665368.3 150595.3, 665382.0 150369.5, 665321.1 150365.3, 665325.3 150277.3, 665365.6 150213.3, 665371.5 150094.9, 665089.9 150081.2, 665074.4 150356.0, 665055.4 150714.4, 665105.9 150773.7
f 665076.0 150358.1, 665317.1 150367.5
f 665369.8 150661.8, 665449.6 150664.7, 665457.0 150504.2, 665386.5 150562.0, 665369.8 150661.8
= Lakeland Correctional Facility | Coldwater | II | opened=1985
A 583215 157647
D 583306 157750, 583173 157811, 583019 157747, 583016 157850, 583080 157828
E 583089 157742
W 583357 157616
b 582750 157300 583850 157960
= Florence Crane Correctional Facility | Coldwater | I,II | opened=1985,closed=2011
b 583200 156700 583850 157060
A 583468 156974
F 583310 156988
E 583453 156863
D 583544 156849, 583405 156897, 583662 156982
= Macomb Correctional Facility | Lenox Township | I,II,IV | opened=1993,beds=1416
A 764886 246575
F 764816 246624
G 764746 246696
C 764751 246524, 764836 246531, 764841 246719, 764808 246874, 764814 246791, 764702 246617, 764963 246610
W 764960 246695
t 764868 246506, 764658 246798
f 764773.5 246919.2, 764857.3 246925.0, 764870.4 246744.7, 764914.3 246704.7, 764914.8 246633.9, 764902.1 246621.4, 764904.6 246551.4, 764868.1 246530.0, 764870.5 246506.7, 764680.1 246485.4, 764657.1 246797.1, 764773.5 246919.2
f 764940.0 246632.0, 765004.0 246632.0, 765004.0 246528.0, 764940.0 246528.0, 764940.0 246632.0
= Marquette Branch Prison | Marquette | I,V | opened=1889
B 393704 663080, 393834 663050
F 393768 663106
A 393896 663186
S 393959 662814
C 393822 662869
D 393935 663027
I 393924 662891
W 393909 662976, 393871 663015
E 393858 663126
H 393921 663079
t 393855 662957, 393774 662952, 393696 662952
w 393696.0 662952.0, 393855.5 662957.0, 393849.5 663152.0
b 393650 662750 394100 663240
= Newberry Correctional Facility | Newberry | I,II | opened=1996,beds=1104
A 537772 642183
F 537689 642163
D 537787 642123, 537787 642098, 537682 642098, 537682 642122, 537787 642061
b 537257 641642 538217 642602
= Oaks Correctional Facility | Manistee | II,IV,seg | opened=1992,beds=1108
A 478077 410461
F 478148 410526
G 478237 410512
S 478304 410368, 478382 410409
C 478156 410386, 478221 410373, 478364 410500, 478212 410614, 478131 410627
t 478286 410654, 478096 410590, 478496 410443
f 478103.5 410666.3, 478509.7 410637.1, 478496.2 410445.2, 478360.2 410327.1, 478109.9 410344.6, 478071.9 410430.6, 478096.9 410475.3, 478103.5 410666.3
= Saginaw Correctional Facility | Freeland | I,II,IV | opened=1993
A 653077 330334
F 653131 330227
G 653235 330219
S 653112 330097
C 653218 330125, 653265 330125, 653281 330379, 653191 330378, 653241 330278, 652992 330231
W 652994 330127, 652951 330135
t 653324 329990, 653320 330420
b 652930 329960 653420 330460
= Thumb Correctional Facility | Lapeer | II | opened=1987
A 715715 279459
F 715735 279551
G 715796 279560
I 715720 279655
S 715890 279632
C 715833 279435, 715857 279482, 715813 279621
t 715966 279694, 715834 279198
f 715671.0 279707.5, 715786.4 279710.6, 715851.5 279691.1, 715964.7 279694.5, 715992.5 279669.3, 715999.5 279445.7, 715969.0 279382.4, 715970.9 279319.1, 715874.3 279197.4, 715833.5 279196.5, 715755.3 279256.7, 715750.0 279432.5, 715698.5 279433.5, 715701.2 279512.1, 715682.8 279544.6, 715671.0 279707.5
= Women's Huron Valley Correctional Facility | Ypsilanti | women | opened=2009,beds=2006
A 690362 182876, 690741 183059
C 690244 182938, 690155 182963, 690130 183017, 690239 183124, 690199 183063, 690849 183268, 690725 183252, 690780 183296, 690703 183176, 690807 183143
S 690583 183098
F 690361 183055, 690812 183213
G 690296 183168, 690341 183129
I 690409 183231
D 690845 183419, 690643 183336
E 690587 183229
W 690486 182988, 690545 183030
b 689980 182830 690960 183560
= Woodland Center Correctional Facility | Whitmore Lake | mental | opened=2009,beds=468
M 683482 212327
f 683365.2 212500.6, 683435.4 212506.5, 683470.6 212409.8, 683591.8 212431.6, 683633.4 212400.9, 683632.3 212355.9, 683564.3 212315.4, 683378.7 212233.9, 683351.5 212308.5, 683306.1 212325.7, 683320.2 212373.8, 683316.2 212420.0, 683365.2 212500.6
= Riverside Correctional Facility | Ionia | II,IV | closed=1
A 574348 268363, 573911 268245
D 573976 268247, 573979 268124, 574055 268104, 574029 268184, 574358 268200
C 574093 268344, 574189 268242
F 573898 268211
E 573910 268139
T 574279 268251
W 573834 268272, 574026 268044
b 573830 267980 574440 268470
= Michigan Reformatory | Ionia | II,IV | opened=1877,closed=2022
B 573815 269861
F 573716 269783
G 573795 269856
W 573795 269766
T 573721 269863
t 573610 269995, 573610 269801, 573731 269676
w 573694.9 269995.0, 573609.0 269995.0, 573612.5 269703.9, 573680.4 269704.3, 573732.4 269674.5, 573823.2 269675.5, 573817.3 269738.3
f 573608.5 269995.0, 573821.0 269997.2, 573823.2 269675.5, 573732.4 269674.5, 573680.4 269704.3, 573613.0 269703.9, 573608.5 269995.0
= Detroit Detention Center | Detroit | jail | opened=1994
A 742824 212431
F 742983 212443
I 742707 212425
G 742713 212476
C 742812 212509, 742964 212522, 742891 212513, 742906 212434
t 742745 212509, 742940 212483, 742935 212377, 743062 212341
b 742390 212330 743060 212580
= Detroit Reentry Center | Detroit | II | opened=1991,closed=2021
A 741800 212364
F 741640 212357
I 741915 212376
G 741902 212425
C 741649 212426, 741716 212436, 741796 212441, 741722 212356
t 741686 212292, 742408 212365, 742205 212352, 741865 212451, 741677 212399
b 741400 212250 742230 212580
= Ojibway Correctional Facility | Marenisco | I | closed=2018
A 214621 645947, 214582 645920
F 214469 645962
G 214497 646012, 214456 645873
D 214402 645964, 214384 646064
C 214524 645889, 214548 645943, 214556 645866
W 214589 646079, 214564 646140
b 214033 645524 214933 646424
= Pugsley Correctional Facility | Kingsley | I | closed=2016
A 545366 443537
F 545353 443781
E 545286 443730, 545322 443649
G 545364 443728
D 545181 443631, 545180 443746, 545262 443808
W 545394 443725, 545492 443813
b 544908 443064 545808 443964
= Federal Correctional Institution, Milan | Milan | federal | opened=1933
M 692533 174337
C 692743 174473, 692815 174477, 692821 174406, 693003 174420
I 692674 174251
W 692744 174124
b 692420 174130 693060 174560
= North Lake Correctional Facility | Baldwin | private | opened=1999
M 512725 375134
A 512733 375244
W 512640 375188
b 512560 374904 513520 375864
= Special Alternative Incarceration Facility | Chelsea | boot camp | closed=1
A 658389 201435
D 658357 201490, 658436 201460
F 658390 201650
G 658471 201682
W 658282 201725, 658441 201571
= Standish Maximum Correctional Facility | Standish | V | opened=1990,closed=2009
A 660610 383001
F 660677 382936
G 660725 382855
C 660578 382924, 660772 382956, 660628 382884, 660580 382883, 660631 382779, 660583 382778
t 660873 382951, 660517 382761
b 660160 382551 661060 383451
"""


def sites():
    out = []
    for line in SITES.strip().split("\n"):
        kind, name, address, city, xy, more, *also = line.split("|")
        known = dict(m.split("=") if "=" in m else (m, 1) for m in more.split(",") if m)
        out.append({"kind": kind, "name": name, "address": address, "city": city, "xy": tuple(float(v) for v in xy.split()),
                    "also": also[0] if also else "", "beds": int(known.pop("beds", 0)), "closed": int(known.pop("closed", 0)), "floors": int(known.pop("floors", 0)),
                    **{k: [tuple(float(v) for v in q.split()) for q in known.pop(k, "").split("/") if q] for k in ("use", "new")}, **known})
    return out


def prisons():
    """[{"name", "city", "levels", "beds", "opened", "closed", "xy", "bld": [[letter, (x, y)], ...], "towers", "walls", "fences", "box"}, ...]"""
    out = []
    for line in PRISONS.strip().split("\n"):
        if line[0] == "=":
            name, city, levels, more = (v.strip() for v in line[2:].split("|"))
            known = dict(m.split("=") for m in more.split(",") if m)
            out.append({"kind": "x", "name": name, "city": city, "address": "", "also": "", "levels": levels, "bld": [], "towers": [], "walls": [], "fences": [],
                        "box": None, **{k: int(known.get(k, 0)) for k in ("beds", "opened", "closed")}})
            continue
        p, what = out[-1], line[0]
        if what == "b":
            p["box"] = tuple(float(v) for v in line[2:].split())
            continue
        pts = [tuple(float(v) for v in q.split()) for q in line[2:].split(",")]
        if what == "t":
            p["towers"] += pts
        elif what in "wf":
            p[{"w": "walls", "f": "fences"}[what]].append(pts)
        else:
            p["bld"] += [[what, q] for q in pts]
    for p in out:
        p["xy"] = next((q for w, q in p["bld"] if w in "AMB"), p["bld"][0][1])
    return out
