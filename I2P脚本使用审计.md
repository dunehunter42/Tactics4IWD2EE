# I2P 战斗脚本使用审计

检查范围：当前 `Override/I2P*.BCS`、`Override/*.CRE` 的脚本槽、`Override/*.ARE` 的演员脚本槽，以及本包 TP2 的 `COMPILE`、`COPY_EXISTING`、`EXTEND_TOP` 和脚本分配。共发现 21 份已生成的 `I2P*.BCS`；其中 14 份有角色引用，7 份只是历史安装时编译出来、没有 CRE/ARE 引用。未手动删除 Override 文件，也未重装 Mod。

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
| `I2PPHAE` | 只作为 Phaen 的 `EXTEND_TOP` 加持素材 | 保留 BAF；组件 3 不再单独编译成 BCS |
| `I2PRHIGH` | 只作为 `I2PDGAER` 的 `EXTEND_TOP` 素材 | 保留 BAF；组件 3 不再单独编译成 BCS |
| `I2PWMED` | 只作为 `I2PDGUTH`、`I2PBUGGU` 的 `EXTEND_TOP` 素材 | 保留 BAF；组件 3 不再单独编译成 BCS |

组件 3 现在只单独编译确实分配给角色的 `I2PMHIGH`、`I2PWHIGH`。已经存在于 Override 的 7 份旧 BCS 仍由原 WeiDU 安装状态管理；后续若要让 Override 也变干净，需要用户明确要求重装/升级组件，不能直接手动删已安装资源。
