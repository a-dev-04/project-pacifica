# Project: Pacifica

**Project: Pacifica** is a SNES ROM hack for **Donkey Kong Country 3: Dixie Kong's Double Trouble!** that restores and ports **World 9: Pacifica** (originally exclusive to the Game Boy Advance version) back to the Super Nintendo — **100% built from vanilla SNES level tilesets, graphics, sprites, and sound effects**, with a custom 2-layer overworld submap featuring an animated HDMA lake and waterfall.

> **Status: Alpha Release**  
> All 6 main levels, 12 bonus barrels, Koin DK Coins, Barbos's Barrier, Swanky's Sideshow, Wrinkly's Save Cave, and full progression are playable on hardware and accurate SNES emulators.

---

## What Is Included in World 9: Pacifica

- **Custom Overworld Map (World 9)**: Entered from the northwest lake of the Northern Kremisphere (via a blended coastal trail and cliffside ladder), with custom Mode 1 BG1 land + silky HDMA BG2 lake water + 8-frame animated waterfall.
- **6 GBA-Accurate Pacifica Levels + 12 Bonus Stages**:
  1. **Dingy Drain-Pipe** (3-tier dynamic draining/rising water + 2 bonus rooms)
  2. **Stormy Seas** (stormy nocturnal pier aesthetic, wind/rain feel + 2 bonus rooms)
  3. **Sunken Spruce** (flooded giant hollow tree trunks + 2 bonus rooms)
  4. **Cliffside Blast** (vertical mountain ascent + barrel cannons + 2 bonus rooms)
  5. **Ripcurl Reef** (coral reef currents & swaying underwater foliage + 2 bonus rooms)
  6. **Surf's Up** (water-ski / Toboggan surfing over low water splashes + 2 bonus rooms)
- **Boss & NPCs**: **Barbos's Barrier**, **Swanky's Sideshow**, **Barnacle's Cabin**, and **Wrinkly's Save Cave**.
- **Isolated SRAM Progress**: Stored in a dedicated unused WRAM/SRAM block so vanilla world completion percentages remain intact while still granting upright flagpoles upon collecting all 2 Bonus Coins in each Pacifica stage.
- **Rebalanced Progression Goals**:
  - **98 Total Bonus Coins** (85 vanilla + 13 in Pacifica): **Boomer's Bomb Shelter** now charges **18 / 18 / 18 / 18 / 26** Bonus Coins to unlock Krematoa's levels.
  - **47 Total DK Coins** (41 vanilla + 6 in Pacifica): **Funky's Gyrocopter** now requires **47 DK Coins**.
  - **Kaos Kore Cliff Gate**: Opening the cliff to **Kaos Kore (World 7)** now requires defeating both **Razor Ridge's boss** and **Pacifica's boss (Barbos's Barrier)**, then sailing the **Turbo Ski** into the water bay directly in front of the Kaos Kore cliff to trigger the explosion.

---

## Required Base ROM & Legal Notice

This repository contains **zero copyrighted Nintendo or Rareware assets**:
- **No** SNES or GBA ROMs are included.
- **No** disassembled game source code or extracted vanilla graphics/audio are distributed.
- Even the 12 blended Main Map trail/ladder tiles (`Pacifica_MainMapPath.bin`) are generated locally on-the-fly from **your own legal SNES ROM** during the build process and cleaned up afterward.

You must provide your own legal, unheadered copy of the base ROM matching these exact details:

| Field | Value |
|---|---|
| **Title** | *Donkey Kong Country 3: Dixie Kong's Double Trouble! (USA)* |
| **Revision / Version** | **v1.0** (`ROM Version Byte $FFDB = 0x00`, North America `$FFD9 = 0x01`) |
| **Format & Size** | Unheadered `.sfc`, **4 MB** (`4,194,304` bytes) *(512-byte `.smc` headers are auto-stripped during build)* |
| **MD5** | `120abf304f0c40fe059f6a192ed4f947` |

---

## License & Disclaimer

The original 65816 assembly patches and build scripts created for **Project: Pacifica** in this repository are licensed under the **GNU General Public License v3.0 (GPLv3)** — see [LICENSE](./LICENSE) for the full text.

> **Disclaimer:** **Project: Pacifica** is an unofficial, non-commercial, non-profit fan project and is **not** affiliated with, endorsed by, sponsored by, or associated with Nintendo Co., Ltd. or Rare Ltd. *Donkey Kong Country 3*, all original characters, names, and related trademarks remain the intellectual property of their respective owners. This project does not distribute ROM files or copyrighted game assets and is intended strictly for educational/preservation purposes using your own legally obtained copy of the game.

---

## Requirements

1. **Asar** (v1.81 or newer) — available in your `PATH` (or passed via `ASAR_BIN=/path/to/asar`).
   - Official releases: https://github.com/RPGHacker/asar/releases
2. **Python 3** (v3.8+ standard library only — no `pip` packages required).

---

## How to Build the Patched ROM

### macOS / Linux

```bash
chmod +x build.sh
./build.sh "/path/to/Donkey Kong Country 3 - Dixie Kong's Double Trouble! (USA).sfc"
```

Optional custom output filename (defaults to `Project_Pacifica_Alpha.sfc`):

```bash
./build.sh "/path/to/DKC3_USA.sfc" "DKC3 - Project Pacifica (Alpha).sfc"
```

If `asar` is not in your `PATH`, pass `ASAR_BIN`:

```bash
ASAR_BIN=/path/to/asar ./build.sh "/path/to/DKC3_USA.sfc"
```

### Windows

```bat
build.bat "C:\path\to\Donkey Kong Country 3 - Dixie Kong's Double Trouble! (USA).sfc"
```

Or with a custom output path:

```bat
build.bat "C:\path\to\DKC3_USA.sfc" "DKC3 - Project Pacifica (Alpha).sfc"
```

---

## Quick Test Mode (Unlock All Pacifica Levels)

By default, **Project: Pacifica** boots with Pacifica unlocked on the Main Map and sequential progression starting at **Dingy Drain-Pipe**.  
If you want every Pacifica level unlocked immediately for testing, open `patch/Pacifica.asm` and change line 24:

```asm
!PACIFICA_QUICK_TEST = 1
```

Then re-run `build.sh` / `build.bat`.


Credits: SNES Pacifica world design is based on izzyvicious artwork https://www.reddit.com/r/donkeykong/comments/1hevhx0/pacifica_dkc3_snes_by_izzyvicious/

