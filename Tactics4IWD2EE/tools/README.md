# IWD2 资源排查工具

`iwd2_audit.py` 只读，不安装 Mod，也不修改游戏文件。输入任意一个或多个 CRE 资源名，输出当前 Override 中的 CRE 等级、GENERAL/RACE、不死生物判断、背包里的药水及数量、CRE 脚本槽、引用它的 ARE 演员与脚本槽，并在给定的 BAF 源码里查找 `HasItem` / `UseItem` 药水区块。

```powershell
py Tactics4IWD2EE/tools/iwd2_audit.py --game 'D:/Games/Icewind Dale 2' 62TSOL 63PHAEN 63TILZEN
```

需要扫描其他源码树或生成可供程序处理的结果时：

```powershell
py Tactics4IWD2EE/tools/iwd2_audit.py --game 'D:/Games/Icewind Dale 2' --source-dir 'D:/Games/Icewind Dale 2/Tactics4IWD2EE' --json 31BUGGUT 62TSOL
```

工具只扫描 `Override/*.CRE` 和 `Override/*.ARE`；BIFF 中但未释放到 Override 的资源会明确报告缺失。它检查 BAF 源码，不反编译已安装的 BCS，因此 BAF 结果表示源码规则，不能单独证明当前存档中的实例已采用该规则。若要排查多个目标，直接在命令末尾连续写 CRE 名称，不需要改 Python 脚本。
