# Tactics4IWD2EE（v0.39）

适用于已安装 IWD2EE Core 和 Creature Revisions 的《冰风谷 2》。本模组为指定敌人补充战前、战时加持，并为武斗类敌人增加药水效果和部分战斗脚本修复。它按具体生物和脚本处理，避免重复施放 IWD2EE 已有的加持。

## 安装

把 `setup-Tactics4IWD2EE.exe`、`setup-Tactics4IWD2EE.tp2` 和 `Tactics4IWD2EE` 文件夹一起放到游戏根目录，运行安装器。Tactics 有三个功能组件，安装器按 WeiDU 默认方式逐项询问。

0. 施法者预加持（WeiDU #0）。需要 IWD2EE Core（组件 1000）和 Creature Revisions（组件 5）。
1. 武斗类敌人的药水加持、回血药与战斗脚本（Martial potion buffs, healing and combat scripts，WeiDU #1）。为指定 Boss 加入一次性药水效果和脚本引用；给非不死生物 Boss 按等级分配三瓶回血药及喝药逻辑，生命低于 75% 时使用。安装 `00POTN04/05/07.ITM`。
2. 现有 CRE 修复与增强（Enhance/Fix existing creatures，WeiDU #2）。为指定的非施法者补足 Save feats，并在新增专长时同步提高对应基础豁免值；为 Tilzen Ghaun（`63TILZEN`）加入 Improved Initiative 专长及其两条效果，也为其他已具备该专长但缺少效果的敌人补齐效果。目标见 `Improved Initiative CRE 审计.md`。组件 #2 还使用用户提供的完整逻辑重编 Madae 的 `63MADAEC.BCS` 与 Isair 的 `63ISAIRC.BCS`，并扩展 M’darfein 的 `62MDARFC.BCS` 以加入一次性 Time Stop；同时定义防护状态 201，供现有驱散脚本识别。可不安装组件 #0 单独安装。

组件 #2 的状态 201 目前只标记这些防护：Minor Globe（`SPWI406`、`SPPR429`）、Globe（`SPWI608`）、Death Ward（`SPPR424`）、Chaotic Commands（`SPPR508`）、Free Action／Freedom of Movement（`SPPR403`）、Mind Blank（`SPWI804`）、Divine Shell（`SPPR609`）、Spell Resistance（`SPPR519`）、Spell Turning（`USWI763`）、Spell Trap（`USWI856`）、Elemental Barrier（`SPWI712`）、Aegis（`SPWI909`）和 Elemental Absorption（`USPR958`）。标记复制相应防护效果的持续时间和可驱散属性。Spell Turning 与 Spell Trap 由 IWD2EE 的 `EXSPLDEF` 管理，耗尽时会按来源移除效果；其新增 201 标记的实际耗尽行为仍需游戏内测试。

Stoneskin 和 Iron Skins 不设置 201，因为复制的计时效果会在防护层数耗尽后残留。四个现有驱散脚本（`00GLBE`、`00SGLB`、`63GLABPC`、`63GLABRC`）同时检查状态 201 或实时 `STONESKINS > 0`；后者涵盖这两种皮肤，Stoneskin 已通过耗尽实测。Mirror Image 不在此名单，可由 Dispel Illusion／True Seeing 处理。

通过 `WeiDU.log` 确认安装结果。从 v0.38 升级时组件编号不变，直接运行 v0.39 安装器并按需重装组件；不要手动删除 Override 中的资源。建议从尚未进入的区域测试，存档中已生成的生物可能保留旧脚本状态。

## 实现范围

- 施法者：按角色及原脚本的已有法术，加入奥术、神术或自然的低、中、高档加持。战前与战时各有独立的 `LOCALS` 计时器；Narinian 使用独立脚本，避免改动共享的 `USHDRBLU`。
- 武斗类敌人：按等级和职业使用一次性药水效果；第二组件负责战前药水加持、非不死生物 Boss 的回血药与战斗脚本；第三组件负责 Save feats 与对应基础豁免值。具体目标见 `非施法者药水脚本与物品栏审计.md`。
- Tilzen 的 `00POTN07` 治疗分支在低于 75% 生命值、非隐形且治疗计时器结束时触发；同时按 `US_Cast`/`AURACLEANSING` 判断可行动时机，避免前一技能尚在执行时反复尝试喝药。
- 安装器使用 WeiDU 备份和回退；部分区域与脚本槽改动会先检查审计过的原值，不匹配则中止安装。

## 当前限制

这是针对当前 IWD2EE 资源编排的 alpha 版。游戏内仍需逐遭遇验证触发时机、施法顺序和存档兼容性。具体目标和法术以 `Tactics4IWD2EE/baf`、`martial`、`martial_fixed` 及安装脚本为准。

## 奥术、神术、自然、游侠、圣武士与吟游诗人加持目标

下表是模组新增加持的目标；原版/IWD2EE 战斗脚本已有的动作保留。`WIZARD_STRENGTH` 为 `SPWI214`（Ox's Fortitude），`WIZARD_PROTECTION_FROM_NORMAL_MISSILES` 是 Protection From Arrows，`WIZARD_IMPROVED_HASTE`（SPWI623）是 Mass Haste。战时 Minor Globe 和 Globe 都排在该加持分支的最后。

| 档位 | 战前目标 | 战时目标 |
|---|---|---|
| Arcane low | Mage Armor；Shield | Mirror Image |
| Arcane medium | Arcane low + Protection From Arrows | Arcane low + Stoneskin；Improved Invisibility；Haste；Minor Globe of Invulnerability |
| Arcane high | Arcane medium + Mind Blank | Arcane medium 中的 Haste → Mass Haste、Minor Globe → Globe of Invulnerability；另加 Seven Eyes |
| Bard low（吟游诗人 <7） | Mage Armor；Blur | Mirror Image |
| Bard medium（吟游诗人 7–14） | Bard low | Bard low + Emotion: Hope；Haste |
| Bard high（吟游诗人 ≥15） | Bard medium | Bard medium 中的 Haste → Mass Haste |
| Divine low | Protection from Evil；Ox's Fortitude | Aid |
| Divine medium | Divine low + Death Ward；Iron Skins | Divine low + Chaotic Commands；Free Action |
| Divine high | Divine medium + Mind Blank | Divine medium + Divine Shell；Unholy Aura (`USPR853`) |
| Nature low（德鲁伊 ≥3） | Ox's Fortitude；Cat's Grace | Barkskin |
| Nature medium（德鲁伊 ≥7） | Nature low + Death Ward | Nature low + Stoneskin；Storm Shell；Freedom of Movement |
| Nature high（德鲁伊 ≥15） | Nature medium | Nature medium |
| Ranger low（总等级 <7） | Ox's Fortitude；Cat's Grace | Barkskin |
| Ranger medium（总等级 7–12） | Ranger low | Ranger low + Flame Shots (`USPR354`)；Haste |
| Ranger high（总等级 ≥13） | Ranger medium | Ranger medium |
| Paladin low（总等级 <7） | Ox's Fortitude；Eagle's Splendor | Draw Upon Holy Might |
| Paladin medium（总等级 7–12） | Paladin low | Paladin low + Divine Shield (`USPR151`)；Holy Power |
| Paladin high（总等级 ≥13） | Paladin medium | Paladin medium |

Iyachtu Xvim 使用 Arcane high 与 Divine high 的去重并集。
Aegis 只加入 M’darfein、Iyachtu Xvim、Isair、Madae、Tyrannar Brutai Mar 的加持分支；其他施法者不由本模组新增 Aegis。原脚本已有但不在新档位中的动作仍保留。

## 逐施法者加持审计

下表保留人物、CRE、区域与实际脚本对应关系。L/M/H 分别指上方低/中/高档的**模组目标**；战前档位按实际 CRE 职业等级筛选，共用脚本照顾其所有目标，4 级及以下 Ranger／Paladin 杂兵不新增加持。只有一条战前区块的专用脚本省去等级判断；`40RANGRC` 因与低级杂兵共用脚本而保留 `>7` 限制。原版/IWD2EE 已有动作保留。各分支见 [Caster buff branch audit.md](Caster%20buff%20branch%20audit.md)。

| 施法者 / CRE | 注入 BAF → BCS | 战前加持档位 | 战时加持档位 |
|---|---|---|---|
| Phaen (`11PHAEN`, AR1106) | `Tactics4IWD2EE/baf/11phaen0.baf` → `11PHAEN0.BCS` | Arcane L：Mage Armor、Shield | L：Mirror Image |
| Phaen (`12PHAEN`, AR1200) | `Tactics4IWD2EE/baf/12phaen0.baf` → `12PHAEN0.BCS` | Arcane L：Mage Armor、Shield | L：Mirror Image |
| Caballus (`12CABALL`, AR1200) | `Tactics4IWD2EE/baf/12cabal0.baf` → `12CABAL0.BCS` | Arcane L：Mage Armor、Shield | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| Fallen Bladesinger (`62SPBLD`, AR6200；12 个实例) | `Tactics4IWD2EE/bard/62spbld.baf` → 原 `USBLADES.BCS` | Bard H：Mage Armor、Blur（2400） | Bard H：Mirror Image、Emotion: Hope、Mass Haste；原有 Cat’s Grace、Ghost Armor、Spirit Armor、Blink 保留 |
| Xuki (`21XUKI`, AR2102) | 不注入（对话/特殊脚本） | —（不修改） | —（不修改） |
| Xuki / 精灵法师 (`21XUKI` / `21ELFMGE`, AR2102) | `Tactics4IWD2EE/baf/21elfmg0.baf` → `21ELFMG0.BCS` | Xuki（法师 7）Arcane M：Mage Armor、Shield、Protection From Arrows；`21ELFMGE`（法师 5）Arcane L：Mage Armor、Shield | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| Kristian Deylore (`20KRIS`, AR2100) | `Tactics4IWD2EE/baf/21krisc.baf` → 原 `21KRISC.BCS`（Combat 槽） | Paladin M：Ox's Fortitude、Eagle's Splendor | Paladin M：Draw Upon Holy Might、Divine Shield、Holy Power |
| 兽人巫医 (`30ORCWD` / `31ORCWD2`) | `Tactics4IWD2EE/baf/30wchdr0.baf` → `30WCHDR0.BCS` | Arcane L：Mage Armor、Shield | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| 兽人萨满 (`20ORCSHM` / `20ORCSHV`) | `Tactics4IWD2EE/baf/20orcsh1.baf` → `20ORCSH1.BCS` | Divine L：Protection From Evil、Ox’s Fortitude | L：Aid；M + Chaotic Commands、Free Action；H + Divine Shell、Unholy Aura |
| Trugnuuk (`30ORCTRU`) | `Tactics4IWD2EE/baf/30trugn0.baf` → `30TRUGN0.BCS` | Divine M：Protection From Evil、Ox’s Fortitude、Death Ward、Iron Skins | L：Aid；M + Chaotic Commands、Free Action；H + Divine Shell、Unholy Aura |
| 兽人萨满 (`30ORCSH1` / `31ORCSH2`) | `Tactics4IWD2EE/baf/31orcsh0.baf` → `31ORCSH0.BCS` | Divine L：Protection From Evil、Ox’s Fortitude | L：Aid；M + Chaotic Commands、Free Action；H + Divine Shell、Unholy Aura |
| 冰神殿牧师 (`41CLERIF` / `41CLERIM`) | `Tactics4IWD2EE/baf/41cleric.baf` → `41CLERIC.BCS` | Divine M：Protection From Evil、Ox’s Fortitude、Death Ward、Iron Skins | L：Aid；M + Chaotic Commands、Free Action；H + Divine Shell、Unholy Aura |
| Lysara (`41LYSARA`) | `Tactics4IWD2EE/baf/41lysara.baf` → `41LYSARA.BCS` | Divine M：Protection From Evil、Ox’s Fortitude、Death Ward、Iron Skins | L：Aid；M + Chaotic Commands、Free Action；H + Divine Shell、Unholy Aura |
| Cathin (`41CATHIN`, AR4101) | `Tactics4IWD2EE/baf/41cathin.baf` → `41CATHIN.BCS` | Divine L：Protection From Evil、Ox’s Fortitude | L：Aid；M + Chaotic Commands、Free Action；H + Divine Shell、Unholy Aura |
| Odea Winterthaw (`40ODEA`, AR4000) | `Tactics4IWD2EE/nature/40odea.baf` → `40ODEA.BCS`（原 Special 1 槽） | Ox's Fortitude；Cat's Grace；Death Ward（Nature medium） | 无新增；原脚本已有 Barkskin、Stoneskin、Storm Shell、Freedom of Movement，Stoneskin 保持战时施放 |
| Illium Ar'Ghrenoir (`40ILIUM`, AR4000) | `Tactics4IWD2EE/baf/40illium.baf` → `40ILLIUM.BCS`（原 Race 槽） | Ranger M：Ox's Fortitude、Cat's Grace | 原 >10 准备分支加入 Flame Shots、Haste；原有 Barkskin 保留 |
| Aurilite Ranger Commander (`40RANGRC`, AR4000) | `Tactics4IWD2EE/baf/40rangrc.baf` → 原 `40RANGRC.BCS`（Race 槽） | Ranger M：Ox's Fortitude、Cat's Grace（游侠 >7） | 原 >7、>16 准备分支加入 Flame Shots、Haste；原有 Barkskin 保留 |
| Rengar / Black Ice Knight (`41RENGAR`, AR4100 / `USBIKNIG`, AR4101、AR4102) | `Tactics4IWD2EE/baf/41rengar.baf` → `41RENGAR.BCS` | Paladin M：Ox's Fortitude、Eagle's Splendor | Paladin M：Divine Shield、Holy Power；原脚本已有 Draw Upon Holy Might |
| Slayer Knight of Xvim（`62SKXVM` 等 13 个 CRE；AR6300–6305、AR6501–6502、AR6600、AR6702–6703） | `Tactics4IWD2EE/baf/USSKXVIM.baf` → 共用 `USSKXVIM.BCS`（CRE Special 3 槽） | Paladin H：Ox's Fortitude、Eagle's Splendor | 原 >16、>19、>29 准备分支各加 Divine Shield；原有 Draw Upon Holy Might、Holy Power 保留 |
| 地精术士 (`30GOBSOR` / `31GOBSOR` / `31GOBSO2`) | `Tactics4IWD2EE/baf/31gobsr0.baf` → `31GOBSR0.BCS` | Arcane L：Mage Armor、Shield | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| 冰神殿死灵法师 (`41NECROM`) | `Tactics4IWD2EE/baf/41necrom.baf` → `41NECROM.BCS` | Arcane M：Mage Armor、Shield、Protection From Arrows | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| Sherincal (`41SHERI` / `41SHERI2`) | `Tactics4IWD2EE/baf/41sherin.baf` → `41SHERIN.BCS` | `41SHERI`（法师 6）Arcane L：Mage Armor、Shield；`41SHERI2`（法师 8）Arcane M：再加 Protection From Arrows | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| Limha (`50LIMHA`, AR5002) | 不注入（对话/特殊脚本） | —（不修改） | —（不修改） |
| Limha (`50LIMHA2`, AR5001) | `Tactics4IWD2EE/baf/50limha1.baf` → `50LIMHA1.BCS` | Arcane H：Mage Armor、Shield、Protection From Arrows、Mind Blank | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| Harshom (`51HARSHO`) | `Tactics4IWD2EE/baf/51harsh0.baf` → `51HARSH0.BCS` | Arcane H：Mage Armor、Shield、Protection From Arrows、Mind Blank | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| 卓尔法师奴仆 (`53DRWITH`) | `Tactics4IWD2EE/baf/53drwitc.baf` → `53DRWITC.BCS` | Arcane M：Mage Armor、Shield、Protection From Arrows | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| Sorcere 学徒 (`53SORAPP`) | `Tactics4IWD2EE/baf/53sorapc.baf` → `53SORAPC.BCS` | Arcane M：Mage Armor、Shield、Protection From Arrows | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| Imphraili (`53IMPHRA`) | `Tactics4IWD2EE/baf/53imphrc.baf` → `53IMPHRC.BCS` | Arcane H：Mage Armor、Shield、Protection From Arrows、Mind Blank | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| Majrash (`53MAJRAS`) | `Tactics4IWD2EE/baf/53majrac.baf` → `53MAJRAC.BCS` | Arcane H：Mage Armor、Shield、Protection From Arrows、Mind Blank | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| Malavon (`53MALAVO`) | `Tactics4IWD2EE/baf/53malavc.baf` → `53MALAVC.BCS` | Arcane H：Mage Armor、Shield、Protection From Arrows、Mind Blank | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| Mirabel (`53MIRABE`) | `Tactics4IWD2EE/baf/53mirabc.baf` → `53MIRABC.BCS` | Arcane H：Mage Armor、Shield、Protection From Arrows、Mind Blank | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| Pureblood sorcerer (`60PBSORC`) | `Tactics4IWD2EE/baf/60pbsorc.baf` → `60PBSORC.BCS` | Arcane M：Mage Armor、Shield、Protection From Arrows | L：Mirror Image；M + Stoneskin、Improved Invisibility、Minor Globe；Haste / Improved Haste 沿用原有分支；Globe 最后 |
| Yuan-ti sorcerer / Jezrael / halfbreed | `Tactics4IWD2EE/baf/60ytsorc.baf` → `60YTSORC.BCS` | Arcane M：Mage Armor、Shield、Protection From Arrows | L：Mirror Image；M + Stoneskin、Improved Invisibility、Minor Globe；Haste / Improved Haste 沿用原有分支；Globe 最后 |
| 高阶 Yuan-ti sorcerer (`61RYHSOR` / `61YHSORC`) | `Tactics4IWD2EE/baf/61yhsorc.baf` → `61YHSORC.BCS` | Arcane M：Mage Armor、Shield、Protection From Arrows | L：Mirror Image；M + Stoneskin、Improved Invisibility、Minor Globe；Haste / Improved Haste 沿用原有分支；Globe 最后 |
| M’darfein (`62MDARF`, AR6200) | 组件 #0：`Tactics4IWD2EE/baf/62mdarfc.baf` → `62MDARFC.BCS`；组件 #2：`cre_fixes/scripts/62mdarf_time_stop.baf` → 同一 BCS | Arcane H：Mage Armor、Shield、Protection From Arrows、Mind Blank | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes + Aegis；Globe 最后 |
| Red Wizards (`62REDWI3` / `62REDWIN`) | `Tactics4IWD2EE/baf/62redw3c.baf` → `62REDW3C.BCS` | Arcane M：Mage Armor、Shield、Protection From Arrows | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；Globe 最后 |
| Saablic Tan (`62SAABL2`) | `Tactics4IWD2EE/baf/62saab2c.baf` → `62SAAB2C.BCS` | Arcane H：Mage Armor、Shield、Protection From Arrows、Mind Blank | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| Buvai de’Naly (`63BUVAI`) | `Tactics4IWD2EE/baf/63buvaic.baf` → `63BUVAIC.BCS` | Arcane H：Mage Armor、Shield、Protection From Arrows、Mind Blank | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| Isair（第一/二阶段：`63ISAIR` / `63ISAIR2`） | `Tactics4IWD2EE/baf/63isairc.baf` → `63ISAIRC.BCS` | Arcane H：Mage Armor、Shield、Protection From Arrows、Mind Blank | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes + Aegis；Globe 最后 |
| Mourn (`63MOURN`) | `Tactics4IWD2EE/baf/63mournc.baf` → `63MOURNC.BCS` | Arcane H：Mage Armor、Shield、Protection From Arrows、Mind Blank | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| Vese Nejj (`63VESE`) | `Tactics4IWD2EE/baf/63vesec.baf` → `63VESEC.BCS` | Arcane H：Mage Armor、Shield、Protection From Arrows、Mind Blank | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| Iyachtu Xvim (`65IYTXM`) | `Tactics4IWD2EE/baf/65iyachc.baf` → `65IYACHC.BCS` | Arcane H + Divine H（按上表去重） | Arcane H + Divine H（按上表去重）+ Aegis；Globe 最后 |
| Hiepherus (`60HIEPHE`) | `Tactics4IWD2EE/baf/60hiephc.baf` → `60HIEPHC.BCS` | Divine H：Protection From Evil、Ox’s Fortitude、Death Ward、Iron Skins、Mind Blank | L：Aid；M + Chaotic Commands、Free Action；H + Divine Shell、Unholy Aura |
| Yuan-ti priest / halfbreed | `Tactics4IWD2EE/baf/60ytpric.baf` → `60YTPRIC.BCS` | Divine M：Protection From Evil、Ox’s Fortitude、Death Ward、Iron Skins | L：Aid；M + Chaotic Commands、Free Action |
| 高阶 Yuan-ti priest | `Tactics4IWD2EE/baf/61yhprie.baf` → `61YHPRIE.BCS` | Divine M：Protection From Evil、Ox’s Fortitude、Death Ward、Iron Skins | L：Aid；M + Chaotic Commands、Free Action |
| Madae（第一/二阶段：`63MADAE` / `63MADAE2`） | `Tactics4IWD2EE/baf/63madaec.baf` → `63MADAEC.BCS` | Divine H：Protection From Evil、Ox’s Fortitude、Death Ward、Iron Skins、Mind Blank | L：Aid；M + Chaotic Commands、Free Action；H + Divine Shell、Unholy Aura + Aegis |
| Zilvar (`63ZILVAR`) | `Tactics4IWD2EE/baf/63zilvac.baf` → `63ZILVAC.BCS` | Divine H：Protection From Evil、Ox’s Fortitude、Death Ward、Iron Skins、Mind Blank | L：Aid；M + Chaotic Commands、Free Action；H + Divine Shell、Unholy Aura |
| Tyrannar Brutai Mar (`65BRUTAI`) | `Tactics4IWD2EE/baf/65brutac.baf` → `65BRUTAC.BCS` | Divine H：Protection From Evil、Ox’s Fortitude、Death Ward、Iron Skins、Mind Blank | L：Aid；M + Chaotic Commands、Free Action；H + Divine Shell、Unholy Aura + Aegis |
| Narinian (`63SERAK`, AR6305) | `Tactics4IWD2EE/baf/i2tpsera.baf` → `I2TPSERA.BCS` | Arcane M：Mage Armor、Shield、Protection From Arrows | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| Oria / Oria's Essence (`41ORIA` / `41ORIAES`, AR4102) | `41BORIA` | Oria（法师 9）Arcane M：Mage Armor、Shield、Protection From Arrows；Oria's Essence（法师 5）Arcane L：Mage Armor、Shield | Arcane M：Mirror Image、Stoneskin、Improved Invisibility、Haste、Minor Globe（最后）；Divine L：Aid；其他等级各自分档 |
| Atalaclys (`60ATALA`, Holy Avenger；剧情生成，ARE 编号待核) | `60ATALA` | Arcane H：Mage Armor、Shield、Protection From Arrows、Mind Blank | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| Cedra (`60CEDRA`, AR6001) | `60CEDRAC` | Arcane H：Mage Armor、Shield、Protection From Arrows、Mind Blank | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| The Guardian (`60GUARDI`, AR6050) | `60GUARDC` | Arcane M：Mage Armor、Shield、Protection From Arrows | Stoneskin、Improved Invisibility；高阶分支以 Mass Haste 替换 Haste。不加 Mirror Image、Minor Globe、Globe、Seven Eyes |
| Inhein-Who-Was-Taken (`60INHEIN`, Holy Avenger；剧情生成，ARE 编号待核) | `60INHEIN` | Divine H：Protection From Evil、Ox’s Fortitude、Death Ward、Iron Skins、Mind Blank | L：Aid；M + Chaotic Commands、Free Action；H + Divine Shell、Unholy Aura |
| Izbelah (`61IZBEL2 / 61IZBELA`, AR6100 / AR6104) | `61IZBEL2` / `61IZBELA` | Arcane H：Mage Armor、Shield、Protection From Arrows、Mind Blank | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| Thorasskus (`61THORAS`, AR6103) | `61THORAS` | Divine H：Protection From Evil、Ox’s Fortitude、Death Ward、Iron Skins、Mind Blank | L：Aid；M + Chaotic Commands、Free Action；H + Divine Shell、Unholy Aura |
| Kratuuk (`62KRATU`, AR6200) | `62KRATUC` | Divine H：Protection From Evil、Ox’s Fortitude、Death Ward、Iron Skins、Mind Blank | L：Aid；M + Chaotic Commands、Free Action；H + Divine Shell、Unholy Aura |
| Ruinlord Mayzom Col (`65RUCOL`, AR6502) | `65MAYZOC` → `65RLORDC` | Divine H：Protection From Evil、Ox’s Fortitude、Death Ward、Iron Skins、Mind Blank | L：Aid；M + Chaotic Commands、Free Action；H + Divine Shell、Unholy Aura（Mayzom H，其他 Ruinlord M） |
| Ruinlord (`65RUCOL2/3/4/6/7`, AR6501 / AR6503) | `65RLORDC` | Divine M：Protection From Evil、Ox’s Fortitude、Death Ward、Iron Skins | L：Aid；M + Chaotic Commands、Free Action；H + Divine Shell、Unholy Aura（Mayzom H，其他 Ruinlord M） |
| Ruinlord (`65ORRUIN`, AR6302 / AR6501 / AR6502) | AR6302：`63RUINLC` + `65CLERPB`；AR6501：`62NORSHC` + Special 1 `65CLERPB`；AR6502：`65NORSHC` + `65CLERPB` | Divine M：Protection From Evil、Ox’s Fortitude、Death Ward、Iron Skins | L：Aid；M + Chaotic Commands、Free Action；H + Divine Shell、Unholy Aura |
| Hatemaster (`65HTMST`, `65HTMST2/3/4/6/7`, AR6501 / AR6502) | `65HMSTRC` + `65CLERPB`; `65HTMST4` uses `65CLERPB` in Special 1 | Divine M：Protection From Evil、Ox’s Fortitude、Death Ward、Iron Skins | L：Aid；M + Chaotic Commands、Free Action；H + Divine Shell、Unholy Aura |
| Undead Harshom (`66DHARSH`, AR6503) | `USDHARSH` | Arcane H：Mage Armor、Shield、Protection From Arrows、Mind Blank | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| Nalakora (`67NALAK`, AR6703) | `USNALAK` | Arcane H：Mage Armor、Shield、Protection From Arrows、Mind Blank | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |
| Vyxein (`66VYXEIN`, AR6603) | `USVYXEIN` | Arcane H：Mage Armor、Shield、Protection From Arrows、Mind Blank | L：Mirror Image；M + Stoneskin、Improved Invisibility、Haste、Minor Globe；H：Mass Haste 替换 Haste、Globe 替换 Minor Globe，+ Seven Eyes；Globe 最后 |

### 高等级分支核对

旧版逐分支“补入”表已随本轮分类调整失效。当前每个战前与战时分支的等级条件和施法动作已逐条列在 [Caster buff branch audit.md](Caster%20buff%20branch%20audit.md)；其中原脚本已有动作与模组新增动作共同呈现，不能仅凭这一列表认定每条都是新加的。

## Martial low / medium / high 加持目标

四份通用武斗 BAF 按 CRE 总等级分档，但目前没有分配给任何角色，也不单独编译为 BCS；下表是模板规则。实际安装给指定 Boss 的效果见下方逐角色审计。通用模板内一次性加持排在喝回血药判断之前；多数固定档位脚本在看见敌人时触发，Phaen 与 Tilzen 在脚本首次评估时触发。

| 档位 | 等级 | 一次性药水效果 | 职业差异 | 非不死生物的实物回血药 |
|---|---:|---|---|---|
| Martial low | <7 | Oil of Speed；Brine Solution（意志 +4） | 战士系再加反射 +4；武僧、盗贼再加强韧 +4；其他职业两项都加 | `00POTN04` ×3 |
| Martial medium | 7–12 | Martial low + Fish Lubricant（行动自由）；Treant Sap（树皮术）；Blood Nectar（六项属性 +2） | 沿用 low 的职业豁免差异 | `00POTN05` ×3 |
| Martial high | ≥13 | Martial medium + Potion of Heroism；Musk Wine（力量 +6）；Potion of Clarity（心智防护） | 战士、盗贼及其他职业再加 Burning Syrup（先驱散、再加法术抗力）；武僧不加 Burning Syrup | `00POTN07` ×3 |

实物回血药在生命低于 75% 且持有相应物品时使用；高档药在隐形时不喝。Torak 与活着的 Gaernat Sharptooth 各获得三瓶低档 `00POTN04`；不死生物和 Tsol 不配回血药。加持效果是 `ReallyForceSpellRES` 直接施加，不消耗背包中的回血药。

## 逐武斗角色加持审计

下表按当前 BAF 与 TP2 的目标分配列出逐角色新增的 Martial 档位；具体效果以对应 BAF 为准。Torak 的战士低档新增 Oil of Speed、反射 +4、意志 +4；活着的 Gaernat 的盗贼低档新增 Oil of Speed、强韧 +4、意志 +4。下表不计喝回血药与 Save feats。

| 角色（CRE，区域） | 注入 BAF → BCS | 新增 Martial 档位 |
|---|---|---|
| Torak (`20ORCCHF`, AR2001) | `I2PTORAK` → `I2PTORAK` | Martial low |
| Gaernat Sharptooth (`21GAERNT`, AR2100) | `I2PGAERN` → `I2PGAERN` | Martial low |
| BugGut (`31BUGGUT`, AR3101) | `I2PWMED` → `I2PBUGGU` | Martial medium |
| Kaervas’ Death’s Head (`60KAERVA`, Holy Avenger) | `I2PWHIGH` → `I2PKAERV` | Martial high |
| Jaiger (`60JAIGER`, Holy Avenger) | `I2PWHIGH` → `I2PJAIGE` | Martial high |
| Broken Khree (`60KHREE`, Holy Avenger) | `I2PMHIGH` → `I2PKHREE` | Martial high |
| Veddion Kairne (`60KAIRN`, Holy Avenger) | `I2PWHIGH` → `I2PKAIRN` | Martial high |
| Pustule (`67PUSJU`, AR6701) | `I2PWHIGH` → `I2PWHIGH` | Martial high |
| Harcourt Rustblade (`67HARC`, AR6701) | `I2PWHIGH` → `I2PHARC` | Martial high |
| Morvyn (`66MORVYN`, AR6601) | `I2PMHIGH` → `I2PMHIGH` | Martial high |
| Eltob (`66ELTOB`, AR6601) | `I2PMHIGH` → `I2PMHIGH` | Martial high |
| Phaen Xyltin (`63PHAEN`, AR6305) | `I2PPHAE` → `I2PPHAEN` | Martial high |
| Tilzen Ghaun (`63TILZEN`, AR6305) | `I2PTILZE` → `I2PTILZE` | Martial high |
| Puuk (`62PUUK`, AR6200) | `I2PWHIGH` → `62KRORCC` | Martial high |
| Gorg (`62GORG`, AR6200) | `I2PWHIGH` → `62GORGC` | Martial high |
| Pudu (`66PUDU`, AR6603) | `I2PWHIGH` → `USPUDU` | Martial high |
| Undead Gaernat Sharptooth (`66DGAERN`, AR6503) | `I2PRHIGH` → `I2PDGAER` | Martial high |
| Undead Guthma (`66DGUTH`, AR6503) | `I2PWMED` → `I2PDGUTH` | Martial medium |

Drow Assassin (`53DROAS`, AR5300) 只调整专属战斗与回血药逻辑，没有新增这类一次性药水加持。四份通用 Martial BAF 目前未分配，不能算作已安装角色的新增效果。

## Save feats 增补对象

组件 2（WeiDU #2）检查 Great Fortitude（强韧，26）、Lightning Reflexes（反射，35）、Iron Will（意志，34），只补缺少的专长。对应基础豁免值仅在新增专长时加 3。前四名在 [Holy Avenger 遭遇](https://www.gamebanshee.com/icewinddaleii/walkthrough/holyavenger.php)中剧情生成，精确 ARE 编号待核。

| 目标 | 原有三项 | 本次新增 |
|---|---|---|
| Kaervas’ Death’s Head (`60KAERVA`, Holy Avenger) | 无 | 强韧、反射、意志 |
| Jaiger (`60JAIGER`, Holy Avenger) | 无 | 强韧、反射、意志 |
| Broken Khree (`60KHREE`, Holy Avenger) | 反射 | 强韧、意志 |
| Veddion Kairne (`60KAIRN`, Holy Avenger) | 反射 | 强韧、意志 |
| Phaen Xyltin (`63PHAEN`, AR6305) | 无 | 强韧、反射、意志 |
| Tilzen Ghaun (`63TILZEN`, AR6305) | 无 | 强韧、反射、意志 |
| Pustule (`67PUSJU`, AR6701) | 强韧 | 反射、意志 |
| Harcourt Rustblade (`67HARC`, AR6701) | 反射、意志 | 强韧 |
| Morvyn (`66MORVYN`, AR6601) | 反射、意志 | 强韧 |
| Eltob (`66ELTOB`, AR6601) | 无 | 强韧、反射、意志 |
| Puuk (`62PUUK`, AR6200) | 反射 | 强韧、意志 |
| Gorg (`62GORG`, AR6200) | 无 | 强韧、反射、意志 |
| Pudu (`66PUDU`, AR6603) | 强韧、反射、意志 | 无 |
| Undead Gaernat Sharptooth (`66DGAERN`, AR6503) | 意志 | 强韧、反射 |

组件 3 还为 Madae 的四份 CRE（`63MADAE`、`63MADAE2`、`63MADAN`、`63MADAN2`）补上游戏原有的 Spirit of Flame 专长；已有该专长时不重复修改。
