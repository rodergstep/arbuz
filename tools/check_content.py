#!/usr/bin/env python3
"""Checks the game's content before a build; exits 1 (and the build stops) on a problem.

1. Every data .csv under content/ uses Godot's "keep" importer. Godot imports a .csv as a
   translation by default, and then the raw file is left out of exported builds, so the game
   can't read it there (playtest bug: no card scenes in the app).
2. Every sentence a learning card speaks (the first two examples of each word) has a scene in
   content/words/scenes.csv.
3. Every line key in the code and the chapters is a row of content/voice/lines.csv, and every
   word a chapter names is in the word list. A wrong key is silent in the game.
4. The talks of content/talks/talks.csv say known lines, their words and people exist, and every talk
   a chapter asks for is there. Every place a chapter names exists in its town.
5. Every text the game can say has its generated voice file. Without one the game falls back to
   the computer's own voice, and nothing reports it.
"""
import csv
import importlib.util
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
problems = []

for path in (ROOT / "content").rglob("*.csv"):
    imp = path.with_name(path.name + ".import")
    if not imp.exists() or 'importer="keep"' not in imp.read_text():
        problems.append(f'{path.relative_to(ROOT)}: importer must be "keep" (copy content/words/words.csv.import)')

scenes = {r["sentence"].strip(): r for r in csv.DictReader((ROOT / "content/words/scenes.csv").open(encoding="utf-8"))}
for word in csv.DictReader((ROOT / "content/words/words.csv").open(encoding="utf-8")):
    # "Знайди калюжу!", not "калюжа".
    changes = word["topic"] in ("animals", "people") or word["uk"].endswith(("а", "я"))
    if changes and word["topic"] != "numbers" and not word["uk_acc"]:
        problems.append(f'words.csv: "{word["uk"]}" ({word["id"]}) needs its uk_acc form')
    for sentence in (word.get("examples_en") or "").split("|")[:2]:
        if sentence.strip() and sentence.strip() not in scenes:
            problems.append(f'card sentence without a scene ({word["id"]}): "{sentence.strip()}"')

# Every sound of the game has its file: a missing one is silent and nothing reports it.
kinds = re.findall(r'^\t&"(\w+)": \[-', (ROOT / "game/core/sfx.gd").read_text(encoding="utf-8"), re.M)
for name in [f"sfx/{k}_1" for k in kinds] + [f"music/{t}" for t in ("village", "england", "night", "festival")]:
    if not (ROOT / "audio" / f"{name}.ogg").exists():
        problems.append(f"missing sound audio/{name}.ogg")
played = "\n".join(f.read_text(encoding="utf-8") for f in (ROOT / "game").rglob("*.gd"))
for kind in sorted(set(re.findall(r'Sfx\.play(?:_at)?(?:\.bind)?\(&"(\w+)"', played)) - set(kinds)):
    problems.append(f'Sfx has no sound "{kind}"')

# Sounds that go on and on must loop.
loops = [f"audio/ambience/{n}.ogg" for n in ("birds", "crickets", "rain", "stream", "waves")]
for name in ("audio/sfx/engine_loop.ogg", "audio/sfx/tractor_loop.ogg", *loops):
    f = ROOT / name
    imp = f.with_name(f.name + ".import")
    if not f.exists():
        problems.append(f"missing sound {name}")
    elif not imp.exists() or "loop=true" not in imp.read_text():
        problems.append(f"{name} must be imported with loop=true")

words = {w["id"] for w in csv.DictReader((ROOT / "content/words/words.csv").open(encoding="utf-8"))}
lines = {row["key"] for row in csv.DictReader((ROOT / "content/voice/lines.csv").open(encoding="utf-8"))}
# Any "name:name" is a line key, except what the save remembers ("chapter:bakery", "word:duck")
# and an animated property ("position:y").
used = re.compile(r'"(?!chapter:|word:)([a-z][a-z0-9_]*:[a-z0-9_]{2,})"')
for path in [*(ROOT / "game").rglob("*.gd"), *(ROOT / "content/chapters").glob("*.tres")]:
    text = path.read_text(encoding="utf-8")
    for key in sorted(set(used.findall(text)) - lines):
        problems.append(f'{path.relative_to(ROOT)}: no line "{key}" in content/voice/lines.csv')
    if path.suffix == ".tres":
        for word in sorted(set(re.findall(r'^word = &"(\w+)"', text, re.M)) - words):
            problems.append(f'{path.relative_to(ROOT)}: no word "{word}" in content/words/words.csv')

# The talks: every row can be played, and every talk of a chapter is there.
NEEDS = {"greet": ("who", "line"), "say": ("line",), "ask": ("word", "line"), "card": ("who", "word"),
         "thank": ("who", "line"), "party": ("line",)}
people = {f.stem for f in (ROOT / "assets/models/people").glob("*.glb")}
talks = set()
for number, row in enumerate(csv.DictReader((ROOT / "content/talks/talks.csv").open(encoding="utf-8")), 2):
    talks.add(row["talk"])
    at = f"content/talks/talks.csv:{number}"
    if row["do"] not in NEEDS:
        problems.append(f'{at}: nothing is called "{row["do"]}" (do: {", ".join(NEEDS)})')
    for cell in NEEDS.get(row["do"], ()):
        if not row[cell]:
            problems.append(f'{at}: "{row["do"]}" needs a {cell}')
    for cell, known in (("line", lines), ("word", words), ("who", people)):
        if row[cell] and row[cell] not in known:
            problems.append(f'{at}: no {cell} "{row[cell]}"')

# A place is named in the town's script: &"by_baker": ...
TOWNS = {"village": "ukraine_village/hill_village.gd", "england": "england/harbour_town.gd"}
places = {t: set(re.findall(r'^\t\t&"(\w+)": ', (ROOT / "game/world" / f).read_text(encoding="utf-8"), re.M))
          for t, f in TOWNS.items()}
for path in (ROOT / "content/chapters").glob("*.tres"):
    text = path.read_text(encoding="utf-8")
    town = "village" if path.stem in ("prologue", "village_practice") else "england"
    for talk in sorted(set(re.findall(r'^talk_id = &"(\w+)"', text, re.M)) - talks):
        problems.append(f'{path.relative_to(ROOT)}: no talk "{talk}" in content/talks/talks.csv')
    for names in re.findall(r"^(?:home_)?places = Array\[StringName\]\(\[(.*)\]\)", text, re.M):
        for place in sorted(set(re.findall(r'&"(\w+)"', names)) - places[town]):
            problems.append(f"{path.relative_to(ROOT)}: no place \"{place}\" in {TOWNS[town]}")

# The generator knows every text and its file name; ask it instead of repeating its rules here.
spec = importlib.util.spec_from_file_location("generate_voices", ROOT / "audio_gen/generate_voices.py")
voices = importlib.util.module_from_spec(spec)
spec.loader.exec_module(voices)
spoken = 0
for lang, texts in voices.collect().items():
    spoken += len(texts)
    for text in sorted(texts):
        if not (ROOT / "audio/voice" / lang / voices.voice_name(lang, text)).exists():
            problems.append(f'no voice file ({lang}): "{text}" (run audio_gen/generate_voices.py)')

if problems:
    print("Content check FAILED:")
    for p in problems:
        print("  -", p)
    sys.exit(1)
print(f"Content check OK: {len(scenes)} scenes, {len(lines)} lines, {len(talks)} talks, {spoken} voices, all data files packed.")
