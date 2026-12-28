#!/usr/bin/env python3
"""What tools/campgrounds.py needs from OpenStreetMap: campsites, campgrounds, toilets, taps, playgrounds.

  python3 tools/osm_pick.py michigan-latest.osm.pbf osm.jsonl

Any extract with all of Michigan does, the one of download.geofabrik.de for example (the list in the game was made from
the planet file of December 2026). Writes one object per line: {"n" or "w": id of the node or way, "xy": [[lon, lat], ...],
"tags": {...}}.
"""
import json
import sys

import osmium

WANTED = {
    "tourism": {"camp_pitch", "camp_site", "caravan_site"},
    "amenity": {"toilets", "shower", "drinking_water", "water_point", "sanitary_dump_station", "waste_disposal"},
    "leisure": {"playground", "firepit", "picnic_table"},
    "man_made": {"water_tap", "water_well"},
}


def main(source: str, target: str) -> None:
    count = 0
    with open(target, "w") as out:
        for o in osmium.FileProcessor(source, osmium.osm.NODE | osmium.osm.WAY).with_locations().with_filter(osmium.filter.KeyFilter(*WANTED)):
            tags = {t.k: t.v for t in o.tags}
            if not any(tags.get(k) in v for k, v in WANTED.items()):
                continue
            if o.is_node():
                xy = [[round(o.lon, 7), round(o.lat, 7)]]
            else:
                xy = [[round(n.lon, 7), round(n.lat, 7)] for n in o.nodes if n.location.valid()]
            if xy:
                out.write(json.dumps({"n" if o.is_node() else "w": o.id, "xy": xy, "tags": tags}, ensure_ascii=False) + "\n")
                count += 1
    print(count, "objects")


if __name__ == "__main__":
    main(*sys.argv[1:3])
