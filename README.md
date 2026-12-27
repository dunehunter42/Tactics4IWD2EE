# Tactics4IWD2EE

Optional tactical challenges, smarter enemy AI, and fixes for **Icewind Dale II: Enhanced Edition (IWD2EE)**.

## Features

- Improved encounters, selectable individually.
- Tougher generic enemies, enhanced creature abilities, and better martial equipment.
- Improved combat and spellcasting scripts, caster pre-buffs, and martial potion use.
- Five optional fix categories: combat rules and feats; spells and effects; engine and AI; visuals and combat messages; items and convenience.
- Optional spell revisions, BG2-style Celestial Fury, and difficulty damage modifiers for allied summons.

The optional **Revise save DCs for dispel spells and Steal Effects** component sets Dispel Magic, Remove Magic and Mordenkainen's Disjunction to casting time 5. For Dispel Magic and Remove Magic, the old fixed +5 save DC bonus is replaced by +1 per 5 caster levels beyond level 5, up to +5 at level 30. Enemy-only instant Remove Magic instead gains one-fifth of caster level (rounded down), without that cap. Steal Effects has a fixed +2 save DC bonus instead of +5. Other DC bonuses remain unchanged.

**Use PnP bonus stacking for buffs** applies only the highest bonus of each type to each stat. Bless, Aid, Emotion: Hope and Righteous Wrath of the Faithful use Morale. Chant, Prayer and Recitation use a separate Luck bonus type that does not change the game's Luck stat. Morale and Luck can stack with each other.

## Requirements

Install IWD2EE first. Tactics requires **IWD2EE Core**; the creature, equipment, and encounter enhancements also require **Creature Revisions**. The installer checks component dependencies.

## Installation

1. Download this repository using **Code → Download ZIP**, then extract it.
2. Copy `Tactics4IWD2EE`, `Setup-Tactics4IWD2EE.tp2`, `setup-Tactics4IWD2EE.exe`, and `Install-Tactics.cmd` into your game directory, beside `chitin.key`.
3. Close the game before installing or updating.
4. Run `setup-Tactics4IWD2EE.exe` for the normal WeiDU installer. Choose which categories to display, then install the components you want.

Alternatively, run **`Install-Tactics.cmd`** for **Install/reinstall all components**, selecting components before installing them together, entering the normal installer, or **Uninstall all components**. Batch selection does not uninstall existing gameplay components while you choose.

Install **Initialize Tactics components** before tactical enhancements. It includes the shared caster-level repair for Ghostform, Unholy Aura and Sseth's Scales, independently of automatic buffing. **Improved Thorasskus encounter** (#50, AR6103) contains his combat scripts, extra Marilith and snake behavior; it does not require **Enhanced creature abilities**. The combat AI, caster buffing, and martial potion components also require **Initialize AI enhancements component**. Other dependencies are checked by the installer. Components run in the supplied menu order.

The former standalone **IWD2EE Patch** is integrated into the five fix categories. **Animations, appearance and combat messages** also includes spell-name corrections formerly provided by component #45. Uninstall the old standalone Patch before using the integrated fixes.

## Updating and uninstalling

Back up your saves. Close the game, run the WeiDU installer, and use its reinstall or uninstall options. Do not manually delete files from `override` or the mod's `backup` directory.

Creatures already generated in a save may retain their old stats, equipment, or script assignments. Test encounter changes from a save made before entering the affected area. Installing the mod does not rewrite existing saves.

## Reporting issues

Open an issue with your IWD2EE version, selected Tactics components, `WeiDU.log`, and steps to reproduce the problem. For installation errors, include `SETUP-TACTICS4IWD2EE.DEBUG`.

Version: **v0.60-fix-categories**. This is an actively developed mod; component availability and compatibility depend on your installed IWD2EE resources.

## Source layout

Caster preparation is grouped by character/script under `components/preparation/scripts/`; shared injection and registration code is under `components/preparation/shared/`. Martial potion and healing scripts are under `components/potions/`, with item and spell resources in `resources/items/` and `resources/spells/`. This organization does not change component IDs or gameplay.

Encounter entry points and area-specific implementation are grouped together under `components/encounters/arXXXX/`. Separate encounters in one area keep separate entry files and independent installation choices. `minor.tpa` dispatches minor encounters; `shared/` contains common infrastructure.

Foundation helpers live in `components/foundation/`. Coordinator runtime lives in `components/coordinator/`; generic preparation patches stay with preparation, and encounter-specific additions stay with their areas. There are no separate root-level `foundation` or `caster_additions` directories.
