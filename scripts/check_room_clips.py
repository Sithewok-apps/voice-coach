"""Fails when a clip listed in room.json is not in the built app's RoomClips folder.
Usage: check_room_clips.py <room.json> <RoomClips folder>"""
import json
import os
import sys

people = json.load(open(sys.argv[1]))["people"]
wanted = [f"{p['id']}-{r}.mp4" for p in people for r in p["reactions"]]
missing = [name for name in wanted if not os.path.exists(os.path.join(sys.argv[2], name))]
if missing:
    print(f"error: {len(missing)} of {len(wanted)} Room clips are missing from this build (first: {missing[0]}). "
          "Put the clips in VoiceCoach/RoomClips before archiving.")
    sys.exit(1)
print(f"All {len(wanted)} Room clips are in the build.")
