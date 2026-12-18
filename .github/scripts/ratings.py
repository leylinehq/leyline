#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Adds one accepted compatibility report (a GitHub issue made from compatibility_report.yml) to
ratings/ratings.json. A game's rating is the most common one among its reports, the newer winning ties.

    ratings.py <ratings.json> <issue body file> <issue date YYYY-MM-DD>
"""
import json
import re
import sys

RATINGS = ["flawless", "playable", "tweaks", "broken"]


def fields(body):
    """The answers of a GitHub issue form: '### Label' followed by the answer."""
    out, label = {}, None
    for line in body.splitlines():
        m = re.match(r"^###\s+(.*)$", line)
        if m:
            label = m.group(1).strip().lower()
            out[label] = ""
        elif label is not None:
            out[label] = (out[label] + "\n" + line).strip()
    return {k: ("" if v == "_No response_" else v) for k, v in out.items()}


def main():
    path, body_file, date = sys.argv[1], sys.argv[2], sys.argv[3]
    f = fields(open(body_file, encoding="utf-8").read())
    name = f.get("game", "").strip()
    rating_text = f.get("rating", "").lower()
    rating = next((r for r in RATINGS if rating_text.startswith(r) or (r == "tweaks" and rating_text.startswith("needs tweaks"))), None)
    if not name or not rating:
        sys.exit("The issue has no game or rating.")
    backend = {"d3dmetal": "d3dmetal", "dxmt": "dxmt", "dxvk": "dxvk", "wined3d": "wined3d", "automatic": "auto"}.get(
        f.get("graphics backend", "").strip().lower(), "")
    appid = re.sub(r"\D", "", f.get("steam app id (optional)", ""))

    data = json.load(open(path, encoding="utf-8"))
    games = data.setdefault("games", [])
    key = lambda g: (str(g.get("steam_appid", "")) == appid and appid) or g["name"].lower() == name.lower()
    game = next((g for g in games if key(g)), None)
    if game is None:
        game = {"name": name, "reports": 0, "votes": {}}
        games.append(game)
    votes = game.setdefault("votes", {})
    votes[rating] = votes.get(rating, 0) + 1
    game["reports"] = game.get("reports", 0) + 1
    game["rating"] = max(votes, key=lambda r: (votes[r], r == rating))
    if appid:
        game["steam_appid"] = int(appid)
    if backend and rating in ("flawless", "playable"):
        game["backend"] = backend
    game["updated"] = date
    games.sort(key=lambda g: g["name"].lower())
    with open(path, "w", encoding="utf-8") as out:
        json.dump(data, out, indent=2, ensure_ascii=False)
        out.write("\n")
    print(f"{name}: {game['rating']} ({game['reports']} report(s))")


if __name__ == "__main__":
    main()
