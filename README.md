# Sakuga

Anime effects for [Your Only Move Is HUSTLE](https://store.steampowered.com/app/2212330/Your_Only_Move_Is_HUSTLE/).

![The five characters hitting things](docs/sakuga.gif)

Every character has a look of its own, from the first hit to the knockout:

| | Colour | Explosions | Swings |
|---|---|---|---|
| Cowboy | blood red | torn paper | blade arcs |
| Ninja | teal | whirlwind | fast strikes |
| Wizard | the element of the spell | magic circle | sparkles |
| Robot | hazard yellow | steel plates | heavy, angular |
| Mutant | acid green | slime | three claws |

Supers get a cut-in:

![Cut-ins](docs/cut-ins.png)

Characters made by other modders share a violet look.

## Install

Put [`Sakuga.zip`](dist/Sakuga.zip) in the game's `mods` folder, next to the executable. Don't unzip it.

It only changes what you see: moves, hitboxes and damage stay the same, and your opponent doesn't need it.

## Settings

**F7** turns everything on or off, even in the middle of a match.

The rest is in `sakuga.json`, in `%APPDATA%\YourOnlyMoveIsHUSTLE`:

| Key | Default | |
|---|---|---|
| `flashes` | `true` | full-screen colour on heavy hits and knockouts |
| `focus_lines` | `true` | lines rushing in from the edges |
| `cut_in` | `true` | the band on supers |
| `shake` | `1.0` | camera shake, `0` for none |
| `zoom` | `1.0` | camera punch, `0` for none |

**Photosensitivity:** full-screen flashes are capped at two per second, plus one on the knockout. Set `flashes` to `false` to remove them.

## Give a character its own look

`src/Sakuga/core/Cast.gd` lists who gets which colours, shapes and cut-in, and what each projectile leaves behind. A modded character is one more entry, under the name of its scene.

`python package.py` builds the zip.

---

Fan-made, not affiliated with the game or its authors. No game files are included.
