# Tactics4IWD2EE（v0.38-alpha）

适用于已安装 IWD2EE Core 和 Creature Revisions 的《冰风谷 2》。本模组为指定敌人补充战前、战时加持，并为武斗类敌人增加药水效果和部分战斗脚本修复。它按具体生物和脚本处理，避免重复施放 IWD2EE 已有的加持。

## 安装

把 `setup-Tactics4IWD2EE.exe`、`setup-Tactics4IWD2EE.tp2` 和 `Tactics4IWD2EE` 文件夹一起放到游戏根目录，运行安装器。三个组件依次为：

1. 施法者预加持。需要 IWD2EE Core（组件 1000）和 Creature Revisions（组件 5）。
2. 武斗类敌人的药水加持、回血药与战斗脚本（Martial potion buffs, healing and combat scripts，WeiDU #1）。为指定 Boss 加入一次性药水效果和脚本引用；给非不死生物 Boss 按等级分配三瓶回血药及喝药逻辑，生命低于 75% 时使用。安装 `00POTN04/05/07.ITM`。
3. 现有 CRE 修复与增强（Enhance/Fix existing creatures，WeiDU #2）。为指定的非施法者补足 Save feats，并在新增专长时同步提高对应基础豁免值。后续 CRE 修复与增强也放在这里。

通过 `WeiDU.log` 确认安装结果。卸载或升级时使用 WeiDU 安装器；先卸载旧版，再安装新版，不要手动删除 Override 中的资源。建议从尚未进入的区域测试，存档中已生成的生物可能保留旧脚本状态。

## 实现范围

- 施法者：按角色及原脚本的已有法术，加入奥术或神术的低、中、高档加持。战前与战时各有独立的 `LOCALS` 计时器；Narinian 使用独立脚本，避免改动共享的 `USHDRBLU`。
- 武斗类敌人：按等级和职业使用一次性药水效果；第二组件负责战前药水加持、非不死生物 Boss 的回血药与战斗脚本；第三组件负责 Save feats 与对应基础豁免值。具体目标见 `非施法者药水脚本与物品栏审计.md`。
- Tilzen 的 `00POTN07` 治疗分支在低于 75% 生命值、非隐形且治疗计时器结束时触发；同时按 `US_Cast`/`AURACLEANSING` 判断可行动时机，避免前一技能尚在执行时反复尝试喝药。
- 安装器使用 WeiDU 备份和回退；部分区域与脚本槽改动会先检查审计过的原值，不匹配则中止安装。

## 当前限制

这是针对当前 IWD2EE 资源编排的 alpha 版。游戏内仍需逐遭遇验证触发时机、施法顺序和存档兼容性。具体目标和法术以 `Tactics4IWD2EE/baf`、`martial`、`martial_fixed` 及安装脚本为准。

## 六档加持目标

下表是设计目标；每个 BCS 实际只加入原脚本尚未提供的法术。`WIZARD_STRENGTH` 为 `SPWI214`（Ox's Fortitude）。

| 档位 | 战前目标 | 战时目标 |
|---|---|---|
| Arcane low | Mage Armor；Protection from Evil；Ox's Fortitude | Shield；Mirror Image |
| Arcane medium | Arcane low + Stoneskin | Shield；Mirror Image；Improved Invisibility；Haste；Minor Globe of Invulnerability |
| Arcane high | Arcane medium + Mind Blank | Shield；Mirror Image；Improved Invisibility；Improved Haste；Globe of Invulnerability；Seven Eyes；Aegis；Fireshield Red / Blue |
| Divine low | Lesser Entropy Shield (`USPR156`)；Protection from Evil；Ox's Fortitude | Armor of Faith；Aid |
| Divine medium | Divine low + Death Ward；Iron Skins | Armor of Faith；Aid；Chaotic Commands；Free Action；Defensive Harmony |
| Divine high | Divine medium + Mind Blank | Divine medium + Divine Shell；Unholy Aura (`USPR853`)；Aegis |

Iyachtu Xvim 使用 Arcane high 与 Divine high 的去重并集。

## 逐施法者加持审计

下表保留原逐目标审计的「实际新增」列，并去掉原先的等级、旧方案和已有加持等辅助列。它记录的是原 v0.16 审计结果；当前版本新增或调整的脚本仍应以当前 BAF 为准，不能把旧表当成最新安装结果。

| 施法者 / CRE | 注入 BAF → BCS | 战前新增 | 战时新增 |
|---|---|---|---|
| Phaen (`11PHAEN`, AR1106) | `Tactics4IWD2EE/baf/11phaen0.baf` → `11PHAEN0.BCS` | Mage Armor；Protection From Evil | Shield |
| Phaen (`12PHAEN`, AR1200) | `Tactics4IWD2EE/baf/12phaen0.baf` → `12PHAEN0.BCS` | Mage Armor；Protection From Evil | Shield |
| Caballus (`12CABALL`, AR1200) | `Tactics4IWD2EE/baf/12cabal0.baf` → `12CABAL0.BCS` | Protection From Evil；Ox's Fortitude (SPWI214) | Shield |
| Xuki (`21XUKI`, AR2102) | 不注入（对话/特殊脚本） | —（不修改） | —（不修改） |
| Xuki / 精灵法师 (`21XUKI` / `21ELFMGE`, AR2102) | `Tactics4IWD2EE/baf/21elfmg0.baf` → `21ELFMG0.BCS` | Protection From Evil；Ox's Fortitude (SPWI214) | Shield |
| 兽人巫医 (`30ORCWD` / `31ORCWD2`) | `Tactics4IWD2EE/baf/30wchdr0.baf` → `30WCHDR0.BCS` | Mage Armor；Protection From Evil | Shield |
| 兽人萨满 (`20ORCSHM` / `20ORCSHV`) | `Tactics4IWD2EE/baf/20orcsh1.baf` → `20ORCSH1.BCS` | Lesser Entropy Shield (USPR156)；Protection From Evil；Ox's Fortitude (SPWI214) | Armor Of Faith；Aid |
| Trugnuuk (`30ORCTRU`) | `Tactics4IWD2EE/baf/30trugn0.baf` → `30TRUGN0.BCS` | Lesser Entropy Shield (USPR156)；Protection From Evil；Ox's Fortitude (SPWI214)；Death Ward；Iron Skins | Armor Of Faith；Aid；Chaotic Commands；Free Action；Defensive Harmony |
| 兽人萨满 (`30ORCSH1` / `31ORCSH2`) | `Tactics4IWD2EE/baf/31orcsh0.baf` → `31ORCSH0.BCS` | Lesser Entropy Shield (USPR156)；Protection From Evil；Ox's Fortitude (SPWI214)；Death Ward；Iron Skins | Armor Of Faith；Aid；Chaotic Commands；Free Action；Defensive Harmony |
| 冰神殿牧师 (`41CLERIF` / `41CLERIM`) | `Tactics4IWD2EE/baf/41cleric.baf` → `41CLERIC.BCS` | Lesser Entropy Shield (USPR156)；Protection From Evil；Ox's Fortitude (SPWI214)；Death Ward；Iron Skins | Aid；Chaotic Commands；Free Action；Defensive Harmony |
| Lysara (`41LYSARA`) | `Tactics4IWD2EE/baf/41lysara.baf` → `41LYSARA.BCS` | Lesser Entropy Shield (USPR156)；Protection From Evil；Ox's Fortitude (SPWI214)；Death Ward；Iron Skins | Armor Of Faith；Aid；Chaotic Commands；Free Action；Defensive Harmony |
| Rengar / Stormsister (`41RENGAR` / `USBIKNIG`) | `Tactics4IWD2EE/baf/41rengar.baf` → `41RENGAR.BCS` | Lesser Entropy Shield (USPR156)；Protection From Evil；Ox's Fortitude (SPWI214)；Death Ward；Iron Skins | Armor Of Faith；Aid；Chaotic Commands；Free Action；Defensive Harmony |
| 地精术士 (`30GOBSOR` / `31GOBSOR` / `31GOBSO2`) | `Tactics4IWD2EE/baf/31gobsr0.baf` → `31GOBSR0.BCS` | Mage Armor；Protection From Evil；Stoneskin；Ox's Fortitude (SPWI214) | Improved Invisibility；Haste；Minor Globe Of Invulnerability |
| 冰神殿死灵法师 (`41NECROM`) | `Tactics4IWD2EE/baf/41necrom.baf` → `41NECROM.BCS` | Mage Armor；Protection From Evil；Stoneskin；Ox's Fortitude (SPWI214) | Improved Invisibility；Haste；Minor Globe Of Invulnerability |
| Sherincal (`41SHERI` / `41SHERI2`) | `Tactics4IWD2EE/baf/41sherin.baf` → `41SHERIN.BCS` | 分支 1：Mage Armor；Protection From Evil；Stoneskin；Ox's Fortitude (SPWI214)<br>分支 2：Mage Armor；Protection From Evil；Ox's Fortitude (SPWI214) | Mirror Image；Improved Invisibility；Haste；Minor Globe Of Invulnerability |
| Limha (`50LIMHA`, AR5002) | 不注入（对话/特殊脚本） | —（不修改） | —（不修改） |
| Limha (`50LIMHA2`, AR5001) | `Tactics4IWD2EE/baf/50limha1.baf` → `50LIMHA1.BCS` | Mage Armor；Protection From Evil；Stoneskin；Ox's Fortitude (SPWI214) | Improved Invisibility；Minor Globe Of Invulnerability |
| Harshom (`51HARSHO`) | `Tactics4IWD2EE/baf/51harsh0.baf` → `51HARSH0.BCS` | Protection From Evil；Stoneskin；Ox's Fortitude (SPWI214) | Improved Invisibility；Haste |
| 卓尔法师奴仆 (`53DRWITH`) | `Tactics4IWD2EE/baf/53drwitc.baf` → `53DRWITC.BCS` | Mage Armor；Protection From Evil；Stoneskin；Ox's Fortitude (SPWI214) | Shield；Improved Invisibility；Haste；Minor Globe Of Invulnerability |
| Sorcere 学徒 (`53SORAPP`) | `Tactics4IWD2EE/baf/53sorapc.baf` → `53SORAPC.BCS` | Mage Armor；Protection From Evil；Stoneskin；Ox's Fortitude (SPWI214) | Shield；Improved Invisibility；Haste；Minor Globe Of Invulnerability |
| Imphraili (`53IMPHRA`) | `Tactics4IWD2EE/baf/53imphrc.baf` → `53IMPHRC.BCS` | Mage Armor；Protection From Evil；Stoneskin；Ox's Fortitude (SPWI214) | Shield；Improved Invisibility；Globe Of Invulnerability；Seven Eyes；Aegis |
| Majrash (`53MAJRAS`) | `Tactics4IWD2EE/baf/53majrac.baf` → `53MAJRAC.BCS` | Protection From Evil；Ox's Fortitude (SPWI214) | Improved Invisibility；Improved Haste；Globe Of Invulnerability；Seven Eyes；Aegis；Fireshield Red；Fireshield Blue |
| Malavon (`53MALAVO`) | `Tactics4IWD2EE/baf/53malavc.baf` → `53MALAVC.BCS` | Mage Armor；Protection From Evil；Stoneskin；Ox's Fortitude (SPWI214) | Shield；Improved Invisibility；Improved Haste；Globe Of Invulnerability |
| Mirabel (`53MIRABE`) | `Tactics4IWD2EE/baf/53mirabc.baf` → `53MIRABC.BCS` | Mage Armor；Protection From Evil；Ox's Fortitude (SPWI214)；Mind Blank | Mirror Image；Improved Invisibility；Improved Haste；Globe Of Invulnerability；Aegis；Fireshield Red；Fireshield Blue |
| Pureblood sorcerer (`60PBSORC`) | `Tactics4IWD2EE/baf/60pbsorc.baf` → `60PBSORC.BCS` | Mage Armor；Protection From Evil；Ox's Fortitude (SPWI214)；Mind Blank | Shield；Mirror Image；Improved Haste；Globe Of Invulnerability；Seven Eyes；Aegis；Fireshield Red；Fireshield Blue |
| Yuan-ti sorcerer / Jezrael / halfbreed | `Tactics4IWD2EE/baf/60ytsorc.baf` → `60YTSORC.BCS` | Mage Armor；Protection From Evil；Ox's Fortitude (SPWI214)；Mind Blank | Improved Invisibility；Globe Of Invulnerability；Seven Eyes；Aegis；Fireshield Red；Fireshield Blue |
| 高阶 Yuan-ti sorcerer (`61RYHSOR` / `61YHSORC`) | `Tactics4IWD2EE/baf/61yhsorc.baf` → `61YHSORC.BCS` | Mage Armor；Protection From Evil；Ox's Fortitude (SPWI214)；Mind Blank | Improved Invisibility；Globe Of Invulnerability；Seven Eyes；Aegis；Fireshield Red；Fireshield Blue |
| M’darfein (`62MDARF`) | `Tactics4IWD2EE/baf/62mdarfc.baf` → `62MDARFC.BCS` | Mage Armor；Protection From Evil；Stoneskin；Ox's Fortitude (SPWI214)；Mind Blank | Spirit Armor；Improved Invisibility；Improved Haste；Globe Of Invulnerability；Seven Eyes；Aegis；Fireshield Red |
| Red Wizards (`62REDWI3` / `62REDWIN`) | `Tactics4IWD2EE/baf/62redw3c.baf` → `62REDW3C.BCS` | Mage Armor；Protection From Evil；Stoneskin；Ox's Fortitude (SPWI214) | Improved Invisibility；Improved Haste；Globe Of Invulnerability；Seven Eyes；Aegis；Fireshield Blue |
| Saablic Tan (`62SAABL2`) | `Tactics4IWD2EE/baf/62saab2c.baf` → `62SAAB2C.BCS` | Mage Armor；Protection From Evil；Stoneskin；Ox's Fortitude (SPWI214) | Improved Invisibility；Improved Haste；Globe Of Invulnerability；Seven Eyes；Aegis |
| Buvai de’Naly (`63BUVAI`) | `Tactics4IWD2EE/baf/63buvaic.baf` → `63BUVAIC.BCS` | Mage Armor；Protection From Evil；Stoneskin；Ox's Fortitude (SPWI214) | Improved Invisibility；Improved Haste；Globe Of Invulnerability；Seven Eyes；Aegis；Fireshield Blue |
| Isair（第一/二阶段：`63ISAIR` / `63ISAIR2`） | `Tactics4IWD2EE/baf/63isairc.baf` → `63ISAIRC.BCS` | Mage Armor；Protection From Evil；Stoneskin；Ox's Fortitude (SPWI214) | Improved Invisibility；Globe Of Invulnerability；Seven Eyes；Aegis |
| Mourn (`63MOURN`) | `Tactics4IWD2EE/baf/63mournc.baf` → `63MOURNC.BCS` | Mage Armor；Protection From Evil；Stoneskin；Ox's Fortitude (SPWI214)；Mind Blank | Shield；Improved Invisibility；Improved Haste；Seven Eyes；Aegis；Fireshield Red；Fireshield Blue |
| Vese Nejj (`63VESE`) | `Tactics4IWD2EE/baf/63vesec.baf` → `63VESEC.BCS` | Mage Armor；Protection From Evil；Stoneskin；Ox's Fortitude (SPWI214) | Improved Invisibility；Improved Haste；Globe Of Invulnerability；Seven Eyes；Aegis |
| Iyachtu Xvim (`65IYTXM`) | `Tactics4IWD2EE/baf/65iyachc.baf` → `65IYACHC.BCS` | Mage Armor；Protection From Evil；Stoneskin；Ox's Fortitude (SPWI214)；Mind Blank；Lesser Entropy Shield (USPR156)；Death Ward；Iron Skins | Shield；Mirror Image；Improved Invisibility；Improved Haste；Globe Of Invulnerability；Seven Eyes；Aegis；Fireshield Red；Fireshield Blue；Armor Of Faith；Aid；Chaotic Commands；Free Action；Defensive Harmony；Divine Shell；Unholy Aura (USPR853) |
| Hiepherus (`60HIEPHE`) | `Tactics4IWD2EE/baf/60hiephc.baf` → `60HIEPHC.BCS` | Lesser Entropy Shield (USPR156)；Protection From Evil；Ox's Fortitude (SPWI214)；Death Ward；Mind Blank | Armor Of Faith；Aid；Chaotic Commands；Free Action；Defensive Harmony；Aegis |
| Yuan-ti priest / halfbreed | `Tactics4IWD2EE/baf/60ytpric.baf` → `60YTPRIC.BCS` | Lesser Entropy Shield (USPR156)；Protection From Evil；Ox's Fortitude (SPWI214)；Death Ward；Mind Blank | Armor Of Faith；Aid；Chaotic Commands；Defensive Harmony；Unholy Aura (USPR853)；Aegis |
| 高阶 Yuan-ti priest | `Tactics4IWD2EE/baf/61yhprie.baf` → `61YHPRIE.BCS` | Lesser Entropy Shield (USPR156)；Ox's Fortitude (SPWI214)；Death Ward；Mind Blank | Armor Of Faith；Aid；Chaotic Commands；Defensive Harmony；Unholy Aura (USPR853)；Aegis |
| Madae（第一/二阶段：`63MADAE` / `63MADAE2`） | `Tactics4IWD2EE/baf/63madaec.baf` → `63MADAEC.BCS` | Lesser Entropy Shield (USPR156)；Protection From Evil；Ox's Fortitude (SPWI214)；Death Ward；Mind Blank | Armor Of Faith；Aid；Chaotic Commands；Free Action；Defensive Harmony；Aegis |
| Zilvar (`63ZILVAR`) | `Tactics4IWD2EE/baf/63zilvac.baf` → `63ZILVAC.BCS` | Lesser Entropy Shield (USPR156)；Ox's Fortitude (SPWI214)；Death Ward；Iron Skins；Mind Blank | Armor Of Faith；Aid；Chaotic Commands；Defensive Harmony；Unholy Aura (USPR853)；Aegis |
| Tyrannar Brutai Mar (`65BRUTAI`) | `Tactics4IWD2EE/baf/65brutac.baf` → `65BRUTAC.BCS` | Lesser Entropy Shield (USPR156)；Protection From Evil；Ox's Fortitude (SPWI214)；Death Ward；Mind Blank | Armor Of Faith；Aid；Chaotic Commands；Free Action；Defensive Harmony；Aegis |
| Narinian (`63SERAK`, AR6305) | `Tactics4IWD2EE/baf/i2tpsera.baf` → `I2TPSERA.BCS` | Protection From Evil；Ox's Fortitude (SPWI214) | Mirror Image；Improved Invisibility；Minor Globe Of Invulnerability |

### v0.37 新增施法脚本

人物、CRE 和区域来自当前 ARE actor 记录；剧情生成的两个 Lost Followers 据 [Holy Avenger 遭遇说明](https://www.gamebanshee.com/icewinddaleii/walkthrough/holyavenger.php)标注。以下加持从当前 BAF 的 `I2TPA_PreBuff`、`I2TPA_Seen` 和明确标记的 merged combat buffs 块提取，使用法术标识符以便直接和代码核对。`—` 表示这些块中没有可提取的新增动作；原脚本仍可能有其他加持。

| 目标 | BAF | 战前新增动作 | 战时新增动作 |
|---|---|---|---|
| Oria (`41ORIA`, AR4102) | `41BORIA` | `WIZARD_ARMOR`, `WIZARD_PROTECTION_FROM_EVIL`, `WIZARD_STRENGTH`, `USPR156` | — |
| Atalaclys (`60ATALA`, Holy Avenger；剧情生成，ARE 编号待核) | `60ATALA` | `WIZARD_PROTECTION_FROM_EVIL`, `WIZARD_STONESKIN`, `WIZARD_STRENGTH`, `WIZARD_MIND_BLANK` | `WIZARD_IMPROVED_INVISIBILITY`, `WIZARD_IMPROVED_HASTE`, `WIZARD_SEVEN_EYES`, `WIZARD_GLOBE_OF_INVULNERABILITY`, `WIZARD_SHIELD`, `WIZARD_AEGIS` |
| Cedra (`60CEDRA`, AR6001) | `60CEDRAC` | `WIZARD_ARMOR`, `WIZARD_PROTECTION_FROM_EVIL`, `WIZARD_STRENGTH` | `WIZARD_IMPROVED_INVISIBILITY`, `WIZARD_SEVEN_EYES`, `WIZARD_AEGIS`, `WIZARD_GLOBE_OF_INVULNERABILITY` |
| The Guardian (`60GUARDI`, AR6050) | `60GUARDC` | `WIZARD_ARMOR`, `WIZARD_PROTECTION_FROM_EVIL`, `WIZARD_STRENGTH` | `WIZARD_SHIELD` |
| Inhein-Who-Was-Taken (`60INHEIN`, Holy Avenger；剧情生成，ARE 编号待核) | `60INHEIN` | `USPR156`, `CLERIC_PROTECTION_FROM_EVIL`, `WIZARD_STRENGTH`, `CLERIC_DEATH_WARD`, `WIZARD_MIND_BLANK` | `CLERIC_AID`, `CLERIC_CHAOTIC_COMMANDS`, `CLERIC_FREE_ACTION`, `CLERIC_DEFENSIVE_HARMONY`, `USPR853`, `WIZARD_AEGIS` |
| Izbelah (`61IZBEL2 / 61IZBELA`, AR6100 / AR6104) | `61IZBELA` | `WIZARD_ARMOR`, `WIZARD_STRENGTH`, `WIZARD_STONESKIN`, `WIZARD_MIND_BLANK` | `WIZARD_SHIELD`, `WIZARD_MIRROR_IMAGE`, `WIZARD_IMPROVED_HASTE`, `WIZARD_GLOBE_OF_INVULNERABILITY` |
| Thorasskus (`61THORAS`, AR6103) | `61THORAS` | `USPR156`, `WIZARD_STRENGTH`, `CLERIC_DEATH_WARD`, `WIZARD_MIND_BLANK` | `CLERIC_ARMOR_OF_FAITH`, `CLERIC_AID`, `CLERIC_CHAOTIC_COMMANDS`, `CLERIC_DEFENSIVE_HARMONY`, `USPR853`, `WIZARD_AEGIS` |
| Kratuuk (`62KRATU`, AR6200) | `62KRATUC` | `USPR156`, `WIZARD_STRENGTH`, `CLERIC_DEATH_WARD`, `WIZARD_MIND_BLANK` | `CLERIC_ARMOR_OF_FAITH`, `CLERIC_AID`, `CLERIC_CHAOTIC_COMMANDS`, `CLERIC_FREE_ACTION`, `CLERIC_DEFENSIVE_HARMONY`, `USPR853`, `WIZARD_AEGIS` |
| Ruinlord (`65RUCOL2/3/4/6/7`, AR6501 / AR6503) | `65RLORDC` | `USPR156`, `CLERIC_PROTECTION_FROM_EVIL`, `WIZARD_STRENGTH`, `CLERIC_DEATH_WARD` | — |
| Undead Harshom (`66DHARSH`, AR6503) | `USDHARSH` | `WIZARD_STONESKIN`, `WIZARD_STRENGTH`, `WIZARD_MIND_BLANK` | — |
| Nalakora (`67NALAK`, AR6703) | `USNALAK` | `WIZARD_PROTECTION_FROM_EVIL`, `WIZARD_STONESKIN`, `WIZARD_STRENGTH` | `WIZARD_IMPROVED_INVISIBILITY`, `WIZARD_IMPROVED_HASTE`, `WIZARD_SEVEN_EYES`, `WIZARD_GLOBE_OF_INVULNERABILITY`, `WIZARD_SHIELD`, `WIZARD_AEGIS` |
| Vyxein (`66VYXEIN`, AR6603) | `USVYXEIN` | `WIZARD_PROTECTION_FROM_EVIL`, `WIZARD_STONESKIN`, `WIZARD_STRENGTH`, `WIZARD_MIND_BLANK` | `WIZARD_IMPROVED_INVISIBILITY`, `WIZARD_SEVEN_EYES`, `WIZARD_GLOBE_OF_INVULNERABILITY` |

## Martial low / medium / high 加持目标

四份通用武斗 BAF 按 CRE 总等级分档，但目前没有分配给任何角色，也不单独编译为 BCS；下表是模板规则。实际安装给指定 Boss 的效果见下方逐角色审计。通用模板内一次性加持排在喝回血药判断之前；多数固定档位脚本在看见敌人时触发，Phaen 与 Tilzen 在脚本首次评估时触发。

| 档位 | 等级 | 一次性药水效果 | 职业差异 | 非不死生物的实物回血药 |
|---|---:|---|---|---|
| Martial low | <7 | Oil of Speed；Brine Solution（意志 +4） | 战士系再加反射 +4；武僧、盗贼再加强韧 +4；其他职业两项都加 | `00POTN04` ×3 |
| Martial medium | 7–12 | Martial low + Fish Lubricant（行动自由）；Treant Sap（树皮术）；Blood Nectar（六项属性 +2） | 沿用 low 的职业豁免差异 | `00POTN05` ×3 |
| Martial high | ≥13 | Martial medium + Potion of Heroism；Musk Wine（力量 +6）；Potion of Clarity（心智防护） | 战士、盗贼及其他职业再加 Burning Syrup（先驱散、再加法术抗力）；武僧不加 Burning Syrup | `00POTN07` ×3 |

实物回血药在生命低于 75% 且持有相应物品时使用；高档药在隐形时不喝。本批逐角色目标没有低档对象，不死生物和 Tsol 不配回血药。加持效果是 `ReallyForceSpellRES` 直接施加，不消耗背包中的回血药。

## 逐武斗角色加持审计

下表按当前 BAF 与 TP2 的目标分配列出实际新增的一次性加持，效果按脚本顺序排列；编号 `076` 等是 `I2P076FX` 等 SPL 的简写。对应关系：`076` Burning Syrup、`033` Potion of Heroism、`081` Oil of Speed、`083` Bitter Tonic（强韧 +4）、`003` 反射 +4、`002` Brine Solution（意志 +4）、`019` Fish Lubricant、`070` Treant Sap、`025` Blood Nectar、`021` Musk Wine、`084` Potion of Clarity。下表不计喝回血药和 Save feats。

| 角色（CRE，区域） | 注入 BAF → BCS | 实际新增效果 SPL（按顺序） |
|---|---|---|
| BugGut (`31BUGGUT`, AR3101) | `I2PWMED` → `I2PBUGGU` | `081, 003, 002, 019, 070, 025` |
| Kaervas’ Death’s Head (`60KAERVA`, Holy Avenger) | `I2PWHIGH` → `I2PKAERV` | `076, 033, 081, 003, 002, 019, 070, 025, 021, 084` |
| Jaiger (`60JAIGER`, Holy Avenger) | `I2PWHIGH` → `I2PJAIGE` | `076, 033, 081, 003, 002, 019, 070, 025, 021, 084` |
| Broken Khree (`60KHREE`, Holy Avenger) | `I2PMHIGH` → `I2PKHREE` | `033, 081, 083, 002, 019, 070, 025, 021, 084` |
| Veddion Kairne (`60KAIRN`, Holy Avenger) | `I2PWHIGH` → `I2PKAIRN` | `076, 033, 081, 003, 002, 019, 070, 025, 021, 084` |
| Pustule (`67PUSJU`, AR6701) | `I2PWHIGH` → `I2PWHIGH` | `076, 033, 081, 003, 002, 019, 070, 025, 021, 084` |
| Harcourt Rustblade (`67HARC`, AR6701) | `I2PWHIGH` → `I2PHARC` | `076, 033, 081, 003, 002, 019, 070, 025, 021, 084` |
| Morvyn (`66MORVYN`, AR6601) | `I2PMHIGH` → `I2PMHIGH` | `033, 081, 083, 002, 019, 070, 025, 021, 084` |
| Eltob (`66ELTOB`, AR6601) | `I2PMHIGH` → `I2PMHIGH` | `033, 081, 083, 002, 019, 070, 025, 021, 084` |
| Phaen Xyltin (`63PHAEN`, AR6305) | `I2PPHAE` → `I2PPHAEN` | `033, 081, 083, 002, 019, 070, 025, 021, 084` |
| Tilzen Ghaun (`63TILZEN`, AR6305) | `I2PTILZE` → `I2PTILZE` | `076, 033, 081, 083, 002, 019, 070, 025, 021, 084` |
| Puuk (`62PUUK`, AR6200) | `I2PWHIGH` → `62KRORCC` | `076, 033, 081, 003, 002, 019, 070, 025, 021, 084` |
| Gorg (`62GORG`, AR6200) | `I2PWHIGH` → `62GORGC` | `076, 033, 081, 003, 002, 019, 070, 025, 021, 084` |
| Pudu (`66PUDU`, AR6603) | `I2PWHIGH` → `USPUDU` | `076, 033, 081, 003, 002, 019, 070, 025, 021, 084` |
| Undead Gaernat Sharptooth (`66DGAERN`, AR6503) | `I2PRHIGH` → `I2PDGAER` | `076, 033, 081, 083, 002, 019, 070, 025, 021, 084` |
| Undead Guthma (`66DGUTH`, AR6503) | `I2PWMED` → `I2PDGUTH` | `081, 003, 002, 019, 070, 025` |

Drow Assassin (`53DROAS`, AR5300) 只调整专属战斗与回血药逻辑，没有新增这类一次性药水加持。四份通用 Martial BAF 目前未分配，不能算作已安装角色的新增效果。

## Save feats 增补对象

组件 3（WeiDU #2）检查 Great Fortitude（强韧，26）、Lightning Reflexes（反射，35）、Iron Will（意志，34），只补缺少的专长。对应基础豁免值仅在新增专长时加 3。前四名在 [Holy Avenger 遭遇](https://www.gamebanshee.com/icewinddaleii/walkthrough/holyavenger.php)中剧情生成，精确 ARE 编号待核。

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
