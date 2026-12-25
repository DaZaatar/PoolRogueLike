# Old Scratch

An 8-ball pool roguelite for Windows and Linux.

You died owing the Devil. He plays pool. Win your soul back through nine circles of increasingly crooked pool halls.

![Title](docs/title.jpg)
![Table](docs/table.jpg)
![A curve shot](docs/curve.jpg)
![A conversation](docs/talk.jpg)
![The bar](docs/bar.jpg)
![Old Scratch](docs/boss.jpg)

Everything in the game, with numbers: [docs/guide.html](docs/guide.html).

## How it plays

- Every table has a **debt**. Pot balls to pay it: each shot scores **points x mult**.
- Once the debt is paid the **8-ball wakes up**. Sink it to leave. Sink it early, or run out of strokes, and you lose a soul.
- Banks, combos, kick shots, long shots, multi-pots and scoring streaks (Heat) all raise your mult.
- Raise the cue to **curve** round a ball (+3 mult) or **jump** over it (+4 mult). The aim line shows the bend and the landing spot. It hits softer, you see less of the line, and jumping off the table is a scratch.
- Between tables, pick your next door, visit the bar and meet strangers. Your rack is your deck: 12 ball finishes, 59 charms and 10 one-use hexes change how it plays.
- 10 table layouts, 15 bosses, 5 cues to unlock, 5 stakes. Endless mode keeps going past circle nine. Runs save between tables.
- **They remember you.** Bosses recall your last game and what you told them. Each win gives back a piece of the night you died. Every cue has its own ending.

| Control | Action |
| --- | --- |
| Mouse | Aim |
| Hold left, pull back, release | Shoot |
| Right click | Cancel, or re-place the cue ball |
| Wheel | Fine aim |
| WASD, or drag the ball at bottom right | Spin |
| Q / E, or drag the cue at bottom right | Cue angle |
| Space | Fast-forward |
| Esc / F11 | Menu / fullscreen |

## Building

Needs [Godot 4.7](https://godotengine.org) and its export templates.

```sh
godot --path .                                   # play from source
godot --headless --path . --import
mkdir -p build/linux build/windows
godot --headless --path . --export-release Linux
godot --headless --path . --export-release Windows
```

## Layout

- `scripts/data.gd`: all content (charms, balls, hexes, tables, bosses, events) and tuning numbers
- `scripts/story.gd`: what everyone says, what they remember, the endings
- `scripts/pool_sim.gd`: billiards physics, no rendering
- `scripts/table_rules.gd`: scoring, strokes, boss rules, no rendering
- `scripts/table_view.gd`: the table; `scripts/ui.gd`: inks, fonts and shared pieces; `scripts/screens/`: everything else you see
- `tools/`: asset generators and test bots

```sh
godot --headless --path . -s tools/bot.gd -- runs=40 err=0.004 cue=house   # balance simulation
godot --headless --path . -s tools/e2e.gd -- runs=5                        # full runs through the real UI
godot --headless --path . -s tools/sim_test.gd                             # curve, jump and preview physics
godot --headless --path . -s tools/story_test.gd                           # boss memory, reveals, text fits
godot --path . -s tools/audio_test.gd                                      # every sound exists; layers, whistle and loops behave
godot --headless --path . -s tools/boss_test.gd                            # newer bosses, newer charms, endless mode
godot --path . -s tools/charm_test.gd                                      # moving and selling charms
godot --path . -s tools/fit_test.gd                                        # no card text spills over
godot --path . -s tools/strict_test.gd                                     # the strict rules option
godot --path . -s tools/input_test.gd                                      # real mouse and keyboard events
godot --path . -s tools/tour.gd -- /some/dir                               # screenshot every screen
```

Art and audio are generated: `tools/make_woodcuts.py` (characters and endings, cut as SVG), `make_print.py` (ball numerals, print texture, app icon), `make_audio.py` (physical sounds, synthesised) and `make_music.py` (the score, played on the FluidR3 soundfont; needs `apt install fluidsynth fluid-soundfont-gm`).

## Credits

- Icons from [game-icons.net](https://game-icons.net) by Lorc, Delapouite and contributors, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/), recoloured.
- Instruments: FluidR3 GM soundfont by Frank Wen and contributors (MIT).
- Fonts: League Gothic and Barlow Condensed (SIL Open Font License), Yellowtail (Apache 2.0). Licences are in `assets/fonts`.
- Made with [Godot Engine](https://godotengine.org/license) (MIT).
