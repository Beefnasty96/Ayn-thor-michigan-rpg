"""What is known about each real hospital in Michigan, put together by hand (December 2026).

Names, owners, beds and years: Wikipedia's list of hospitals in Michigan and OpenStreetMap. Trauma
levels: the state's list of designated trauma facilities of September 1, 2026
(michigan.gov/mdhhs). Everything about shapes, heights, entrances and helipads is measured by
tools/hospitals.py and not here. The materials of the walls ("look") are from general knowledge of
the buildings and the most likely to be wrong.

One line per hospital: x | y | name | owner | type | beds | trauma | opened | look | units
  x, y    a point on its grounds (EPSG:3078)
  type    g general, e emergency center without beds, c children's, p psychiatric, r rehabilitation,
          s surgical or special, v veterans, m outpatient center, x closed for good
  trauma  official level of care for injuries 1 (highest) to 4, "1p": for children; - none
  look    walls of the wings / of the towers, see LOOKS in game/scripts/hospital.gd
  units   what it is known for: these get a floor of their own
"""

HOSPITALS = """
713452|208303|Trinity Health Livonia Hospital|trinity|g|304|2|1959|tan/tan|heart birth
728988|211564|Henry Ford Medical Center - Detroit Northwest|henryford|m|0|-|0|brown/brown|
664763|323551|Aleda E. Lutz VA Medical Center|va|v|81|-|1950|red/red|rehab
692449|262853|Henry Ford Genesys Hospital|henryford|g|400|3|1997|tan/tan|heart birth cancer
739160|220145|Henry Ford Madison Heights Hospital|henryford|g|133|-|1961|brown/tan|psych
729695|215693|Henry Ford Providence Southfield Hospital|henryford|g|359|-|1965|white/white|heart nicu birth cancer
787628|254393|Henry Ford River District Hospital|henryford|x|0|-|1951|brown/brown|
750167|240145|Henry Ford Medical Center - Shelby 23 Mile|henryford|m|0|-|0|tan/tan|
297410|619744|Aspirus Iron River Hospital|aspirus|g|25|-|0|tan/tan|
184702|666876|Aspirus Ironwood Hospital|aspirus|g|25|4|0|red/red|
314904|745892|Aspirus Keweenaw Hospital|aspirus|g|25|4|0|tan/tan|birth
314580|689499|Baraga County Memorial Hospital|baraga|g|15|4|0|gray/gray|
558240|199323|Battle Creek VA Medical Center|va|v|0|-|1924|red/red|psych
511697|218832|Beacon Allegan|beacon|g|25|-|0|red/red|
490340|159209|Beacon Dowagiac|beacon|g|25|-|0|tan/tan|
536177|195350|Beacon Kalamazoo|beacon|g|372|2|1917|tan/tan|heart neuro nicu birth
528335|210778|Beacon Plainwell|beacon|g|43|-|0|red/red|
740885|221450|Behavioral Center of Michigan|bcm|p|42|-|0|brown/brown|
567611|198158|Bronson Battle Creek Hospital|bronson|g|189|4|1927|red/tan|birth cancer
508400|185622|Bronson LakeView Hospital|bronson|g|16|4|0|red/red|
534512|192978|Bronson Methodist Hospital|bronson|g|434|1|1900|red/red|burn nicu birth peds heart neuro
478310|204531|Bronson South Haven Hospital|bronson|g|8|4|0|tan/tan|
706366|325247|Caro Psychiatric Hospital|state|p|100|-|1914|red/red|
617372|271472|Cedar Creek Hospital|uhs|p|54|-|0|tan/tan|
556687|529434|Munson Healthcare Charlevoix Hospital|munson|g|25|4|1919|red/red|birth
663451|197444|Chelsea Hospital|trinity|g|133|4|1970|red/red|rehab psych
733527|227648|Children's Hospital of Michigan Troy|dmc|e|0|-|2016|white/white|peds
527191|458626|Colonel Demas T. Craw VA Clinic|va|m|0|-|0|tan/tan|
753896|208386|Corewell Health Beaumont Grosse Pointe Hospital|corewell|g|280|3|1945|red/red|birth
738333|233777|Corewell Health Beaumont Troy Hospital|corewell|g|520|2|1977|tan/tan|birth nicu cancer heart
542201|349443|Corewell Health Big Rapids Hospital|corewell|g|49|4|0|red/red|birth
527331|268845|Corewell Health Helen DeVos Children's Hospital|corewell|c|234|1p|2011|glass/glass|nicu cancer heart
527192|268939|Lemmen-Holton Cancer Pavilion|corewell|m|0|-|2008|glass/glass|cancer
527217|268761|Corewell Health Butterworth Hospital|corewell|g|852|1|1875|tan/glass|burn heart neuro birth nicu transplant peds
729483|197152|Corewell Health Dearborn Hospital|corewell|g|632|2|1953|tan/tan|birth nicu heart neuro cancer
719919|214107|Corewell Health Farmington Hills Hospital|corewell|g|305|2|1965|tan/glass|birth heart cancer
503833|323740|Corewell Health Gerber Hospital|corewell|g|25|4|1918|red/red|birth
530610|267051|Corewell Health Blodgett Hospital|corewell|g|318|3|1916|red/red|ortho
460329|171000|Corewell Health Lakeland Hospitals - St. Joseph|corewell|g|215|3|0|tan/tan|heart birth
478308|141994|Corewell Health Lakeland Hospitals - Niles|corewell|g|89|4|0|tan/tan|birth
557078|232923|Corewell Health Pennock Hospital|corewell|g|25|4|1924|red/red|birth
538343|369790|Corewell Health Reed City Hospital|corewell|g|22|4|0|red/red|cancer
724593|190839|Corewell Health Taylor Hospital|corewell|g|148|4|1977|tan/tan|rehab psych
730256|177983|Corewell Health Trenton Hospital|corewell|g|193|2|1961|tan/tan|heart ortho
559249|291756|Corewell Health Greenville Hospital|corewell|g|49|4|0|red/red|birth
479326|181666|Corewell Health Watervliet Hospital|corewell|g|49|4|0|tan/tan|
717128|194839|Corewell Health Wayne Hospital|corewell|g|99|4|1957|tan/tan|
730450|222048|Corewell Health William Beaumont University Hospital|corewell|g|1101|1|1955|tan/tan|heart neuro birth nicu peds cancer transplant
500856|252302|Corewell Health Zeeland Hospital|corewell|g|55|3|2006|red/red|birth
664935|320890|Covenant HealthCare Michigan|covenant|m|0|-|0|red/red|rehab
665428|321914|Covenant Medical Center|covenant|g|633|2|1998|tan/tan|heart birth nicu peds
731667|211552|DMC Sinai-Grace Hospital|dmc|g|383|2|1945|brown/brown|heart birth
763709|336024|Deckerville Community Hospital|deckerville|g|15|4|0|tan/tan|
742414|204634|Detroit Receiving Hospital|dmc|g|248|1|1980|gray/gray|burn neuro
742421|204461|Children's Hospital of Michigan|dmc|c|228|1p|1886|white/glass|nicu heart cancer
742287|204439|Harper University Hospital|dmc|g|470|-|1863|tan/tan|transplant surgery neuro
742291|204349|Hutzel Women's Hospital|dmc|g|114|-|1868|tan/tan|birth nicu
742401|204273|DMC Heart Hospital|dmc|s|0|-|2014|tan/glass|heart surgery
742264|204507|Karmanos Cancer Center|karmanos|s|123|-|0|tan/tan|cancer surgery
742201|205112|Kresge Eye Institute|dmc|m|0|-|0|white/glass|
610053|216966|Eaton Rapids Medical Center|eaton|g|20|4|1957|red/red|
697840|190367|Forest Health Medical Center|forest|s|68|-|0|brown/brown|surgery
535907|266006|Forest View Hospital|uhs|p|108|-|0|brown/brown|
721154|201569|Garden City Hospital|prime|g|309|3|1959|brown/brown|heart
768939|371157|Harbor Beach Community Hospital|harbor|g|15|4|0|tan/tan|
725263|238246|Havenwyck Hospital|uhs|p|243|-|0|brown/brown|
710871|210890|Southeast Michigan Psychiatric Hospital|state|p|264|-|2026|brown/brown|peds
537118|644746|Helen Newberry Joy Hospital|joy|g|25|4|0|tan/tan|
726405|180455|Henry Ford Health Center - Brownstown|henryford|e|0|-|0|tan/tan|
739838|206276|Henry Ford Hospital|henryford|g|877|1|1915|red/tan|heart neuro transplant cancer nicu birth
733416|240478|Henry Ford Rochester Hospital|henryford|g|270|3|1954|brown/tan|heart birth
632390|190283|Henry Ford Jackson Hospital|henryford|g|325|2|1918|brown/tan|heart birth
749133|233911|Henry Ford Macomb Hospital|henryford|g|366|2|1975|brown/tan|heart birth
755590|233256|Henry Ford Macomb Hospital - Mount Clemens|henryford|p|0|-|0|brown/brown|
728353|200429|Henry Ford Medical Center - Fairlane|henryford|e|0|-|1976|brown/brown|
754801|209901|Henry Ford Medical Center - Grosse Pointe|henryford|m|0|-|0|red/red|
753753|212468|Henry Ford St. John Hospital|henryford|g|687|1|1952|tan/tan|heart nicu birth peds cancer
745971|221665|Henry Ford Warren Hospital|henryford|g|348|3|1966|tan/tan|heart
712801|223750|Henry Ford West Bloomfield Hospital|henryford|g|191|3|2009|stone/stone|birth neuro wellness
735340|188469|Henry Ford Wyandotte Hospital|henryford|g|322|3|1926|red/brown|birth psych
727226|343097|Hills & Dales Healthcare|aspire|g|25|4|0|tan/tan|
613318|152232|Hillsdale Hospital|hillsdale|g|63|4|1921|red/red|birth psych
490497|247028|Holland Hospital|holland|g|191|3|1917|red/red|birth psych
484984|236249|Holland Hospital Primary Care - Saugatuck|holland|m|0|-|0|tan/tan|
686881|277099|Hurley Medical Center|hurley|g|383|1|1908|brown/tan|burn nicu birth peds
705109|230008|Huron Valley-Sinai Hospital|dmc|g|158|3|1986|red/red|birth heart
583705|154682|Insight Hospital & Medical Center Coldwater|insight|g|71|4|1939|tan/tan|birth
739843|215459|Insight Surgical Hospital|insight|s|20|-|0|tan/tan|surgery
742065|204816|John D. Dingell VA Medical Center|va|v|108|-|1996|tan/tan|heart psych
564444|464711|Kalkaska Memorial Health Center|munson|g|8|-|1953|red/red|
790537|273462|Lake Huron Medical Center|prime|g|144|3|0|tan/tan|
598377|593982|Mackinac Straits Health System|straits|g|15|4|1954|stone/stone|
736408|313244|Marlette Regional Hospital|aspire|g|25|4|1951|tan/tan|
340989|586236|Marshfield Medical Center - Dickinson|marshfield|g|49|4|1951|tan/tan|birth
671916|339593|McLaren Bay Region|mclaren|g|356|3|1908|tan/tan|heart birth cancer
709340|330213|McLaren Caro Region|mclaren|g|25|4|1928|tan/tan|
599844|339530|McLaren Central Michigan|mclaren|g|118|4|1943|tan/tan|birth
684615|276199|McLaren Flint|mclaren|g|342|3|1919|tan/tan|heart cancer neuro
717937|282592|McLaren Lapeer Region|mclaren|g|183|2|1953|tan/tan|birth
754362|231116|McLaren Macomb|mclaren|g|288|2|1945|tan/white|heart birth cancer
580432|536200|McLaren Northern Michigan|mclaren|g|202|2|1938|red/red|heart birth cancer
618106|565537|McLaren Northern Michigan - Cheboygan|mclaren|e|0|-|1942|tan/tan|
721938|235608|McLaren Oakland|mclaren|g|278|2|1953|tan/tan|
790863|277034|McLaren Port Huron|mclaren|g|163|3|1882|tan/tan|heart birth cancer
738588|365638|McLaren Thumb Region|mclaren|g|50|4|1906|red/red|
756278|324023|McKenzie Health System|aspire|g|25|4|0|tan/tan|
648190|274443|Memorial Healthcare|memorial|g|107|4|1921|red/red|birth neuro
470431|339591|Trinity Health Shelby Hospital|trinity|g|24|4|0|tan/tan|
451794|652780|Munising Memorial Hospital|munising|g|11|-|0|wood/wood|
548511|410710|Munson Healthcare Cadillac Hospital|munson|g|49|4|1911|red/red|birth
477907|413352|Munson Healthcare Manistee Hospital|munson|g|45|4|1970|tan/tan|
604163|499026|Munson Healthcare Otsego Memorial Hospital|munson|g|46|4|1951|tan/tan|birth
602355|458205|Munson Healthcare Grayling Hospital|munson|g|71|4|1911|tan/tan|birth
528152|467751|Munson Medical Center|munson|g|425|2|1915|red/red|heart neuro nicu birth cancer
608175|316366|MyMichigan Medical Center Alma|mymichigan|g|67|4|1955|red/red|birth psych
700592|506010|MyMichigan Medical Center Alpena|mymichigan|g|124|3|1940|red/red|birth cancer
598800|364024|MyMichigan Medical Center Clare|mymichigan|g|49|4|0|red/red|
620652|381478|MyMichigan Medical Center Gladwin|mymichigan|g|25|4|0|red/red|
640042|344602|MyMichigan Medical Center Midland|mymichigan|g|308|2|1944|brown/brown|heart birth cancer
600643|340969|MyMichigan Medical Center Mt. Pleasant|mymichigan|e|0|-|0|stone/stone|
666702|321327|MyMichigan Medical Center Saginaw|mymichigan|g|268|2|1874|tan/tan|heart neuro cancer
626416|661932|MyMichigan Medical Center Sault|mymichigan|g|82|4|0|red/red|birth
662712|383138|MyMichigan Medical Center Standish|mymichigan|g|25|4|0|tan/tan|
698554|416775|MyMichigan Medical Center Tawas|mymichigan|g|47|4|0|tan/tan|
640050|413973|MyMichigan Medical Center West Branch|mymichigan|g|86|4|0|tan/tan|cancer
414651|577408|OSF HealthCare St. Francis Hospital|osf|g|25|4|1884|brown/brown|birth
729798|215774|Surgeons Choice Medical Center|surgeons|s|45|-|0|tan/tan|surgery ortho
585913|192017|Oaklawn Hospital|oaklawn|g|77|3|1925|red/red|birth
627688|238226|McLaren Greater Lansing Emergency - Okemos|mclaren|e|0|-|0|tan/tan|
480617|453941|Munson Healthcare Paul Oliver Memorial Hospital|munson|g|8|4|1951|wood/wood|
720502|235075|Pontiac General Hospital|pontiac|p|155|-|1910|tan/tan|
665049|159331|ProMedica Charles and Virginia Hickman Hospital|promedica|g|58|4|2020|tan/glass|birth
716462|156124|ProMedica Monroe Regional Hospital|promedica|g|217|4|1929|tan/tan|birth
703624|218345|Henry Ford Providence Novi Hospital|henryford|g|244|2|2008|tan/tan|heart birth neuro cancer
626133|658510|Sault Ste. Marie Tribal Health Center|sault|m|0|-|0|tan/tan|
718619|368443|Scheurer Hospital|scheurer|g|25|4|0|red/red|
478425|599440|Schoolcraft Memorial Hospital|schoolcraft|g|12|-|2011|stone/stone|
745938|239603|Shelby Macomb Medical Mall|none|m|0|-|0|tan/tan|
575057|296557|Sheridan Community Hospital|sheridan|g|22|-|0|tan/tan|
465339|378589|Corewell Health Ludington Hospital|corewell|g|39|4|0|red/red|birth
748938|214845|StoneCrest Center|uhs|p|104|-|0|brown/brown|
724994|216388|Straith Hospital for Special Surgery|straith|s|34|-|0|tan/tan|surgery
549185|138477|Sturgis Hospital|sturgis|x|0|-|1924|tan/tan|
693518|193340|Trinity Health Ann Arbor Hospital|trinity|g|524|1|1911|tan/white|heart neuro cancer birth nicu
481198|277802|Trinity Health Grand Haven Hospital|trinity|g|81|-|1919|tan/tan|birth
527371|267555|Trinity Health Grand Rapids Hospital|trinity|g|357|2|1893|red/glass|cancer neuro birth
680224|226506|Trinity Health Medical Center - Brighton|trinity|e|0|-|0|tan/tan|cancer
522712|255517|Trinity Health Medical Center - Byron Center|trinity|m|0|-|0|tan/tan|
482955|295239|Trinity Health Muskegon Hospital|trinity|g|331|2|2019|tan/glass|heart birth cancer
723217|232991|Trinity Health Oakland Hospital|trinity|g|464|2|1927|tan/glass|heart neuro birth cancer
391772|666735|UP Health System - Marquette|uphs|g|179|2|2019|tan/glass|heart neuro nicu birth peds
303708|735206|UP Health System - Portage|uphs|g|36|3|1896|tan/tan|birth
370594|662797|UP Health System - Bell|uphs|g|25|-|1918|stone/stone|birth
593986|292309|University of Michigan Health-Sparrow Carson|sparrow|g|48|4|0|red/red|birth
617713|272377|University of Michigan Health-Sparrow Clinton|sparrow|g|25|4|0|tan/tan|
595720|224579|University of Michigan Health-Sparrow Eaton|sparrow|g|25|4|0|tan/tan|
575914|265428|University of Michigan Health-Sparrow Ionia|sparrow|g|22|4|0|red/red|
619774|243672|University of Michigan Health-Sparrow Lansing|sparrow|g|573|1|1896|brown/brown|heart neuro nicu birth peds
616963|244463|University of Michigan Health-Sparrow St. Lawrence|sparrow|p|50|-|1920|tan/tan|
522917|256308|University of Michigan Health-West|umich|g|208|2|2007|red/tan|heart birth neuro
687088|195267|University Hospital|umich|g|550|1|1986|white/white|burn transplant neuro surgery
687266|194985|C.S. Mott Children's Hospital|umich|c|348|1p|2011|white/glass|nicu birth heart cancer
686947|195109|Frankel Cardiovascular Center|umich|s|48|-|2007|white/glass|heart surgery
686822|195063|D. Dan and Betty Kahn Health Care Pavilion|umich|s|264|-|2025|white/glass|neuro heart surgery
686932|195230|Rogel Cancer Center|umich|m|0|-|1997|white/white|cancer
687189|195141|A. Alfred Taubman Health Care Center|umich|m|0|-|1986|white/white|
687098|195076|University Hospital South|umich|s|0|-|1990|white/white|surgery
688329|195418|VA Ann Arbor Healthcare System|va|v|105|-|1953|tan/tan|heart
718668|197254|Walter P. Reuther Psychiatric Hospital|state|p|239|-|1979|brown/brown|
680101|194492|West Ann Arbor Health Center|umich|m|0|-|2017|white/glass|
622588|240108|McLaren Greater Lansing|mclaren|g|262|3|2022|white/glass|heart cancer birth ortho
668728|231535|Trinity Health Livingston Hospital|trinity|g|66|4|1928|tan/tan|birth
529108|153977|Beacon Three Rivers|beacon|g|60|-|1919|tan/tan|birth
532529|192129|Kalamazoo Psychiatric Hospital|state|p|155|-|1859|red/red|
690392|182578|Center for Forensic Psychiatry|state|p|272|-|2005|red/red|
732974|214737|Henry Ford Kingswood Hospital|henryford|p|100|-|1966|brown/brown|
606950|589452|Mackinac Island Medical Center|straits|g|0|-|0|wood/wood|
641600|415024|McLaren West Branch|mclaren|e|0|-|2025|tan/tan|
558289|321407|Kelsey Hospital|none|x|0|-|0|tan/tan|
670708|163473|Herrick Hospital|none|x|0|-|0|tan/tan|
744938|214593|Saint John NorthEast Community Hospital|none|x|0|-|0|tan/tan|
736395|222689|Madison Community Hospital|none|x|0|-|0|tan/tan|
474943|156150|Lakeland Hospital, Berrien Center|none|x|0|-|0|tan/tan|
523284|256326|Wyoming VA Health Care Center|va|m|0|-|0|tan/tan|
748253|208930|Samaritan Center|none|m|0|-|0|tan/tan|
739341|207218|Herman Kiefer Hospital|none|x|0|-|1911|red/red|
393891|644602|Old hospital (Building 850)|none|x|0|-|0|tan/tan|
483434|298627|Muskegon General Hospital|none|x|0|-|0|tan/tan|
527800|253800|Pine Rest Christian Mental Health Services|pinerest|p|198|-|1910|red/red|
657495|324542|HealthSource Saginaw|healthsource|p|0|-|0|tan/tan|rehab
738623|209214|Detroit Osteopathic Hospital|none|x|0|-|0|brown/brown|
741561|210574|Greater Detroit Hospital|none|x|0|-|0|brown/brown|
247133|707548|Aspirus Ontonagon Clinic|aspirus|m|0|-|0|tan/tan|
"""

# Built after the laser scans, or not seen well by them: a point in the building | floors.
FLOORS = {(686822, 195063): 12, (622588, 240108): 9, (665049, 159331): 3, (482955, 295239): 9, (391772, 666735): 8,
          (641600, 415024): 1, (706366, 325247): 2}


def hospitals():
    out = []
    for line in HOSPITALS.strip().splitlines():
        x, y, name, owner, kind, beds, trauma, opened, look, units = line.split("|")
        out.append({"xy": (float(x), float(y)), "name": name, "owner": owner, "kind": kind, "beds": int(beds),
                    "trauma": "" if trauma == "-" else trauma, "opened": int(opened), "look": look.split("/"),
                    "units": units.split()})
    return out
