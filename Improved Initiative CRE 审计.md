# Improved Initiative CRE 修复审计

范围：README 中实际加持的敌人，加上 CRE/ARE 引用本 Mod 修改过的 BCS 的敌人；明确排除 `61IZBEL2`（本 Mod 不给它新增加持）及用户指定的 15 个杂兵 CRE。原始扫描以安装 Tactics4IWD2EE 前、已安装 IWD2EE 的资源为准。

Quick Save 队伍 1 号角色中，`FE_32_1` 对应两条 Improved Initiative 效果：opcode 190（攻击速度系数 +4）和 opcode 288（Spell State，参数 1/193，special 2）。施法速度 +1 的 opcode 189 来源是 `USCASTSP`，按用户确认不纳入这项专长修复。

下列 CRE 在原始扫描时均已拥有 Improved Initiative（`0x1c4` 的 bit 0），但没有任何 `FE_32_1`/`USIMPINI` 相关效果，因此组件 #2 给每个 CRE 一次性加入两条效果。若安装时发现已有完整两条则跳过；若只有一条或参数不同则中止，不自动改写。名字取自 CRE 的 NAME1 字段，因此部分资源名与显示名不同。本表记录组件 #2 的处理目标与安装前状态。

| 名字 | CRE | 原有效果数 | Improved Initiative 效果 | 本次计划 |
|---|---|---:|---|---|
| Trugnuk | `30ORCTRU` | 1 | 无 | 加两条 |
| Guthma | `31BUGGUT` | 6 | 无 | 加两条 |
| Cult of the Dragon Necromancer | `41NECROM` | 1 | 无 | 加两条 |
| High Priestess Oria | `41ORIA` | 1 | 无 | 加两条 |
| Oria's Essence | `41ORIAES` | 1 | 无 | 加两条 |
| Cult of the Dragon Necromancer | `41RNECRO` | 1 | 无 | 加两条 |
| Cedra | `60CEDRA` | 2 | 无 | 加两条 |
| Chahopek the Guardian | `60GUARDI` | 2 | 无 | 加两条 |
| Inhein-Who-Was-Taken | `60INHEIN` | 2 | 无 | 加两条 |
| Jaiger of the Fanged Seasons | `60JAIGER` | 2 | 无 | 加两条 |
| Jeszrael | `60JESZRA` | 1 | 无 | 加两条 |
| Veddion Kairne | `60KAIRN` | 3 | 无 | 加两条 |
| Thorasskus | `61THORAS` | 2 | 无 | 加两条 |
| Yuan-ti Priest | `61YAPRIE` | 1 | 无 | 加两条 |
| Gorg | `62GORG` | 7 | 无 | 加两条 |
| Kratuuk | `62KRATU` | 2 | 无 | 加两条 |
| M'darfein | `62MDARF` | 2 | 无 | 加两条 |
| Blahg'mah | `62PUUK` | 7 | 无 | 加两条 |
| Red Wizard | `62REDWI3` | 3 | 无 | 加两条 |
| Red Wizard | `62REDWIN` | 3 | 无 | 加两条 |
| Saablic Tan | `62SAABL2` | 4 | 无 | 加两条 |
| Buvai de'Naly | `63BUVAI` | 2 | 无 | 加两条 |
| Guard Commander | `63GRDCOM` | 2 | 无 | 加两条 |
| Isair | `63ISAIR` | 2 | 无 | 加两条 |
| Isair | `63ISAIR2` | 2 | 无 | 加两条 |
| Isair | `63ISARN` | 2 | 无 | 加两条 |
| Isair | `63ISARN2` | 2 | 无 | 加两条 |
| Madae | `63MADAE` | 2 | 无 | 加两条 |
| Madae | `63MADAE2` | 2 | 无 | 加两条 |
| Madae | `63MADAN` | 2 | 无 | 加两条 |
| Madae | `63MADAN2` | 2 | 无 | 加两条 |
| Narinian | `63SERAK` | 2 | 无 | 加两条 |
| Tyrannar Brutai Mar | `65BRUTAI` | 2 | 无 | 加两条 |
| Iyachtu Xvim | `65IYTXM` | 2 | 无 | 加两条 |
| Ruinlord | `65RUCOL2` | 2 | 无 | 加两条 |
| Ruinlord | `65RUCOL3` | 2 | 无 | 加两条 |
| Ruinlord | `65RUCOL4` | 2 | 无 | 加两条 |
| Ruinlord | `65RUCOL6` | 2 | 无 | 加两条 |
| Ruinlord | `65RUCOL7` | 2 | 无 | 加两条 |
| Gaernat Sharptooth | `66DGAERN` | 5 | 无 | 加两条 |
| The Beastlord Harshom | `66DHARSH` | 4 | 无 | 加两条 |
| Sherincal | `66DSHERI` | 2 | 无 | 加两条 |
| Eltob | `66ELTOB` | 12 | 无 | 加两条 |
| Morvyn | `66MORVYN` | 18 | 无 | 加两条 |
| Captain Pudu | `66PUDU` | 1 | 无 | 加两条 |
| Vyxein | `66VYXEIN` | 2 | 无 | 加两条 |
| Harcourt Rustblade | `67HARC` | 1 | 无 | 加两条 |
| Nalakora | `67NALAK` | 2 | 无 | 加两条 |
| Simulacrum | `USGUARSM` | 0 | 无 | 加两条 |

合计：49 个已有专长、需补效果的 CRE。

新增专长对象：Tilzen Ghaun（`63TILZEN`，AR6305；`63TILZEC` 是脚本，不是 CRE）。原本没有 Improved Initiative 专长及相关效果；组件 #2 增加 FEATS.2DA id 32 的专长位，并通过同一修复函数加入攻击速度 +4 与 Spell State 288 两条效果。若已有完整效果则不重复添加；若效果残缺或参数特殊则停止安装以供核对。

用户指定排除的杂兵 CRE：`30ORCSH1`、`30ORCWD`、`31ORCSH2`、`31ORCWD2`、`60PBSORC`、`60YTPRIE`、`60YTSORC`、`61RYHPRI`、`61RYHSOR`、`61YASUMM`、`61YHSORC`、`62HAYUA`、`62HAYUA2`、`66HAYUA`、`66HAYUA3`。
