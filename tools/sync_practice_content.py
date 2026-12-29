#!/usr/bin/env python3
"""Refresh the small offline practice set from its documented sources.

The Arabic text is copied verbatim from Tanzil Uthmani 1.1. The English
translation and footnotes are copied verbatim from QuranEnc's Rowwad translation.
The check also verifies that the version constant matches QuranEnc's live
translation index.
"""

from __future__ import annotations

import argparse
import concurrent.futures
import json
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
VERSE_FILE = ROOT / "assets" / "quran" / "verses.json"
SOURCE_FILE = ROOT / "assets" / "quran" / "content_sources.json"
USER_AGENT = "QuranLockContentSync/1.0"
TRANSLATION_KEY = "english_rwwad"
TRANSLATION_VERSION = "1.0.22"
TANZIL_VERSION = "1.1"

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
TANZIL_SOURCE = "https://tanzil.net/download/"
TANZIL_LICENSE = "https://tanzil.net/docs/text_license"
QURANENC_SOURCE = "https://quranenc.com/en/home"
QURANENC_TERMS = "https://quranenc.com/en/home/api/"
QURANENC_INDEX = "https://quranenc.com/api/v1/translations/list/en?localization=en"

PRACTICE_REFERENCES = [
    (1, 1),
    (1, 2),
    (1, 3),
    (1, 4),
    (1, 5),
    (1, 6),
    (112, 1),
    (112, 2),
    (112, 3),
    (112, 4),
    (113, 1),
    (113, 2),
    (114, 1),
    (114, 2),
    (114, 3),
    (2, 255),
    (3, 18),
    (59, 22),
    (67, 1),
    (55, 1),
    (55, 2),
    (93, 1),
    (93, 2),
    (94, 5),
    (94, 6),
    (103, 1),
    (108, 1),
    (108, 2),
    (110, 1),
    (111, 1),
]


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


def load_current_translation_version() -> str:
    payload = json.loads(request_bytes(QURANENC_INDEX))
    if isinstance(payload, list):
        rows = payload
    elif isinstance(payload, dict):
        rows = payload.get("translations", payload.get("result", payload))
        if isinstance(rows, dict):
            nested = rows.get("translations", rows.get("data"))
            rows = nested if isinstance(nested, list) else [rows]
    else:
        raise RuntimeError("QuranEnc returned an unexpected translation index.")

    if not isinstance(rows, list):
        raise RuntimeError("QuranEnc returned an unexpected translation index.")
    matches = [
        row
        for row in rows
        if isinstance(row, dict) and row.get("key") == TRANSLATION_KEY
    ]
    if len(matches) != 1 or not isinstance(matches[0].get("version"), str):
        raise RuntimeError(
            f"QuranEnc index does not contain one valid {TRANSLATION_KEY} entry."
        )
    return matches[0]["version"]


def load_tanzil_text() -> dict[tuple[int, int], str]:
    document = ET.fromstring(request_bytes(TANZIL_URL))
    source_text: dict[tuple[int, int], str] = {}
    for surah in document.findall("sura"):
        surah_number = int(surah.attrib["index"])
        for ayah in surah.findall("aya"):
            source_text[(surah_number, int(ayah.attrib["index"]))] = ayah.attrib["text"]
    if len(source_text) != 6236:
        raise RuntimeError(f"Unexpected Tanzil verse count: {len(source_text)}")
    return source_text


def load_translation(reference: tuple[int, int]) -> dict[str, str]:
    surah, ayah = reference
    url = (
        "https://quranenc.com/api/v1/translation/aya/"
        f"{TRANSLATION_KEY}/{surah}/{ayah}"
    )
    result = json.loads(request_bytes(url))["result"]
    if int(result["sura"]) != surah or int(result["aya"]) != ayah:
        raise RuntimeError(f"QuranEnc returned the wrong reference for {surah}:{ayah}")
    return {
        "translation": result["translation"],
        "footnotes": result.get("footnotes", ""),
    }


def load_sources() -> dict[str, Any]:
    sources = json.loads(SOURCE_FILE.read_text(encoding="utf-8"))
    if sources["arabic"]["text_version"] != TANZIL_VERSION:
        raise RuntimeError("Update the Tanzil source version in this script and metadata.")
    if sources["english_translation"]["version"] != TRANSLATION_VERSION:
        raise RuntimeError(
            "Update the QuranEnc translation version in this script and metadata."
        )
    live_version = load_current_translation_version()
    if live_version != TRANSLATION_VERSION:
        raise RuntimeError(
            f"QuranEnc currently reports {TRANSLATION_KEY} v{live_version}; "
            f"update this script and metadata from v{TRANSLATION_VERSION}."
        )
    return sources


def build_verses() -> list[dict[str, Any]]:
    load_sources()
    arabic_by_reference = load_tanzil_text()
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as executor:
        translations = list(executor.map(load_translation, PRACTICE_REFERENCES))

    verses: list[dict[str, Any]] = []
    for verse_id, (reference, translation) in enumerate(
        zip(PRACTICE_REFERENCES, translations, strict=True), start=1
    ):
        if reference not in arabic_by_reference:
            raise RuntimeError(f"Tanzil is missing ayah {reference[0]}:{reference[1]}")
        verses.append(
            {
                "id": verse_id,
                "surah": reference[0],
                "ayah": reference[1],
                "arabic": arabic_by_reference[reference],
                "translation": translation["translation"],
                "footnotes": translation["footnotes"],
            }
        )
    return verses


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument(
        "--write",
        action="store_true",
        help="replace the bundled JSON with exact source text and translation data",
    )
    mode.add_argument(
        "--check",
        action="store_true",
        help="verify bundled content against the documented sources (default)",
    )
    args = parser.parse_args()

    expected = build_verses()
    if args.write:
        VERSE_FILE.write_text(
            json.dumps(expected, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )
        print(f"Wrote {len(expected)} complete, source-matched ayahs to {VERSE_FILE}")
        return 0

    current = json.loads(VERSE_FILE.read_text(encoding="utf-8"))
    if current != expected:
        expected_by_ref = {
            (verse["surah"], verse["ayah"]): verse for verse in expected
        }
        current_by_ref = {
            (verse["surah"], verse["ayah"]): verse for verse in current
        }
        mismatches = sorted(
            reference
            for reference in set(expected_by_ref) | set(current_by_ref)
            if expected_by_ref.get(reference) != current_by_ref.get(reference)
        )
        for surah, ayah in mismatches:
            print(f"Source mismatch at {surah}:{ayah}", file=sys.stderr)
        return 1

    print(
        f"Verified {len(expected)} Arabic ayahs against Tanzil Uthmani {TANZIL_VERSION} "
        f"and translations/footnotes against QuranEnc {TRANSLATION_KEY} "
        f"v{TRANSLATION_VERSION}."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
