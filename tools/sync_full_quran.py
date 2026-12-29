#!/usr/bin/env python3
"""Download or verify Quran Lock's bundled full Arabic Quran reader text.

The Uthmani Arabic text and Arabic surah names are copied verbatim from the
Tanzil Project's official XML export, version 1.1. This script does not alter
ayah text; it only converts the source XML container into a JSON asset.
"""

from __future__ import annotations

import argparse
import json
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
QURAN_FILE = ROOT / "assets" / "quran" / "full_quran.json"
TANZIL_VERSION = "1.1"
USER_AGENT = "QuranLockFullTextSync/1.0"
TANZIL_URL = "https://tanzil.net/pub/download/index.php?" + urllib.parse.urlencode(
    {
        "quranType": "uthmani",
        "outType": "xml",
        "agree": "true",
        "marks": "true",
        "sajdah": "true",
        "tatweel": "true",
    }
)

COPYRIGHT_NOTICE = """Tanzil Quran Text
Copyright (C) 2007-2021 Tanzil Project
License: Creative Commons Attribution 3.0

This copy of the Quran text is carefully produced, highly verified and continuously monitored by a group of specialists in Tanzil Project.

TERMS OF USE:
- Permission is granted to copy and distribute verbatim copies of this text, but CHANGING IT IS NOT ALLOWED.
- This Quran text can be used in any website or application, provided that its source (Tanzil Project) is clearly indicated, and a link is made to tanzil.net to enable users to keep track of changes.
- This copyright notice shall be included in all verbatim copies of the text, and shall be reproduced appropriately in all files derived from or containing substantial portion of this text.

Please check updates at: http://tanzil.net/updates/"""


def request_bytes(url: str, attempts: int = 3) -> bytes:
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    for attempt in range(attempts):
        try:
            with urllib.request.urlopen(request, timeout=45) as response:
                return response.read()
        except (urllib.error.URLError, TimeoutError) as error:
            if attempt + 1 == attempts:
                raise RuntimeError(f"Download failed for {url}: {error}") from error
            time.sleep(1 + attempt)
    raise AssertionError("unreachable")


def load_source() -> dict[str, Any]:
    root = ET.fromstring(request_bytes(TANZIL_URL))
    if root.tag != "quran":
        raise RuntimeError(f"Unexpected Tanzil XML root: {root.tag}")
    surahs: list[dict[str, Any]] = []
    total_ayahs = 0
    for expected_surah, element in enumerate(root.findall("sura"), start=1):
        number = int(element.attrib["index"])
        if number != expected_surah:
            raise RuntimeError(f"Unexpected surah order: wanted {expected_surah}, got {number}")
        name = element.attrib.get("name", "")
        if not name:
            raise RuntimeError(f"Tanzil source has no Arabic name for surah {number}")
        ayahs: list[dict[str, Any]] = []
        for expected_ayah, ayah in enumerate(element.findall("aya"), start=1):
            ayah_number = int(ayah.attrib["index"])
            text = ayah.attrib.get("text", "")
            if ayah_number != expected_ayah or not text:
                raise RuntimeError(f"Invalid ayah entry at {number}:{expected_ayah}")
            ayahs.append({"number": ayah_number, "text": text})
        if not ayahs:
            raise RuntimeError(f"Tanzil source has no ayahs for surah {number}")
        total_ayahs += len(ayahs)
        surahs.append({"number": number, "name_arabic": name, "ayahs": ayahs})

    if len(surahs) != 114 or total_ayahs != 6236:
        raise RuntimeError(
            f"Unexpected Tanzil counts: {len(surahs)} surahs, {total_ayahs} ayahs"
        )
    return {
        "source": "Tanzil Project",
        "work": "Tanzil Quran Text (Uthmani)",
        "text_version": TANZIL_VERSION,
        "source_url": "https://tanzil.net/",
        "license_url": "https://tanzil.net/docs/text_license",
        "copyright_notice": COPYRIGHT_NOTICE,
        "surahs": surahs,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--write", action="store_true", help="write the official source text to the bundled JSON asset")
    mode.add_argument("--check", action="store_true", help="compare the bundled text with the official source (default)")
    args = parser.parse_args()

    expected = load_source()
    if args.write:
        QURAN_FILE.write_text(
            json.dumps(expected, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )
        print(f"Wrote Tanzil Uthmani {TANZIL_VERSION}: 114 surahs, 6,236 ayahs to {QURAN_FILE}")
        return 0

    current = json.loads(QURAN_FILE.read_text(encoding="utf-8"))
    if current != expected:
        print("Bundled full Quran asset differs from the current Tanzil source.", file=sys.stderr)
        return 1
    print("Verified bundled Tanzil Uthmani 1.1: 114 surahs and 6,236 ayahs, text unchanged.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
