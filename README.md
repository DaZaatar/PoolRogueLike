# Old Scratch

An 8-ball pool roguelite for Windows and Linux.

You died owing the Devil. He plays pool. Win your soul back through nine circles of increasingly crooked pool halls.

![Title](docs/title.jpg)
![Table](docs/table.jpg)
![The bar](docs/bar.jpg)
![Old Scratch](docs/boss.jpg)

## How it plays

- Every table has a **debt**. Pot balls to pay it: each shot scores **points x mult**.
- Once the debt is paid the **8-ball wakes up**. Sink it to leave. Sink it early, or run out of strokes, and you lose a soul.
- Banks, combos, kick shots, long shots, multi-pots and scoring streaks (Heat) all raise your mult.
- Between tables, pick your next door, visit the bar and meet strangers. Your rack is your deck: 12 ball finishes, 35 charms and 10 one-use hexes change how it plays.
- 10 table layouts, 6 bosses, 5 cues to unlock, 5 stakes. Runs save between tables.

| Control | Action |
| --- | --- |
| Mouse | Aim |
| Hold left, pull back, release | Shoot |
| Right click | Cancel, or re-place the cue ball |
| Wheel | Fine aim |
| WASD, or drag the ball at bottom right | Spin |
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
- `scripts/pool_sim.gd`: billiards physics, no rendering
- `scripts/table_rules.gd`: scoring, strokes, boss rules, no rendering
- `scripts/table_view.gd`: the 3D table; `scripts/screens/`: everything else you see
- `tools/`: asset generators and test bots

```sh
godot --headless --path . -s tools/bot.gd -- runs=40 err=0.004 cue=house   # balance simulation
godot --headless --path . -s tools/e2e.gd -- runs=5                        # full runs through the real UI
godot --path . -s tools/tour.gd -- /some/dir                               # screenshot every screen
```

Art and audio are generated: `tools/make_portraits.py` and `make_medallions.py` (Blender's `bpy`), `make_textures.py` and `make_audio.py` (numpy, scipy, ffmpeg).

## Credits

- Icons from [game-icons.net](https://game-icons.net) by Lorc, Delapouite and contributors, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/), recoloured and rendered as medallions.
- Fonts: Limelight, Bebas Neue, Barlow Condensed (SIL Open Font License, see `assets/fonts`).
- Made with [Godot Engine](https://godotengine.org/license) (MIT).
