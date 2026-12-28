# Make it yours

The workflow and the checks work for every style. **Everything else is a suggestion.** Tell Claude what you want, look at a small sample, say "Add this to my style". Claude writes it in `docs/my-style.md`,
and that file wins over every other guide and skill.

**Make at least these your own before your first public video:** the channel name, the main character, the voice, the kind of stories.

| What | Say for example | Where it lives |
|---|---|---|
| **Channel** | "My channel is called ... Use this logo as watermark: [file]" | `channel.json` |
| **Characters** | "Find 5 surprised faces in the catalog and show them on my character" · "Give her messy red hair and a green hoodie" | your Studio place, one `...Cast` module |
| **Faces** | "I want drawn faces" · "I want faces from the catalog" · "Make the eyes bigger when he is shocked" | the same module |
| **Animation** | "Snappier, like a cartoon" · "Soft and slow, like a film" · "Bigger wind-ups before a jump" · "Study how a cat walks and use that" | `docs/my-style.md`, `BodyKit` settings |
| **Buildings and props** | "Rounder houses with thick roofs" · "A neon city at night" · "Here is a picture, build in this style" | your Studio place |
| **Light** | "Always golden evening light" · "Dark and foggy for the scary parts" | `ShaderLight` moods |
| **Camera** | "Longer shots, fewer cuts" · "More close-ups on the eyes" | `scripts/shot_plan.py` (the numbers at the top) |
| **Stories** | "Scary stories with a twist" · "Two football friends" · "No question at the end" | `docs/my-style.md`, the `story-writing` skill |
| **Length** | "My videos are 30 to 60 seconds" | `channel.json`, `seconds` |
| **Voice** | "Try 3 Fish Audio voices on line 1" · "I record it myself" | `channel.json`, `voice` (only voices you are allowed to use) |
| **Sound effects** | "Fewer sounds, only the important ones" · "Find a better door sound" | `SoundKit`, the film's `...Sfx` list |
| **Music** | "Use this track: [file]" (one you may use on YouTube; name its maker when asked to) | `channel.json`, `music` |
| **Captions** | "Yellow words, at the bottom" | `scripts/captions.py` |
| **Thumbnails** | "Red letters with a black edge" | `scripts/poster_thumb.py`, `FILL` and `GLOW` |

## Getting better, one thing at a time
1. **Pick one weak point** of your last video. "Walks look stiff" is good. "Everything" is not.
2. **Look at something good**: a channel, a film, or yourself doing the move in front of your phone. Give Claude the link, the picture or the frames.
3. **Ask for 2 or 3 versions of a few seconds**, not a whole video.
4. **Choose, and save it:** "Version 2. Add it to my style."
5. If it will come back in later videos, say: **"Put this in a tool so we can use it again."**

## Changing the kit itself
You can change modules, scripts, checks and skills. Say what bothers you and Claude changes it. Two tips: save to GitHub first, so you can go back, and after a change ask "Do the tests and the demo still work?"
If a check complains about something you do on purpose, tell Claude to write that in your style instead of fixing it every time.

**One thing to keep:** do not copy another channel's characters, places, videos or stories. Learning from them is fine.
