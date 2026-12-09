#!/usr/bin/env python3
"""Builds the two data files of The Room from the clip folder and the crowd lines.

    python3 scripts/make_room_manifest.py [clips_dir] [lines_json] [out_dir]

Defaults: design/room-trial/app-clips, design/tough-crowd-lines.json, VoiceCoach/Content.

Writes:
  room.json       the cast: every person with an "idle" clip, their role and reactions; for
                  villains also what sets them off ("trigger"), their hostile clips, the clip
                  played when they are won over ("beaten"), a display name and a short reason.
  room-chat.json  the lines of the simulated chat, grouped by trigger, delivery tag removed.

The clips themselves are not read, only their names: "<person>-<reaction>.mp4".
"""
import json
import os
import re
import sys

ROLES = [
    "nodder", "note-taker", "poker-face", "phone-checker", "yawner",
    "snacker", "latecomer", "whisperer", "eye-roller", "interrupter",
]

# The live problems the app can measure. "swings" (big loudness swings) is used by one villain only.
ANY = ["quiet", "slow", "fast", "fillers", "flat"]

# id -> (display name, trigger, reverse, reason). Names for villains 2 to 19 are placeholders
# until the owner names them. Reasons attack the performance, never the person.
VILLAINS = {
    "hostilia": ("Hostilia", ["slow", "fillers"], True, "Enjoys every stumble and every freeze."),
    "villain-2": ("The Academic", ["fillers"], False, "Winces at filler words."),
    "villain-3": ("The Creative", ["flat"], False, "Bored by a flat, even voice."),
    "villain-4": ("The Coach", ["slow"], False, "No patience for long pauses or a slow pace."),
    "villain-5": ("The Grandmother", ["quiet"], False, "Pities a quiet voice."),
    "villain-6": ("The Founder", ["fast"], False, "Switches off when you rush."),
    "villain-7": ("The Student", ["fillers", "quiet"], False, "Doubts anyone who sounds unsure."),
    "villain-8": ("The Neighbour", ["slow"], False, "Wants to cut in at any pause."),
    "villain-9": ("The Rival", ["quiet"], False, "Pounces on low energy."),
    "villain-10": ("The Judge", ANY, False, "Marks down any dip at all."),
    "villain-11": ("The Old Teacher", ["quiet", "fillers"], False, "Can't abide mumbling."),
    "villain-12": ("The Cynic", ["fast", "swings"], False, "Distrusts over-acting."),
    "villain-13": ("The Heckler", ANY, False, "Jeers at any slip."),
    "villain-14": ("The Outlaw", ANY, False, "Unimpressed by any slip."),
    "villain-15": ("The Easily Shocked", ["fillers"], False, "Waits to be let down by a filler."),
    "villain-16": ("The Sceptic", ["fillers", "quiet"], False, "Doubts anyone who sounds unsure."),
    "villain-19": ("The Old Rival", ["quiet"], False, "Pounces on low energy."),
    "villain-17": ("The Chihuahua", ["fillers", "slow", "quiet"], False, "Growls at every stumble."),
    "villain-18": ("The Clown", ["fillers", "flat"], False, "Honks at fillers and a flat voice."),
    "villain-20": ("The Critic", ["fast"], False, "Unimpressed when you rush."),
    "villain-21": ("The Know-It-All", ["flat", "quiet", "fillers"], False, "Sure he could say it better."),
}
# Hostilia's clips have their own names.
HOSTILIA_HOSTILE = ["smirk", "delight"]
HOSTILIA_BEATEN = "sour"

CHAT_GROUPS = ["quiet", "slow", "fast", "fillers", "flat", "mumble", "approve"]
# Delivery tags that mark a line as gentle enough for a friendly room.
MILD_TAGS = {"calling out", "pleading", "calming", "confused"}


def natural(key):
    return [int(part) if part.isdigit() else part for part in re.split(r"(\d+)", key)]


def read_cast(clips_dir):
    people = {}
    for name in sorted(os.listdir(clips_dir)):
        if not name.endswith(".mp4"):
            continue
        stem = name[:-4]
        person = None
        if stem.startswith("hostilia-"):
            person = "hostilia"
        else:
            match = re.match(r"^([a-z-]+-\d+)-", stem)
            if match:
                person = match.group(1)
        if person is None:
            print("skipped (name not understood):", name, file=sys.stderr)
            continue
        people.setdefault(person, []).append(stem[len(person) + 1:])

    out = []
    for person in sorted(people, key=natural):
        reactions = sorted(people[person])
        if "idle" not in reactions:
            print("skipped (no idle clip):", person, file=sys.stderr)
            continue
        if person in VILLAINS:
            name, trigger, reverse, reason = VILLAINS[person]
            if person == "hostilia":
                hostile = [r for r in HOSTILIA_HOSTILE if r in reactions]
                beaten = HOSTILIA_BEATEN if HOSTILIA_BEATEN in reactions else None
            else:
                hostile = [r for r in reactions if r not in ("idle", "beaten")]
                beaten = "beaten" if "beaten" in reactions else None
            entry = {
                "id": person, "role": "villain", "reactions": reactions, "name": name,
                "trigger": trigger, "reverse": reverse, "hostile": hostile, "reason": reason,
            }
            if beaten:
                entry["beaten"] = beaten
            out.append(entry)
        elif person.startswith("villain-"):
            print("skipped (villain with no entry in VILLAINS):", person, file=sys.stderr)
        else:
            role = person.rsplit("-", 1)[0]
            if role not in ROLES:
                print("skipped (unknown role):", person, file=sys.stderr)
                continue
            out.append({"id": person, "role": role, "reactions": reactions})
    return out


def read_chat(lines_json):
    with open(lines_json, encoding="utf-8") as handle:
        lines = json.load(handle)
    groups = {group: [] for group in CHAT_GROUPS}
    for line in lines:
        match = re.match(r"^crowd-([a-z]+)-\d+", line["file"])
        if not match or match.group(1) not in groups:
            continue
        tag = re.match(r"^\s*\[([^\]]*)\]\s*", line["text"])
        text = line["text"][tag.end():].strip() if tag else line["text"].strip()
        if not text:
            continue
        mild = bool(tag) and tag.group(1) in MILD_TAGS
        groups[match.group(1)].append({"text": text, "mild": mild})
    return groups


def write(path, value):
    with open(path, "w", encoding="utf-8") as handle:
        json.dump(value, handle, ensure_ascii=False, indent=1)
        handle.write("\n")


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    args = sys.argv[1:]
    clips_dir = args[0] if len(args) > 0 else os.path.join(root, "design", "room-trial", "app-clips")
    lines_json = args[1] if len(args) > 1 else os.path.join(root, "design", "tough-crowd-lines.json")
    out_dir = args[2] if len(args) > 2 else os.path.join(root, "VoiceCoach", "Content")

    people = read_cast(clips_dir)
    write(os.path.join(out_dir, "room.json"), {"people": people})
    villains = sum(1 for person in people if person["role"] == "villain")
    print("room.json: %d people (%d ordinary, %d villains), %d clips" % (
        len(people), len(people) - villains, villains, sum(len(p["reactions"]) for p in people)))

    chat = read_chat(lines_json)
    write(os.path.join(out_dir, "room-chat.json"), {"lines": chat})
    print("room-chat.json: " + ", ".join("%s %d (%d mild)" % (
        group, len(chat[group]), sum(1 for line in chat[group] if line["mild"])) for group in CHAT_GROUPS))


if __name__ == "__main__":
    main()
