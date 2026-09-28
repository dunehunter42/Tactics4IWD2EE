# I2P 战斗脚本使用审计

本表记录卸载前的脚本使用审计：当时 `Override` 中有 21 份 `I2P*.BCS`，其中 14 份有角色引用，7 份没有 CRE/ARE 引用。当前已按要求用 WeiDU 卸载 Mod；这些旧 BCS 已由 WeiDU 移除。以下目标分配和源码处理以当前合并后的 TP2 为准。

## 有角色引用的 14 份

| BCS | 目标 / 用途 |
|---|---|
| `I2PBUGGU` | BugGut 的 Special 1；中档回血与加持 |
| `I2PDGAER` | Undead Gaernat Sharptooth 的 Special 1；仅加持，不配回血药 |
| `I2PDGUTH` | Undead Guthma 的 Special 1；仅加持，不配回血药 |
| `I2PDROAS` | Drow Assassin 的 Combat；中档回血 |
| `I2PHARC` | Harcourt Rustblade 的 Special 1；高档回血与加持 |
| `I2PHHIGH` | Pustule、Morvyn、Eltob 的 Override；高档回血 |
| `I2PJAIGE` | Jaiger 的 Special 1；仅加持 |
| `I2PKAERV` | Kaervas’ Death’s Head 的 Special 1；仅加持 |
| `I2PKAIRN` | Veddion Kairne 的 Special 1；仅加持 |
| `I2PKHREE` | Broken Khree 的 Special 1；仅加持 |
| `I2PMHIGH` | Morvyn、Eltob 的 Special 1；加持 |
| `I2PPHAEN` | Phaen Xyltin 的 Combat；高档回血与加持 |
| `I2PTILZE` | Tilzen Ghaun 的 Combat；高档回血 |
| `I2PWHIGH` | Pustule 的 Special 1；加持；同一 BAF 也用于其他脚本的 `EXTEND_TOP` |

## 无角色引用的 7 份

| BCS | 原因 | 源码处理 |
|---|---|---|
| `I2PMARTL`、`I2PMMONK`、`I2PMROG`、`I2PMWAR` | 四份通用武斗 BAF 模板未被任何目标分配 | 保留 BAF 模板，战前加持在三段回血药判断之前；组件 2 不再编译成 BCS |
| `I2PPHAE` | Phaen 的一次性加持素材，由组件 2 扩展进 `I2PPHAEN` | 保留 BAF；不单独编译成 BCS |
| `I2PRHIGH` | 只作为 `I2PDGAER` 的 `EXTEND_TOP` 素材 | 保留 BAF；组件 2 不再单独编译成 BCS |
| `I2PWMED` | 只作为 `I2PDGUTH`、`I2PBUGGU` 的 `EXTEND_TOP` 素材 | 保留 BAF；组件 2 不再单独编译成 BCS |

合并后的组件 2 只单独编译确实分配给角色的 `I2PMHIGH`、`I2PWHIGH`。旧版 7 份无引用 BCS 已随 WeiDU 卸载移除；本轮没有重装。
