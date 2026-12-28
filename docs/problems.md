# Problems and what to do

## Setting up
| You see | Do this |
|---|---|
| Claude has no Roblox_Studio | Open Studio with a place, turn on the MCP server in the Assistant settings, restart Claude Code, look at `/mcp` |
| `mcp.bat` is not found | Update Roblox Studio, start it once, turn the MCP server on |
| `setup_pc.py` says TO DO | Do what stands behind the arrow, run it again |
| "no second monitor" | Recording needs one. A TV works too. Everything before recording works without it |
| `study_channel.py` finds nothing | YouTube changed something. Tell Claude: "Update yt-dlp in requirements.txt and install it" |
| Two Studio windows open | Close the one you do not need. Claude could work in the wrong one |

## In Studio
| You see | Why | Do this |
|---|---|---|
| A change does nothing | Studio keeps the old module | `require` a `:Clone()`, build the show again |
| Blank head | The face picture is not loaded yet | Wait a second; before a take `S:warmFaces()` |
| "NO CHARACTERS" | The catalog did not answer | Check the internet, run `SetupPlace` again |
| The wrong picture shape | The device screen is off | `SetupPlace.devices()` |
| Studio call timed out | It took too long, often it still finished | Look at the result first, then split the work |
| Play shows an old state | Play started before saving finished | Stop, save, wait for "saved", Play |
| Everything is slow | Too many parts, or a Roblox game is open | Stash sets, close the game |

## Bodies
| You see | Do this |
|---|---|
| A hand floats beside the thing | Bring the body closer; hand and thing on one point (body method, "Contact first") |
| Feet slide or sink | `actor:walk` on the path; is `cfg.free` on by mistake? |
| It looks stiff | Wind-up, hips first, other arm, a second small move. Knees bend |
| It looks nervous | Too many small moves. Let people rest |
| Arm through a body or a table | Limb in front gets its own depth; path 2 studs from furniture |
| A run looks like a walk | `{run = true}` and 9 studs per second or more |
| Somebody pops up | They walk in, or stand there from the start of the shot |
| Black boxes near the camera | Shoe soles: turn the feet or lift the camera |

## Recording
| You see | Do this |
|---|---|
| Few frames, black or frozen picture | Studio was not in front. Again, hands off |
| No pink card found | `T.go` started before the monitor had turned: wait longer |
| The monitor stays upright | Windows: Settings, Display, that monitor, orientation Landscape |
| Pauses in the film | Run it once without recording first, record at half speed |
| Sounds late or early | Fix the time in the film's `Sfx` list, then make the track again |

## Not in the list?
Tell Claude what you see and at which second, with a screenshot. When it is solved: **"Write this in docs/problems.md."**
