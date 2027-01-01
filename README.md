# Tactics4IWD2EE

Optional tactical challenges, smarter enemy AI, and fixes for **Icewind Dale II: Enhanced Edition (IWD2EE)**.

## Features

- Improved encounters, selectable individually.
- Tougher generic enemies, enhanced creature abilities, and better martial equipment.
- Improved combat and spellcasting scripts, caster pre-buffs, and martial potion use.
- Five optional fix categories: combat rules and feats; spells and effects; engine and AI; visuals and combat messages; items and convenience.

## Requirements

Install IWD2EE first. Tactics requires **IWD2EE Core**; the creature, equipment, and encounter enhancements also require **Creature Revisions**. The installer checks component dependencies.

## Installation

1. Download this repository using **Code → Download ZIP**, then extract it.
2. Copy `Tactics4IWD2EE`, `Setup-Tactics4IWD2EE.tp2`, `setup-Tactics4IWD2EE.exe`, and `Install-Tactics.cmd` into your game directory, beside `chitin.key`.
3. Close the game before installing or updating.
4. Run `setup-Tactics4IWD2EE.exe` for the normal WeiDU installer. Choose which categories to display, then install the components you want.

Alternatively, run **`Install-Tactics.cmd`** for **Install/reinstall all components**, selecting components before installing them together, entering the normal installer, or **Uninstall all components**. Batch selection does not uninstall existing gameplay components while you choose.

Install **Initialize Tactics components** before installing tactical enhancements. Install **Initialize AI enhancements component** before selecting combat AI, caster buffing, or martial potion components. WeiDU checks the remaining dependencies and installs components in menu order.

## Updating and uninstalling

**Updating from v0.60 or earlier.** Uninstall Tactics4IWD2EE using the old installer before copying v0.61 into your game directory. Component IDs have changed in v0.61. Reinstall your choices by component name.

Back up your saves. Close the game, run the WeiDU installer, and use its reinstall or uninstall options. Do not manually delete files from `override` or the mod's `backup` directory.

Creatures already generated in a save may retain their old stats, equipment, or script assignments. Test encounter changes from a save made before entering the affected area. Installing the mod does not rewrite existing saves.

## Reporting issues

Open an issue with your IWD2EE version, selected Tactics components, `WeiDU.log`, and steps to reproduce the problem. For installation errors, include `SETUP-TACTICS4IWD2EE.DEBUG`.

Version: **v0.61-sequential-components**. This is an actively developed mod; component availability and compatibility depend on your installed IWD2EE resources.
