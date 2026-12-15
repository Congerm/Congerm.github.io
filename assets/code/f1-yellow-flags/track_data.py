import json
import re
import time
import unicodedata
from io import StringIO
from pathlib import Path
from urllib.error import HTTPError
from urllib.request import Request, urlopen

import pandas as pd

DATA_DIR = Path(__file__).resolve().parent / "DATA"
WIKI_CIRCUITS_URL = "https://en.wikipedia.org/wiki/List_of_Formula_One_circuits"
OPENF1_LAPS_URL = "https://api.openf1.org/v1/laps?session_key={}"

# Wikipedia has slightly different names
NAME_FIXES = {
    "Albert Park Grand Prix Circuit": "Albert Park Circuit",
    "Autodromo Enzo e Dino Ferrari": "Autodromo Internazionale Enzo e Dino Ferrari",
    "Circuit Park Zandvoort": "Circuit Zandvoort",
    "Las Vegas Strip Street Circuit": "Las Vegas Strip Circuit",
    "Suzuka Circuit": "Suzuka International Racing Course",
}


def _clean_name(name):
    name = unicodedata.normalize("NFKD", str(name))
    name = "".join(c for c in name if not unicodedata.combining(c))
    return re.sub(r"[^a-z0-9]", "", name.lower())


def fetch_lap_counts(sessions):

    races = sessions[sessions["session_name"] == "Race"].sort_values("date_end")
    lap_counts = {}
    for circuit, circuit_races in races.groupby("circuit"):
        for _, race in circuit_races.iloc[::-1].iterrows():
            time.sleep(0.4)  # stay under the OpenF1 rate limit
            try:
                data = json.loads(urlopen(OPENF1_LAPS_URL.format(race["session_key"])).read())
            except HTTPError:
                continue
            lap_counts[circuit] = pd.DataFrame(data)["lap_number"].max()
            break
    return lap_counts


def fetch_circuit_table():
    
    response = urlopen(Request(WIKI_CIRCUITS_URL, headers={"User-Agent": "Mozilla/5.0"}))
    tables = pd.read_html(StringIO(response.read().decode("utf-8")))
    circuits = next(t for t in tables if "Last length used" in t.columns)

    circuits["lap_length_km"] = (
        circuits["Last length used"].str.extract(r"([\d.]+)\s*km").astype(float)
    )
    circuits["track_type"] = circuits["Type"].str.replace(" circuit", "", regex=False)
    return circuits.set_index(circuits["Circuit"].map(_clean_name))


def get_track_info(sessions):
    
    wiki = fetch_circuit_table()
    lap_counts = fetch_lap_counts(sessions)

    info = pd.DataFrame({"circuit": sorted(lap_counts)})
    info["laps"] = info["circuit"].map(lap_counts)
    keys = [_clean_name(NAME_FIXES.get(c, c)) for c in info["circuit"]]
    info["lap_length_km"] = [wiki.loc[k, "lap_length_km"] for k in keys]
    info["track_type"] = [wiki.loc[k, "track_type"] for k in keys]
    info["total_track_length_km"] = (info["lap_length_km"] * info["laps"]).round(3)
    return info


def combine_data(sessions):
    
    mapping = pd.read_csv(DATA_DIR / "circuit_name_mapping.csv")

    combined = sessions.merge(mapping, on="circuit_short_name", how="left")
    combined = combined.merge(get_track_info(combined), on="circuit", how="left")

    print("Total rows:", len(combined))

    combined.to_csv(DATA_DIR / "sessions_complete.csv", index=False)
    return combined
