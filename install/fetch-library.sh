#!/bin/bash
# Download the public library and index it. Does not touch the model or the map.
set -euo pipefail
[[ "$(id -u)" -eq 0 ]] || { printf 'Run as root: sudo ./install/fetch-library.sh [everything|essentials]\n' >&2; exit 1; }
choice="${1:-everything}"
[[ "$choice" == "everything" || "$choice" == "essentials" ]] || { printf 'Use everything or essentials.\n' >&2; exit 1; }

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y ca-certificates curl git python3 python3-venv python3-pip python3-dev build-essential

if [[ ! -d /opt/nodo/survival-llm/.git ]]; then
  git clone --depth 1 https://github.com/anonnerdfrenzy/survival-llm.git /opt/nodo/survival-llm
else
  git -C /opt/nodo/survival-llm pull --ff-only || true
fi
python3 -m venv /opt/nodo/survival-llm/.venv
/opt/nodo/survival-llm/.venv/bin/pip install -U pip
/opt/nodo/survival-llm/.venv/bin/pip install libzim lxml trafilatura

zims=(
  wikipedia_en_medicine
  appropedia_en_all
  medlineplus.gov_en_all
  nhs.uk_en_medicines
  wwwnc.cdc.gov_en_all
  ready.gov_en_all
  usda-2015_en
  wikiciv_en_all
  gardenology.org_en_all
  energypedia_en_all
  diy.stackexchange.com_en_all
  outdoors.stackexchange.com_en_all
  cooking.stackexchange.com_en_all
  gardening.stackexchange.com_en_all
  lifehacks.stackexchange.com_en_all
  sustainability.stackexchange.com_en_all
  ham.stackexchange.com_en_all
  medicalsciences.stackexchange.com_en_all
  mechanics.stackexchange.com_en_all
  pets.stackexchange.com_en_all
)
if [[ "$choice" == "everything" ]]; then
  zims+=(wikipedia_en_top1m ifixit_en_all)
fi

cd /opt/nodo/survival-llm
python3 - "${zims[@]}" <<'PY'
import os, re, subprocess, sys, urllib.request
wanted = set(sys.argv[1:])
prefer = {
    "wikipedia_en_medicine": "nopic",
    "wikem_en_all": "nopic",
    "appropedia_en_all": "maxi",
    "wikiciv_en_all": "maxi",
    "energypedia_en_all": "nopic",
    "wikipedia_en_top1m": "nopic",
}
root = "/opt/nodo/survival-llm/library.noindex/zim"
os.makedirs(root, exist_ok=True)
catalog = urllib.request.urlopen(
    "https://library.kiwix.org/catalog/v2/entries?lang=eng&count=5000", timeout=120).read().decode()
found = {}
for entry in re.findall(r"<entry>(.*?)</entry>", catalog, re.S):
    name = re.search(r"<name>(.*?)</name>", entry)
    flavour = re.search(r"<flavour>(.*?)</flavour>", entry)
    link = re.search(r'rel="http://opds-spec.org/acquisition/open-access"[^>]*href="([^"]+)"', entry)
    if not (name and link) or name.group(1) not in wanted:
        continue
    found.setdefault(name.group(1), {})[flavour.group(1) if flavour else ""] = link.group(1).removesuffix(".meta4")
for name in sys.argv[1:]:
    choices = found.get(name) or {}
    url = choices.get(prefer.get(name, "")) or next(iter(choices.values()), "")
    if not url:
        print(f"skip {name}: not in the catalog", flush=True)
        continue
    dest = os.path.join(root, url.rsplit("/", 1)[1])
    if os.path.exists(dest + ".done"):
        print(f"already fetched {name}", flush=True)
        continue
    print(f"downloading {name}", flush=True)
    result = subprocess.run(["curl", "-L", "--fail", "--retry", "5", "--retry-delay", "5", "--connect-timeout", "30", "-C", "-", "-o", dest, url])
    if result.returncode != 0 or not os.path.isfile(dest) or os.path.getsize(dest) < 1000000:
        print(f"warning: {name} failed, continuing", flush=True)
        if os.path.isfile(dest) and os.path.getsize(dest) < 1000000:
            os.remove(dest)
        continue
    open(dest + ".done", "w").close()
    print(f"fetched {name}", flush=True)
PY
git -C /opt/nodo/survival-llm checkout -- library/fetch_manuals.py || true
.venv/bin/python library/fetch_manuals.py || printf 'warning: the manuals were not fetched\n'
python3 - <<'PY'
import json, os, subprocess
root = "library.noindex/raw/manuals/us-gov"
os.makedirs(root, exist_ok=True)
# Same public-domain manuals, from Internet Archive, because armypubs.army.mil does not resolve here.
mirrors = [
    ("atp-3-50.21.pdf", "US Army ATP 3-50.21: Survival (September 2018)",
     "https://archive.org/download/atp-3-50.21-survival-sep-2018/ATP%203-50.21%20Survival%20Sep%202018.pdf",
     "https://archive.org/details/atp-3-50.21-survival-sep-2018"),
    ("atp-4-02.11.pdf", "US Army ATP 4-02.11: Casualty Response and Tactical Combat Casualty Care (March 2026)",
     "https://archive.org/download/army-techniques-publication-for-casualty-response-tactical-combat-casualty-care-/Army%20Techniques%20Publication%20for%20Casualty%20Response%2C%20Tactical%20Combat%20Casualty%20Care%20and%20First%20Aid%20-%20ATP%204-02.11%20%28March%202026%29.pdf",
     "https://archive.org/details/army-techniques-publication-for-casualty-response-tactical-combat-casualty-care-"),
    ("tc-21-3.pdf", "US Army TC 21-3: Soldier's Handbook for Cold-Weather Operations and Survival",
     "https://archive.org/download/soldiers-handbook-for-individual-operations-and-survival-in-cold-weather-areas-tc-21-3/Soldier%27s%20Handbook%20for%20Individual%20Operations%20and%20Survival%20in%20Cold-Weather%20Areas%20-%20TC%2021-3.pdf",
     "https://archive.org/details/soldiers-handbook-for-individual-operations-and-survival-in-cold-weather-areas-tc-21-3"),
    ("fm-4-25.12.pdf", "US Army FM 4-25.12: Unit Field Sanitation Team (2002)",
     "https://archive.org/download/FM4-25x12/FM4-25x12.pdf",
     "https://archive.org/details/FM4-25x12"),
    ("tbmed577.pdf", "US Army TB MED 577: Sanitary Control of Field Water Supplies",
     "https://archive.org/download/ost-military-medical-tbmed577/tbmed577.pdf",
     "https://archive.org/details/ost-military-medical-tbmed577"),
    ("tbmed507.pdf", "US Army TB MED 507: Heat Stress Control and Heat Casualty Management",
     "https://archive.org/download/ost-military-medical-tbmed507/tbmed507.pdf",
     "https://archive.org/details/ost-military-medical-tbmed507"),
    ("fm-3-05.70.pdf", "US Army FM 3-05.70: Survival (May 2002)",
     "https://archive.org/download/fm-3-05.70-survival-2002/FM%203-05.70%20Survival%20%202002.pdf",
     "https://archive.org/details/fm-3-05.70-survival-2002"),
    ("fm-21-76.pdf", "US Army FM 21-76 / USMC MCRP 3-02F: Survival",
     "https://archive.org/download/milmanual-mcrp-3-02f-fm-21-76-survival/mcrp_3-02f_fm_21-76_survival.pdf",
     "https://archive.org/details/milmanual-mcrp-3-02f-fm-21-76-survival"),
    ("afh-10-644.pdf", "USAF AFH 10-644: Survival, Evasion, Resistance, and Escape",
     "https://archive.org/download/AFH10644SurvivalEvasionResistanceEscapeSERE/AFH%2010-644%20Survival%20Evasion%20Resistance%20Escape%20SERE%20.pdf",
     "https://archive.org/details/AFH10644SurvivalEvasionResistanceEscapeSERE"),
    ("mcrp-3-02c.pdf", "USMC MCRP 3-02C: Marine Combat Water Survival",
     "https://archive.org/download/milmanual-mcrp-3-02c-marine-combat-water-survival/mcrp_3-02c_marine_combat_water_survival.pdf",
     "https://archive.org/details/milmanual-mcrp-3-02c-marine-combat-water-survival"),
    ("mwtc-summer.pdf", "USMC Mountain Warfare Training Center: Summer Survival Course Handbook",
     "https://archive.org/download/usmc-summer-survival-course-handbook/USMC%20Summer%20Survival%20Course%20Handbook.pdf",
     "https://archive.org/details/usmc-summer-survival-course-handbook"),
]
license = "U.S. government work, public domain (17 U.S.C. 105)"
manifest_path = os.path.join(root, "manifest.json")
try:
    manifest = json.load(open(manifest_path))
except (OSError, json.JSONDecodeError):
    manifest = []
have = {item.get("title") for item in manifest}
for name, title, url, page in mirrors:
    dest = os.path.join(root, name)
    good = os.path.exists(dest) and open(dest, "rb").read(4) == b"%PDF"
    if not good:
        print(f"downloading {title}", flush=True)
        subprocess.run(["curl", "-L", "--fail", "-sS", "--retry", "2", "--connect-timeout", "20", "--max-time", "300", "-o", dest, url])
        good = os.path.exists(dest) and open(dest, "rb").read(4) == b"%PDF"
        if not good and os.path.exists(dest):
            os.remove(dest)
    print(("ok      " if good else "FAILED  ") + title, flush=True)
    if good and title not in have:
        manifest.append({"file": name, "title": title, "url": page, "license": license})
        have.add(title)
with open(manifest_path, "w") as handle:
    json.dump(manifest, handle, indent=1)
PY
.venv/bin/python library/fetch_risk.py || printf 'warning: the risk notes were not fetched\n'

install -d -m 0755 /var/lib/nodo/library
if [[ "$choice" == "everything" ]]; then
  LIBRARY_OUT=/var/lib/nodo/library .venv/bin/python library/build_library.py --rebuild survival-manuals --public
else
  LIBRARY_OUT=/var/lib/nodo/library .venv/bin/python library/build_library.py --rebuild survival-manuals --public --lite
fi
if [[ ! -f /var/lib/nodo/library/index.sqlite ]]; then
  printf 'The index was not written to /var/lib/nodo/library/index.sqlite\n' >&2
  exit 1
fi
docs="$(python3 -c 'import sqlite3; print(sqlite3.connect("/var/lib/nodo/library/index.sqlite").execute("select count(*) from docs").fetchone()[0])')"
printf 'Library ready. %s texts are in the index.\n' "$docs"
if [[ "$docs" -lt 30 ]]; then
  printf 'warning: only %s texts were indexed. The large files did not all arrive.\n' "$docs" >&2
fi
