---
name: channel-study
description: Use when the person names or links a YouTube channel or video they like, want to learn from or be inspired by, asks "make it like this channel", asks why a channel does well, or wants a style, characters or stories for their own channel developed from examples.
---

# Learning from a channel

**Take the craft, never the content.** Pace, camera distance, how a story opens and how loud a sound is are craft. Characters, sets, jokes, lines, story ideas, titles, logos and footage belong to
that channel. The result of a study is something of the person's OWN. Asked for "exactly like them"? Explain that copying can cost them the channel, and offer the craft plus their own idea.

## 1. Look
```
python3 scripts/study_channel.py list  <link or @name>
python3 scripts/study_channel.py watch <link or @name> 4
```
Each takes a few minutes and looks at the newest 60 Shorts only: say so in the notes. `watch` puts the 4 best and 2 weakest Shorts in `outbox/study/<channel>/`: `report.json` (shots, lengths, speech, words) and one `<id>_shots.jpg` per video, a picture of every shot.
**Open every shots sheet with Read** and read what is said beside it. Numbers alone are not a study. Need the movement? Cut a short stretch into frames:
`ffmpeg -ss 3 -t 2 -i <video> -vf "fps=10,scale=240:-2,tile=5x4" -frames:v 1 outbox/study/<channel>/move.png`.
The script cannot download it? Ask the person for screenshots or a description, and say in the notes what you did not see.

## 2. Write `docs/study/<channel>.md`
| Look at | Answer |
|---|---|
| Story | How does line 1 open, what happens in the first 5 lines, where is the reveal, how does it end? What do the best ones have that the weak ones lack? |
| Pace | Shot length (middle one), shots in the first 10 s, words per minute |
| Camera | Wide, medium or close, how often; does it move; where is the subject in the frame |
| Animation | Snappy or soft, how big are the poses, what rests, how do people walk, react and touch things |
| Faces | Drawn or 3D, how often they change, which feelings |
| Look | Shapes, colours, light, how full the sets are |
| Sound | How many effects, how loud, music, silence |
| Text | Title wording, captions, thumbnails |

Every line says whether it is **seen** (which videos) or a **guess**. Six videos show habits, they do not prove why a channel is big.

## 3. Turn it into their own
1. Say in a few lines what you learned, best first. Ask what they like and what they do not want.
2. Suggest 5 to 8 craft choices to use and 3 things to do differently on purpose, so that nobody mixes the two channels up. Two or three channels studied together give a more own mix than one.
3. Propose their own set: a main character (look, personality, one thing you recognise from far away), 2 other characters, a look for the world, 3 story ideas.
4. **Copy test:** would a fan of that channel say "that's them"? Change the character, the world or the story shape until the answer is no.
5. Write what they say yes to in `docs/my-style.md`. Make samples in Studio: characters first, then a few seconds of animation.
6. `python3 scripts/study_channel.py clean` deletes the downloaded videos. Never publish, reuse or commit them.
