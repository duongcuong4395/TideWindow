#!/usr/bin/env python3
"""Gives every station in the bundled index its IANA time zone, from where it is.

NOAA's list carries only a UTC offset. An offset has no daylight saving, so
every time in the app would be an hour off from March to November, and abroad
the offset is often wrong all year (Jamaica is listed as -6 and keeps -5).

Usage:  python3 scripts/station_zones.py TideWindow/Resources/StationIndex.json
Run by refresh-station-index.sh. Stops, naming the station, when none of the
rules below covers one: a new station needs a decision, not a guess.
"""
import json, sys

NEW_YORK, CHICAGO, LOS_ANGELES = "America/New_York", "America/Chicago", "America/Los_Angeles"

STATES = {
    **dict.fromkeys("CT DC DE GA MA MD ME NC NH NJ NY PA RI SC VA".split(), NEW_YORK),
    **dict.fromkeys("AL LA MS TX".split(), CHICAGO),
    **dict.fromkeys("CA OR WA".split(), LOS_ANGELES),
    "HI": "Pacific/Honolulu", "PR": "America/Puerto_Rico", "VI": "America/Puerto_Rico",
    "GU": "Pacific/Guam",
}

# Listed with a longitude of the wrong sign, or none that makes sense.
STATIONS = {
    "Neiafu": "Pacific/Tongatapu", "Nomuka": "Pacific/Tongatapu",
    "Niue Island (N.Z.)": "Pacific/Niue", "San Lorenzo": "America/Guayaquil",
}

# (zone, south, north, west, east). The first that holds the station wins, so a
# small place comes before the larger box around it.
PLACES = [
    # British Columbia, then Alaska
    ("America/Vancouver", 54.6, 55.05, -130.65, -129.5),
    ("America/Adak", 51, 54, 172, 180), ("America/Adak", 51, 54, -180, -169.5),
    ("America/Anchorage", 54.6, 72, -175, -130), ("America/Anchorage", 51, 54.6, -169.5, -160),
    # The mainland coasts
    (LOS_ANGELES, 32.5, 49.1, -125, -117),
    ("America/Matamoros", 25.8, 26, -97.6, -97.1),
    # Florida changes zone at Panama City, but the coast south of the
    # Intracoastal Waterway at Port St. Joe keeps Eastern time.
    (CHICAGO, 29.8, 31, -87.6, -85.42), (CHICAGO, 30.02, 31, -85.42, -85.2), (CHICAGO, 28, 31, -98, -87.6),
    (NEW_YORK, 26.8, 45.5, -85.42, -79.95), (NEW_YORK, 24.4, 26.8, -83, -80), (NEW_YORK, 30, 45.5, -79.95, -66),
    # Mexico
    ("America/Tijuana", 28, 32.5, -118.5, -114.8), ("America/Hermosillo", 26.4, 32, -114.8, -109),
    ("America/Mazatlan", 18, 28, -115.5, -105.6), ("America/Merida", 20.8, 21.8, -90.5, -87.5),
    ("America/Mexico_City", 15.5, 23, -105.6, -92.4),
    # Central America: -6 all year in every country of it
    ("America/Costa_Rica", 5, 6, -87.5, -86.5), ("America/Costa_Rica", 9.6, 18, -92.4, -82.5),
    ("America/Costa_Rica", 8.3, 9.6, -86, -82.95), ("America/Panama", 7, 9.7, -82.95, -77),
    # The Caribbean
    ("America/Cayman", 19, 20, -82, -79), ("America/Jamaica", 17.5, 18.8, -78.6, -76),
    ("America/Havana", 21.2, 23.3, -85.1, -79.5), ("America/Havana", 19.7, 21.7, -79.5, -74),
    ("America/Grand_Turk", 21.2, 22, -72.6, -71), ("America/Nassau", 20.8, 27.4, -80.6, -72.6),
    ("America/Port-au-Prince", 18, 20.2, -74.6, -71.75), ("America/Santo_Domingo", 17.5, 20, -71.75, -68.3),
    ("America/Puerto_Rico", 13, 18.6, -68, -60), ("Atlantic/Bermuda", 32, 33, -65.2, -64.4),
    # South America
    ("Pacific/Galapagos", -2, 1.5, -92.5, -89), ("America/Guayaquil", -3.6, 1.6, -81.2, -78.5),
    ("Pacific/Easter", -28, -26, -110, -109),
    # The Pacific, west to east
    ("Pacific/Palau", 6.5, 8.2, 134, 135), ("Pacific/Guam", 13, 21, 144, 147),
    ("Pacific/Chuuk", 5, 10.5, 137, 154), ("Pacific/Wake", 19, 20, 166, 167),
    ("Pacific/Majuro", 4.4, 15, 165, 172.2), ("Pacific/Tarawa", -3, 4, 169, 177),
    ("Pacific/Fiji", -19.6, -16, 176.8, 180), ("Pacific/Fiji", -19.6, -16, -180, -177.2),
    ("Pacific/Auckland", -31.5, -29, -179, -177), ("Pacific/Midway", 28, 28.5, -178, -177),
    ("Etc/GMT+12", 0, 1, -177, -176), ("Pacific/Tongatapu", -22.5, -15.5, -176.3, -173.6),
    ("Pacific/Apia", -14.1, -13.4, -173, -171.3), ("Pacific/Kanton", -5, -2.5, -175, -170.5),
    ("Pacific/Fakaofo", -9.7, -8.4, -173, -171), ("Pacific/Pago_Pago", -14.6, -14, -171.3, -168),
    ("Pacific/Honolulu", 16.5, 26, -172, -154.7), ("Pacific/Pago_Pago", 5.5, 6.5, -163, -161.5),
    ("Pacific/Kiritimati", 1.5, 5, -161, -157), ("Pacific/Kiritimati", -11.6, -9.9, -152.5, -150),
    ("Pacific/Rarotonga", -22.2, -8.8, -167, -157), ("Pacific/Marquesas", -10.8, -7.8, -141, -138),
    ("Pacific/Gambier", -23.5, -22.8, -135.5, -134.5), ("Pacific/Tahiti", -28, -14, -155, -136),
    # Further off
    ("Indian/Chagos", -8, -5, 71, 73), ("Asia/Jakarta", -7, -2, 105, 108),
]


def zone(station):
    name, state, lat, lng = (station[k] for k in ("name", "state", "lat", "lng"))
    if name in STATIONS:
        return STATIONS[name]
    if state in STATES:
        return STATES[state]
    # Florida and Alaska each span two zones, a station in Apia is filed under
    # American Samoa, and hundreds of stations have no state at all.
    for candidate, south, north, west, east in PLACES:
        if south <= lat <= north and west <= lng <= east:
            return candidate
    sys.exit(f"No time zone rule covers {station['id']} {name} ({lat}, {lng})")


if __name__ == "__main__":
    path = sys.argv[1]
    index = json.load(open(path))
    for station in index["stations"]:
        station["timeZone"] = zone(station)
        station.pop("utcOffsetHours", None)
    with open(path, "w") as f:
        json.dump(index, f, separators=(",", ":"))
        f.write("\n")
    print(f"✅ time zones for {len(index['stations'])} stations")
