# Tactics4IWD2EE Component Guide

WeiDU component IDs run from #0 to #46 in the `v0.61-sequential-components` installation order.

## IWD2EE fixes and improvements

### #0 Combat rules and feat fixes

1. Smite Evil’s positive Charisma modifier now correctly stacks with Fiendslayer’s attack bonus.
2. When a melee kill triggers Cleave, the follow-up search uses the weapon’s reach to find another enemy.
3. Enlarge Creature increases melee weapon reach by 1 for the duration of the size change.
4. Unarmed attacks receive the same Power Attack damage bonus as one-handed weapons. Eligible two-handed weapons receive double that bonus.
5. When multiple effects set spell resistance to different values, the highest value takes precedence. Additive effects still modify spell resistance normally.
6. Melee attacks against helpless targets can score critical hits. The game uses the weapon’s normal critical threat and damage rules.

### #1 Spell and effect fixes

1. Dispel-targeting scripts can recognize registered protections, including effects such as Protection from Evil that previously went undetected.
2. Corrects the immunities granted by Chaotic Commands and Mind Blank.
3. Makes Ghostform, Spell Trap, and True Seeing dispellable.
4. True Seeing checks every eligible enemy in its area each round.
5. Forcecage removes its invisible barriers when it expires, reopening blocked paths.
6. Corrects the spell resistance checks for Teleport Field and Power Word Kill.
7. A new simulacrum copies its creator’s appearance and quickbar. Changes to the simulacrum’s quickbar persist after saving and reloading. The permanent Contingent Resurrection effect stays with the original caster.

### #2 Engine and AI fixes

1. Fixes scripting bugs, including restoring the spell-specific AI that lets charmed and dominated party members act while under those effects.

### #3 Animations, appearance and combat messages

1. Keeps spell animations such as Aegis attached to floating creatures.
2. Gives True Seeing a BG2-style visual effect and status icon.
3. Adds a BG2-style visual effect when Horrid Wilting is cast.
4. Corrects Subvocal Casting combat feedback.
5. Reports the amount of damage blocked by damage reduction in the combat log.
6. Preserves the character’s paper doll when their class changes at level-up. Toggle this feature in `override/LevelupAnimationLock.ini` and restart the game for the change to take effect.

### #4 Item and convenience tweaks

1. Ctrl-clicking an item drops it on the ground. Potion cases accept the affected oils.
2. Restores Veira’s immunity to direct poison damage.
3. Adds opt-in character scripts for holding position and for temporary bracer, ring, or amulet swaps.
4. Fixes the Dragon’s Eye laboratory checks for D’hey-jazerrion’s Notes and Alchemy skill, and corrects the brewing timer.

## Tactical Challenges

### #5 Initialize Tactics components (required)

1. Installs the shared scripts required by the rest of Tactics.

### #6 Tougher generic enemies

1. Adds Improved Initiative and saving throw feats to eligible enemies and raises elite martial enemies’ saves.
2. Raises Combat Casting to rank 2 for qualifying enemy spellcasters, including certain boss and fighter/mage cases. Also adjusts affected casters’ Concentration, casting speed, and specialization feats.
3. Fills in missing weapon focus and specialization ranks for generic martial enemies based on their equipped weapons and fighter level.

### #7 Enhanced creature abilities

1. Allows selected fiends to see invisible creatures and corrects Marilith dual wielding.
2. Half-dragons, harpies, and infernal harpies take flight on combat contact and land once combat contact ends.
3. Strengthens half-dragon breath attacks.
4. Grants new abilities to qualifying Xvimian Order monks.

### #8 Better equipment for martial enemies

1. Grants elite martial enemies deflection AC and bonuses to all saves. These bonuses scale by chapter, from +0 to +5 on Normal and from +5 to +10 on Heart of Fury.
2. Upgrades weapons for selected generic humanoid martial enemies by chapter. Heart of Fury weapons have two additional enhancement levels. Replacements preserve the original loot.
3. Removes Dexterity caps, armor check penalties, and arcane spell failure from selected enemy armor. Original loot is preserved.

### #9 Improved Xuki

1. Gives Xuki a separate Conjurer spellbook and combat script. His additional prepared spells include Grease, Web, Fireball, Shout, and Remove Magic.
2. Gives Xuki two ranks of Spell Focus in Conjuration and adds Spell Penetration, Combat Casting, Subvocal Casting, and Iron Will.

### #10 Improved Guthma

1. Gives Guthma a suit of Hide Armor +1 in his Chapter 1 encounter.
2. Raises Guthma's Constitution to 21 and gives him one rank each in Toughness and Damage Reduction.

### #11 Improved Sherincal

1. Sherincal aims her opening breath at the farthest visible enemy. Her combat script checks for Death Ward before casting Finger of Death and looks for valid targets for Hold Monster.

### #12 Improved Limha

1. Gives Limha a dedicated combat script that lets her recast Mirror Image after her opening buffs.

### #13 Improved White Dragon encounter

1. Gives both white dragons an additional attack per round and improves their breath weapons, saves, and feats.
2. Lets both white dragons use Pounce and Wing Buffet.
3. The outdoor dragon retreats below half health. If it completes the retreat, it enters the cave at 60% health and wakes the resident dragon early.

### #14 Improved Harshom encounter

1. Gives Harshom an arcane version of Animal Growth that buffs nearby allied animals at the start of combat.
2. Lets the Hosttower mages counterspell.

### #15 Improved Malavon

1. Makes Malavon immune to damage during his neutral phase.
2. Malavon’s Rage knocks targets back on a failed Reflex save, and Malavon’s Corrosive Fog casts faster.

### #16 Improved Elder Brain encounter

1. Gives the Elder Brain two tentacles that can grapple targets on hit and drain Intelligence from held victims.
2. Replaces the duergar thralls around the Elder Brain with three mind golem guards.

### #17 Improved Cedra and her companions

1. Raises Cedra’s marauder’s level and gives him a dedicated combat script.
2. Raises the scout’s Hide and Move Silently skills and gives the scout a dedicated script.

### #18 Improved Holy Avenger encounter

1. Opens the fight with a forced dispel and gives selected enemies better gear and feats.

### #19 Improved Chahopek the Guardian

1. Gives Chahopek more attacks per round and improves his acid breath, saves, and feats.
2. Lets Chahopek use Pounce and Wing Buffet.

### #20 Improved Thorasskus encounter

1. Adds another Marilith to Thorasskus’s encounter.
2. Gives Thorasskus encounter-specific spell logic and changes how his snakes engage the party.

### #21 Improved M'darfein

1. Gives M’darfein a dedicated script that casts Time Stop and sets up Teleport Field before combat.

### #22 Improved Saablic Tan

1. Gives Saablic Tan a dedicated script that casts Time Stop.
2. Lets his two sorcerers counterspell.

### #23 Improved Yxbudur and Pfinik

1. Gives Yxbudur and Pfinik dedicated weapons and combat scripts.
2. Adds red Fire Shield to Pfinik and updates the two fiends’ combat abilities.

### #24 Improved Ruinlord Argos Val

1. Assigns Argos Val a dedicated cleric script so his spell choices and transition to melee can be tuned separately from ordinary Ruinlords.

### #25 Improved Mayzom Col

1. Gives Mayzom Col one prepared Heal and one prepared Unholy Word.
2. His dedicated script prioritizes Heal when he is badly wounded.

### #26 Improved Tyrannar Brutai Mar and the undead champions

1. Gives Brutai Mar upgraded armor and feats and adjusts when he heals.
2. Gives the undead champions separate combat setups.
3. Adds the undead Saablic Tan to the encounter.

### #27 Improved Pudu and Vyxein

1. Gives Pudu and Vyxein separate combat scripts and improves Pudu’s durability and armor.
2. Adjusts the AR6603 monks’ opening positions, introduction, and peaceful departure.

### #28 Improved Nalakora encounter

1. Lets the Thayvian Archmages counterspell.
2. Improves Trsosl Malign’s stats and equips him with a Composite Longbow +5.
3. Revises the half-orc guards’ levels and feats.

### #29 Improved Iyachtu Xvim encounter

1. Revises Xvim’s caster levels, save DCs, weapon, and defenses.
2. Gives Xvim new abilities, including Divine Blast and Divine Shield.
3. Below 60% HP, Xvim teleports and summons four Slayer Knights.
4. Changes Xvim’s minions to include Cornugons and Gelugons.

### #30 Improved final battle

1. Gives Isair and Madae dedicated spellcasting scripts and better feats.
2. Improves their allies' combat behavior and better feats.

### #31 Improved Battle Square

1. Recalculates the Battle Square giants’ base HP by creature template and level.
2. Gives eligible giants Knockdown, upgraded to Improved Knockdown at level 16 or higher.

### #32 Improved minor encounters

1. Gives ordinary Ruinlords their own cleric combat script so they can use level-appropriate divine buffs and spells.
2. Gives the seven drow assassins in AR5300 a dedicated script that places their smoke ability before healing and attack decisions.
3. Gives Mirabel two prepared casts of Remove Magic.
4. Gives Ashra and the Viper’s Fangs, Harcourt and Pustule, Lord Rengar, and Jeszrael dedicated combat scripts.

## AI enhancements

### #33 Initialize AI enhancements component (required)

1. Provides the shared coordinator that applies registered spell and potion preparations, tracks their cooldowns, and initializes supported monster abilities and sorcerer spell uses.

### #34 Improved combat and spellcasting scripts

1. Lets casters aim area spells at clusters of eligible party members. Spells such as Remove Magic check for active protections, and offensive targeting can exclude immune targets.
2. Reorders selected caster scripts by spell priority and adds distance conditions for when enemies advance or retreat.

### #35 Pre-buffing and combat buffing for enemy casters

1. Assigns tiered pre-battle and opening buffs to eligible enemy casters.
2. Gives eligible arcane casters an on-hit Contingency that casts Improved Invisibility.

### #36 Pre-buffing and healing with potions for martial enemies

1. Gives eligible martial enemies opening potions, such as Oil of Speed, and lets them use healing potions when wounded.

## Spell and ability revisions

### #37 Revise save DCs for dispel spells and Steal Effects

1. Sets the casting time of Dispel Magic, Remove Magic, and Mordenkainen’s Disjunction to 5.
2. Dispel Magic and Remove Magic gain +1 save DC per five caster levels beyond level 5, up to +5 at level 30.
3. The enemy-only instant version adds one-fifth of caster level to the DC, rounded down, with no cap.
4. Steal Effects’ fixed save DC bonus drops from +5 to +2.

### #38 Revise casting time and save DC for True Polymorph

1. Sets True Polymorph’s casting time to 5 and removes the spell’s extra Fortitude save DC modifier.

### #39 Cap Lower Resistance's SR reduction

1. Lower Resistance still scales with caster level, but can reduce spell resistance by at most 15 points.

### #40 True Seeing ignores concealment

1. A character with True Seeing bypasses the miss chance caused by concealment.

### #41 Enhance certain enemy only epic spells

1. Doubles the damage of Xvimian Storm per round.
2. Gives Animus Blizzard the same casting time and area radius as Animus Blast.

### #42 Suspend Teleport Field during Time Stop

1. Creatures inside Teleport Field stay in place during Time Stop. The field resumes teleporting them once the spell ends.

### #43 Add ability to cancel metamagic

1. Adds an ability that turns off active metamagic toggles without needing to cast a spell.

### #44 Use PnP bonus stacking for buffs

1. Uses PnP-style bonus types for buffs. Bless, Aid, Emotion: Hope, and Righteous Wrath of the Faithful count as Morale. Chant, Prayer, and Recitation use a separate Luck type. True Strike, high-level Kai, Executioner’s Eyes, and the attack bonus from Moment of Prescience share the Insight type.

## Item tweaks

### #45 BG2 style Celestial Fury

1. BG2-style Celestial Fury forces a Fortitude save on hit or stuns the target for one round. The save DC is 21 for the standard weapon and 32 for the Heart of Fury version.

## Game tweaks

### #46 Apply difficulty damage modifiers to allied summons

1. Allied summons take the same incoming damage multiplier as party members. On Insane, they take double damage.
