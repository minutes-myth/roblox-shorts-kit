# Start here

You do this once. Go from top to bottom. When something does not work, copy the message to Claude and ask what to do.

**How it works:** Claude Code runs in a Linux window on your PC (WSL). It controls Roblox Studio through a connection called MCP. This folder holds the skills, guides and scripts it uses.

## 1. Set up the PC

**You need:** Windows 10 or 11, a Claude plan that includes Claude Code, a Roblox account, a GitHub account, and a second monitor (recording turns it upright for a few minutes, then puts it back).

| Step | Do this |
|---|---|
| **1. Linux window** | Open PowerShell as administrator, type `wsl --install -d Ubuntu-24.04`, restart the PC. Open **Ubuntu** from the Start menu and choose a name and password |
| **2. Tools** | In Ubuntu: `sudo apt update && sudo apt install -y git gh ffmpeg python3-pip curl` |
| **3. Claude Code** | In Ubuntu: `curl -fsSL https://claude.ai/install.sh \| bash`. Close Ubuntu and open it again |
| **4. Roblox Studio** | Install it from [create.roblox.com](https://create.roblox.com/) and sign in. Open the **Assistant** in Studio, go to its settings, **MCP Servers**, and turn on Studio's own MCP server ([Roblox's guide](https://create.roblox.com/docs/studio/mcp) shows where) |
| **5. This kit** | In Ubuntu: `gh auth login` (choose GitHub.com, HTTPS, your browser), then the lines below |

```
mkdir -p ~/projects && cd ~/projects
gh repo clone minutes-myth/roblox-shorts-kit my-channel
cd my-channel
claude
```
`my-channel` can be any name. Keep the folder inside Ubuntu, not on `C:`. Claude asks whether it may use the **Roblox_Studio** connection: say yes.

**6.** Tell Claude: **"Set up this PC."** It installs the rest and lists what is still open.

**7. Make it your own project** (so your videos are saved in your GitHub, not here). Tell Claude: **"Save this project in my own private GitHub repo."**

**Keys are optional.** They go into the file `.env` in this folder (`nano .env`; save with Ctrl+O, Enter, Ctrl+X). **Never paste a key into the chat.**
| Key | What for | Without it |
|---|---|---|
| `FISH_API_KEY` ([Fish Audio](https://fish.audio/app/api-keys)) | A computer voice reads your story | Record your own voice, with your phone for example |
| the YouTube lines | Upload from here, and read your numbers | Upload by hand on youtube.com. That is easier for the first videos |

## 2. Open Studio and watch the demo
1. In Windows, open this address in File Explorer: `\\wsl.localhost\Ubuntu-24.04\home` → your name → `projects` → `my-channel` → `place`. Double-click **starter.rbxlx**.
2. In Studio: **File → Save to Roblox As**, give it a name. This place is now yours: your world and characters live in it.
3. Tell Claude: **"Set up my Studio place and show me the demo film."**

You see a 10-second film: two people and one last cookie. It shows how the kit works. Tell Claude: **"Explain how the demo was made"**, and try a change: **"Make her angrier"** or **"Let him jump higher."**
When you see your change in Studio, everything works.

## 3. Find your style
Do this before your first video. Claude writes your answers in `docs/my-style.md` and follows them from then on.

**a. Channels you like.** Look on YouTube for 2 or 3 channels whose animation or stories you enjoy. Tell Claude:
> "Study these channels and tell me what I can learn from them: [links]. Then suggest my own characters, animation and stories."

Claude looks at their best and weakest Shorts: how fast, how they open, how people move. **It learns how they work, it does not copy them.** Your characters, places and stories are your own.

**b. Your channel.** Tell Claude: **"Ask me about my style."** It asks what stories you want to tell, for whom, and how it should look and feel. "I don't know yet" is a fine answer: ask for examples.

**c. Your characters.** You do not need to build anything. Claude searches the Roblox catalog for faces, hair and clothes and puts the character together in Studio:
> "Make my main character: [name], [hair], [clothes], [personality]. Find faces in the catalog and show me 3 versions."

Look at them, say what to change, then ask for one or two more people. You should be able to tell them apart from far away.

**d. Your world, small first.** One sample, then more:
> "Build one house, one tree and one street lamp in my style, next to my character."

**e. Your movement.** Ask for a few seconds before a whole video:
> "Let my character walk in, get a fright and run away. Show me a snappy version and a soft version."

When you like something, say **"Add this to my style."** More ideas: [make-it-yours](make-it-yours.md).

## 4. Make your first video
Go to **[first-video](first-video.md)**.

---

## For Claude
- **Order:** part 1, 2, 3, 4. Find out what is done already (`python3 scripts/setup_pc.py`, `docs/my-style.md`) and continue there. One step at a time, in plain words; most people here are new to this.
- **"Set up this PC":** `python3 scripts/setup_pc.py --install`, then explain only what is still open. The person types everything with `sudo`, sign-ins and keys. Never ask for a key, never print `.env`.
- **Own repo:** `git remote rename origin kit`, then after asking for the name: `gh repo create <name> --private --source . --remote origin --push`. News from the kit later: `git fetch kit`, show what is new, merge only
  what they want. Never push to `kit`.
- **"Set up my Studio place":** in Edit, `print(require(game.ServerStorage.ShortsKit.SetupPlace:Clone()).run())`. It needs the internet for the two characters. Then `S = require(game.ReplicatedStorage.ShortsKit.DemoShow:Clone())()`,
  `S:apply(t)` at the middle of each shot, look at a still of each, and show the film in Play (`WatchShow`, see how-we-make-videos step 7). In Play use the Client.
- The demo out of the place later: `SetupPlace.removeDemo()`. The Demo modules stay as the example.
- **Studio's connection missing:** Studio open with a place, the MCP server on, then restart Claude Code (`/mcp` shows it).
- **Style:** use the `channel-study` skill for channels, `CastKit` for characters (search, show 3 side by side with `C.lineup`, look at them yourself first), `roblox-set-style` for the world. Write every yes in `docs/my-style.md`.
