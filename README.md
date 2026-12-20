# Clear Water – a clear view under water

A VISE Luau script for VODKA. Press one key and the water stops being murky: you see farther and brighter
while diving. Above water everything looks as before.

![Clear Water](clear-water-cover.png)

<p align="center">
  <a href="https://github.com/nilszh/clear-water/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/nilszh/clear-water?style=flat-square&color=2b3240&label=release"></a>
  <img alt="GTA VI 1.0.2.1" src="https://img.shields.io/badge/GTA%20VI-1.0.2.1-E81B2C?style=flat-square">
  <a href="https://github.com/letilav0/VISE"><img alt="Built for VISE" src="https://img.shields.io/badge/built%20for-VISE-2160F0?style=flat-square"></a>
  <img alt="One Luau script" src="https://img.shields.io/badge/Luau-one%20script-2b3240?style=flat-square">
  <img alt="Keyboard: U key" src="https://img.shields.io/badge/keyboard-U%20key-2b3240?style=flat-square">
  <a href="https://github.com/nilszh/clear-water/blob/main/LICENSE"><img alt="License: MIT" src="https://img.shields.io/github/license/nilszh/clear-water?style=flat-square&color=2b3240&label=license"></a>
</p>

**Download:** [latest release](https://github.com/nilszh/clear-water/releases/latest) (`Clear-Water-v1.0.zip`)

**Found a bug?** [Open an issue](https://github.com/nilszh/clear-water/issues/new/choose).

## Before and after

Same spot, same time: off, farther view and full view.

![Clear Water: off, farther view and full view](clear-water-comparison.png)

## Features

- **Two levels.** *Farther view* (about 2.5 times the game's visibility) or *full view* (about 10 times). Both also make
  the water's haze brighter.
- **Only under water.** The script acts when the camera goes under and gives the game's own values back when
  it comes up.
- **One key.** `U` switches between off, farther view and full view. The key can be changed in the VISE Menu
  or in the script.
- **Small message** at the top of the screen when the level changes.
- **Off at every start**, until you press the key. You can change that in the settings.
- **English and German.** The script follows the game language and uses English for all others. More
  languages can be added in the script.

It only changes how the water looks. Your save, your breath and the animals stay as they are.

## Requirements

- [VODKA](https://github.com/skuza-oss/vodka).
- [VISE](https://github.com/letilav0/VISE/releases/latest), installed into the VODKA folder.
- Optional: the **VISE Menu**, to change the level and the key there.
- Luau scripts enabled. By default `vise.ini` has `enable_luau_watch = true`.
- Tested on game build 1.0.2.1 with VISE 0.9.0.

## Installation

1. Install VISE if you do not have it yet (see Requirements).
2. Extract the ZIP into your VODKA folder (the one with `vodka.exe`), so the script ends up at
   `vodka-win64\scripts\clear-water.luau`. Or copy `scripts\clear-water.luau` there by hand.
3. Start the game through VODKA as usual. If it is already running, VISE loads the script by itself.
4. Check that it loaded. `vodka-win64\vise.log` should contain the line
   `clear-water: loaded 1.0, level 0, key U`.

## Usage

Press **U** to go to the next level: off, farther view, full view, off again. You can press it on land too;
you see the difference once you are under water.

In the **VISE Menu** the script has its own page under **Lua mods > Clear Water**:

| Entry | What it does |
| --- | --- |
| **Level** | Switches to the next level, like the key. |
| **Key** | Click it, then press the new key (A-Z, 0-9, F1-F12). `Esc` cancels. The key is kept across restarts. |

In German the page is called **Klares Wasser**.

## Settings

All settings are in the `CONFIG` table at the top of `clear-water.luau`. Save the file and VISE reloads it.

| Setting | Default | What it does |
| --- | --- | --- |
| `key` | `"U"` | Key for the next level. Changing it here replaces a key chosen in the menu. |
| `start_level` | `0` | Level when the script loads: `0` off, `1` farther view, `2` full view |
| `language` | `"auto"` | `"auto"` follows the game, `"en"` or `"de"` fixes it |
| `notice_x` / `notice_y` | `0.5` / `0.09` | Where the message appears, as a share of the screen |
| `notice_size` | `26` | Text size of the message on a 1080-line screen. It grows with your resolution. |
| `visibility` | `2.5` / `10` | How many times farther you see than in the game, per level |
| `brightness` | `1.5` | How bright the water's haze is, per level (`1` = as in the game) |

## Known limitations

- A clearer view also shows more depth and more animals. Use *farther view* if *full view* is too much.
- Works by day and in the evening. Pools and submarines have not been tested specifically.
- Another mod that changes the same water values can conflict with this one.

## Uninstall

Switch it off with `U` or come up from the water, then delete `scripts\clear-water.luau` from your VODKA
folder. `Clear-Water-README.md`, `Clear-Water-cover.png` and `Clear-Water-LICENSE.txt` can be deleted too.

## Troubleshooting

- **Nothing happens when you press U:** look in `vise.log` for lines starting with `clear-water:`. If there
  are none, the script is in the wrong folder or Luau scripts are disabled.
- **A line with `clear-water: off, ...`:** the script stopped because of an error, often a VISE that is too
  old. Update VISE, and report the line if it stays.

## License

MIT, see [LICENSE](LICENSE).

## Credits

Built on [VISE](https://github.com/letilav0/VISE) (scripting engine, SDK and timecycle overrides) and
[VODKA](https://github.com/skuza-oss/vodka).
