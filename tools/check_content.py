#!/usr/bin/env python3
"""Checks the game's content before a build; exits 1 (and the build stops) on a problem.

1. Every data .csv under content/ uses Godot's "keep" importer. Godot imports a .csv as a
   translation by default, and then the raw file is left out of exported builds, so the game
   can't read it there (playtest bug: no card scenes in the app).
2. Every sentence a learning card speaks (the first two examples of each word) has a scene in
   content/words/scenes.csv.
3. Every line key in the code and the chapters is a row of content/voice/lines.csv, and every
   word a chapter names is in the word list. A wrong key is silent in the game.
4. Every text the game can say has its generated voice file. Without one the game falls back to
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
    for sentence in (word.get("examples_en") or "").split("|")[:2]:
        if sentence.strip() and sentence.strip() not in scenes:
            problems.append(f'card sentence without a scene ({word["id"]}): "{sentence.strip()}"')

# Sounds the game loads from files (not synthesized) must exist and loop.
for name in ("audio/sfx/engine_loop.ogg",):
    f = ROOT / name
    imp = f.with_name(f.name + ".import")
    if not f.exists():
        problems.append(f"missing sound {name}")
    elif not imp.exists() or "loop=true" not in imp.read_text():
        problems.append(f"{name} must be imported with loop=true")

words = {w["id"] for w in csv.DictReader((ROOT / "content/words/words.csv").open(encoding="utf-8"))}
lines = {row["key"] for row in csv.DictReader((ROOT / "content/voice/lines.csv").open(encoding="utf-8"))}
# Only names with a line's own beginning ("line:", "ch1:") are line keys; "chapter:x" is a save key.
beginnings = "|".join(sorted({re.escape(key.split(":")[0]) for key in lines}))
used = re.compile(rf'"((?:{beginnings}):[a-z0-9_]+)"')
for path in [*(ROOT / "game").rglob("*.gd"), *(ROOT / "content/chapters").glob("*.tres")]:
    text = path.read_text(encoding="utf-8")
    for key in sorted(set(used.findall(text)) - lines):
        problems.append(f'{path.relative_to(ROOT)}: no line "{key}" in content/voice/lines.csv')
    if path.suffix == ".tres":
        for word in sorted(set(re.findall(r'^word = &"(\w+)"', text, re.M)) - words):
            problems.append(f'{path.relative_to(ROOT)}: no word "{word}" in content/words/words.csv')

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
print(f"Content check OK: {len(scenes)} scenes, {len(lines)} lines, {spoken} voices, all data files packed.")
