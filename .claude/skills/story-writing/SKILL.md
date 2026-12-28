---
name: story-writing
description: Use when pitching, writing, revising or checking the story or script of a video (any niche - comedy, romance, mystery, adventure, horror, sports, facts), choosing a premise, hook, title or ending, fixing a script that feels slow, flat, confusing or like the last one, or preparing its narration.
---

# Writing the story

**The niche belongs to the person.** This skill says how a short holds people, not what it is about. Read `docs/my-style.md` first; it wins over this page.
No niche in it yet? Ask for three things before pitching: what kind of story, who is in it, and how the viewer should feel at the end. Write the answers down there.

The words come first because everything is built on their timing. **The checker is the minimum. The person's yes decides.**

## Order of work
1. `python3 scripts/ideas.py list`, then pitch **3** ideas: title, the story in one sentence, the ending, the places. Say which one you would pick and why.
2. `python3 scripts/ideas.py check "<premise>"`: never the same idea twice. It compares words only, so read the list yourself too.
3. Write `stories/<slug>/story.md` (format below), then `python3 scripts/story_check.py stories/<slug>/story.md`. Fix every FAIL, look at every WARN.
4. Read it aloud as a stranger: the self-read below. Rewrite the weak lines.
5. Show the whole script. **Wait for a yes** before any voice. Then `python3 scripts/ideas.py add ...` so it is on the list.

## What holds a viewer
| Part | Write it like this |
|---|---|
| **Hook** (line 1 = title = first picture) | One sentence, 12 words or fewer, a situation you can see and that raises a question. The first picture shows it already happening |
| **Lines 2-5** | All events. Most people leave in the first 15 seconds. No "Hi, I'm Sam", no backstory: name people inside an action ("Sam, the slowest runner here, grabbed my bag") |
| **Middle** | Every line answers a small question and opens the next. Join lines with *but* and *so*, never *and then* |
| **The answer** | Held back until the last third. Tease it, do not tell it |
| **After the reveal** | Two lines at most, each a new action, then the end |
| **End** | Echoes a word of the hook. A bad ending is fine when the last line still lands |
| **Closing question** | Optional, 8 words or fewer, easy to answer (yes or no). People leave when the story is over |

These are lessons from one storytelling channel plus common craft: a good start, not a law. Your own numbers win over them.

## The spine (five short answers before writing)
- **want**: one concrete thing the main character is after.
- **belief**: the wrong thing they believe, said early, overturned late.
- **gag**: one joke or image that comes back three times, different each time. (No comedy? Then a repeated sign or sound.)
- **debate**: the thing viewers will disagree about.
- **plants**: a clue in plain sight early that pays off late.
**Swap test:** put another character with another problem into the script. If it still works, it is a template: rewrite it.

## Must make sense on screen
- **Every verb becomes a shot.** Write what can be SEEN: "she threw my shoe into the pool", not "she was upset with me".
- A place changes only when a line takes us there ("I ran to the bus stop"). Two to four places; for a first video, one or two.
- A thing carries the reveal: a photo, a key, a message.
- No sound words in the narration (bang, whoosh). The sound effects do that.
- One line = one sentence of 16 words or fewer = one shot.
- Short, plain words, first person or a clear "he / she". A listener hears it once.

## Vary it
YouTube does not pay for videos that look mass-produced. Beside your last 5 videos, at least 4 of these differ, the first two always:
shape + ending / the reveal / who the other person is / the places / the wording of the title / the last line.
Shapes to rotate: a rule or power with a catch, a downfall, a comeback, a plan that backfires, two rivals, the wrong person, swapped roles, a chase against a clock, a mystery.
Endings: `hers`, `his`, `bad`, `sweet`, `open`, or your own word.

## story.md
```
# My umbrella only opens INDOORS!
kind: comedy
logline: A boy needs one dry walk to his interview, but his umbrella only opens indoors.
mc: Sam | narrator, late for his first job | tag: yellow raincoat
cast: Grandma June | calm, always one step ahead
scenes: hallway; bus stop @ "ran to the bus stop"
props: the umbrella, a tiny bell
shape: backfire
ending: his
want: reach the interview dry
belief: The umbrella hates me
gag: umbrella, bell
debate: was the umbrella broken
plants: the tiny bell on the handle (plant L3 -> payoff L13)

## Narration
{hook} My umbrella only opens INDOORS, and it's pouring outside!
{trigger} I shook it on the porch, and it stayed shut.
```
The words after `@` stand exactly like that in the narration. `{name}` marks a line where something really changes: names in [references/jolts.md](references/jolts.md).
The first one after the hook by word 25, never more than 35 words without one. A complete example that passes: `tests/fixtures/good.md`. The length comes from `channel.json` (`seconds`).

## Self-read before showing it
| Ask of every line | If not |
|---|---|
| Can I draw it? | Turn it into an action |
| Would I still be listening here? | Cut it, or move an event here |
| Does it follow from the line before? | Add the *but* or the *so* |
| Did I already know this? | Cut it |
| Would THIS character say it like that? | Say it their way |

## Narration
`python3 scripts/narrate.py stories/<slug>` (Fish Audio), or `--audio <file>` for the person's own recording. One voice, one take, never joined from pieces.
Emotion only on lines that need it, in `delivery.json`: `{"1": "[shocked]", "9": "[whispering]"}`. Listen for words read wrong, sentences that stop in the middle and a flat hook.
Make 2 or 3 takes with `--name take-1`..., let the person choose. **The chosen take is locked: its word times drive the animation.** Copy the measured words per minute into `channel.json`.

## Learn from your own videos
2 or 3 days after a video is public: `youtube_stats.py sync`, `perf_log.py add <slug> --changed "<the ONE new thing>"`, `retention.py <slug>` (which lines lose people).
Change one thing per video, or you will not know what worked. One video proves nothing; write a lesson in `docs/my-style.md` after it repeats.
