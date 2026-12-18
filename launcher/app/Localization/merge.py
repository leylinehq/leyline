#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Merges translations into Localizable.xcstrings.

    merge.py <Localizable.xcstrings> <lang>.json...

Each <lang>.json maps an English string to its translation. A translation that drops or reorders
a format specifier (%@, %lld, %1$@) is refused, so a bad one can't crash a view."""
import json
import os
import re
import sys

SPEC = re.compile(r"%(?:\d+\$)?(?:lld|ld|d|@|f|\.\d+f)")


def main():
    catalog_path, files = sys.argv[1], sys.argv[2:]
    catalog = json.load(open(catalog_path, encoding="utf-8"))
    strings = catalog["strings"]
    for path in files:
        lang = os.path.basename(path)[:-5]
        tr = json.load(open(path, encoding="utf-8"))
        added = refused = 0
        for key, value in tr.items():
            if key not in strings or not isinstance(value, str) or not value.strip():
                continue
            if sorted(SPEC.findall(key)) != sorted(SPEC.findall(value)):
                print(f"{lang}: refused {key!r} -> {value!r} (format specifiers differ)")
                refused += 1
                continue
            entry = strings[key].setdefault("localizations", {})
            entry[lang] = {"stringUnit": {"state": "translated", "value": value}}
            added += 1
        missing = [k for k in strings if k.strip() and any(c.isalpha() for c in k) and k not in tr]
        print(f"{lang}: {added} translated, {refused} refused, {len(missing)} missing")
    with open(catalog_path, "w", encoding="utf-8") as out:
        json.dump(catalog, out, indent=2, ensure_ascii=False, sort_keys=True)
        out.write("\n")


if __name__ == "__main__":
    main()
