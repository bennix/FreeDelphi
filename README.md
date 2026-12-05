# FreeDelphi

[简体中文介绍](https://bennix.github.io/FreeDelphi/) · [English overview](https://bennix.github.io/FreeDelphi/en/) · [下载 macOS DMG / Download](https://github.com/bennix/FreeDelphi/releases/latest)

The Apple Silicon DMG bundles the IDE, Free Pascal compiler and units, Lazarus/LCL sources, linker, AI assistant, component knowledge index and a runnable calculator. Install Apple's Command Line Tools (tested with macOS SDK 26.5), then drag FreeDelphi to Applications. First launch initializes a writable toolchain and sample under Application Support. No Homebrew installation is required for the DMG.

[组件样例与配套环境 / Component projects](examples/README.md) · [组件面板图标 / Palette icons](docs/assets/component-palette.png)


发行版自带编译器、源码和运行示例。首次启动会在本机展开资源和编译依赖。以下命令用于源码开发构建。


在 Apple Silicon Mac 上使用 Lazarus 4.4、Free Pascal 3.2.2 和 LCL Cocoa 开发原生桌面程序。IDE 使用独立配置目录，预设简体中文。窗体布局保存在文本格式的 .lfm 文件中，事件代码保存在 .pas 文件中。

## 打开和运行

1. 双击同目录的 **FreeDelphi.app**。默认打开计数器工程。首次安装需要 Homebrew、含 macOS 26.5 SDK 的 Xcode 命令行工具和网络。构建使用 LLVM LLD 20 链接器。
2. 在工程中打开 mainform.pas，按 F12 切换代码和窗体。选中按钮，可以在对象检查器中修改 Caption；双击按钮可编辑 AddButtonClick。
3. 在“运行”菜单选择“无调试运行”。点击窗口中的“加一”，标签会从“计数：0”变成“计数：1”。
4. 要制作自己的程序，在“工程”菜单中新建“应用程序”，从组件面板选取 TButton 或 TEdit 并放到窗体上。双击按钮编写事件，保存工程后运行。

## 命令行构建

在此目录执行以下命令。生成的 counter.app 可以在 Finder 中直接打开。Lazarus 开发构建可能通过符号链接引用同目录的 counter 可执行文件，复制时可用下方的 cp -RL 命令生成独立副本。

```sh
./setup.command
.tools/lazarus-lazarus_4_4/lazbuild --pcp="$PWD/.tools/profile" --widgetset=cocoa examples/counter/counter.lpi
open examples/counter/counter.app
cp -RL examples/counter/counter.app ~/Desktop/Counter.app
```

启动其他工程可以执行 `./FreeDelphi.command /完整路径/工程.lpi`。工具链源码、编译缓存和 IDE 设置位于 .tools。示例源文件位于 examples/counter。

源码来自 [Lazarus](https://gitlab.com/freepascal.org/lazarus/lazarus/-/tree/lazarus_4_4) 和 [Free Pascal](https://downloads.freepascal.org/fpc/dist/3.2.2/source/)。

## 主启动程序

在项目管理器里右击包含 Pascal `program` 声明的工程文件，选择 **设为主启动程序**。当前入口以粗体显示。保存工程后，IDE 和 lazbuild 都按该入口编译。

## 自动代码提示

在窗体的事件处理中输入 `CountLabel.`，停顿约 0.3 秒即可看到成员列表。继续输入 `Cap` 可筛选到 `Caption`。输入普通标识符时，输入两个字符即可触发提示。使用方向键选择，按 Enter 确认，Esc 关闭。

## AI 编程助手

在 **IDE 选项 → 环境 → AI · ZenMux** 设置模型和 API Key，点“应用”或“确定”保存。密钥字段使用遮罩，密钥保存在 macOS 钥匙串中。模型框可直接输入自定义名称，保存后即可再次选择。界面语言在 **IDE 选项 → 环境 → 常规 → 界面语言 / Language** 中切换。选择 **简体中文** 或 **English** 后点“确定”，重启 FreeDelphi 即可生效。英文界面的路径为 **IDE Options → Environment → General**。

在组件面板下方输入生成要求。回车换行，⌘ + 回车生成。输入框随内容自动增高或收缩。可以选择或粘贴最多五个文件，也可以直接粘贴截图。支持 UTF-8 文本、可提取文字的 PDF 和模型支持的图片。

- **生成** 将结果直接插入源代码编辑器的光标位置，或替换发起请求时的选区。等待期间可继续工作。如果目标文件发生变化，结果会在新的编辑器标签中打开。
- **AI 修改** 在输入要求后打开文件选择窗口，默认勾选当前文件，也可以勾选多个工程文件一起修改。点击「整个项目」会将工程登记的文本文件，以及工程目录下的 Pascal 源码、包含文件和窗体资源一起提供给模型。修改以编辑器中的最新内容为基础，结果写回对应标签页，可撤销，并通过「全部保存」写入磁盘。如果目标文件在等待期间被编辑或关闭，本次修改不会应用。
- **解释** 需要先选中一段代码。解释在独立窗口中流式输出，支持 Markdown 标题、列表、表格和代码块。关闭窗口即可取消请求。
- **窗体设计** 在 IDE 里创建窗体、添加已注册的可视化控件、生成并绑定事件，然后显示设计器。可以继续调整布局、查看 Pascal 实现，保存并编译工程。

生成时，状态栏显示连接阶段、已接收的字节数和等待时间。代码片段逐步进入预览窗口，窗体控件的布局在每个控件描述接收完整后显示。点击 **停止** 可取消本次生成并关闭预览。完整结果收到后才写入源码或交给设计器。

请求使用 macOS 的当前网络路由和系统代理设置，包括 VPN。系统连接在建立前因 DNS 或网络不可达失败时，助手可尝试进程环境中的 `HTTPS_PROXY` 或 `ALL_PROXY`（HTTP 或 SOCKS5 代理），并遵循 `NO_PROXY`。已经开始输出的请求不会自动重发。

调试器弹出异常通知时，可以直接点击 **AI 修复整个项目**。IDE 会中断在异常处，自动将异常消息、可用的源码位置和当前项目源码交给 AI。修复请求会排查工程中相同根因的其他位置。对于普通 LCL 窗体，IDE 会在请求前和写回前检查全部配对的窗体资源与 Pascal 声明，包括模型未修改的窗体。修复方案还会使用当前工程的 FPC 选项在临时目录试编译；编译诊断会用于修正方案。此步骤检查编译，不会执行生成的程序。修改窗体资源时，IDE 会关闭相应的旧设计器，避免保存时写回旧布局。修复结果回到源码编辑器，可以撤销。保存后重新构建并运行即可验证。

## 构建消息

构建前会比对工程单元的窗体源文件与输出目录中的同名资源。两份内容不一致时自动重新编译工程，避免运行旧窗体。

日常编译省略 Hint 和 Note，以及内置 Lazarus 依赖包的 Warning。项目自身的 Warning 和所有编译错误仍可在“视图 → 消息”中查看。运行成功后消息窗口自动收起。要诊断依赖，在命令行构建指令前加上 `FREEDELPHI_VERBOSE_BUILD=1`，并用 lazbuild 的 `--build-all --recursive` 选项重新编译。

粘贴图片或截图后，附件栏会显示缩略图。普通文件显示文件名和预览图标。点击缩略图右上角的 × 可移除该附件。

在源码编辑器中按 **⌘I** 可手动呼出代码提示。AI 的窗体方案可以同时包含事件逻辑；应用方案时，FreeDelphi 会创建 Pascal 方法、写入实现并绑定控件事件。生成结果需编译验证。

**IDE 选项 → 环境 → AI · ZenMux** 中可以查看组件知识库更新时间或立即更新。预置索引来自本机的组件面板、RTTI 和 CodeTools。打开 IDE 后会核对组件注册情况，并监测已索引源码与包含文件的修改。生成代码时会使用当前窗体、已安装组件清单及相关类的属性、事件类型和公开方法签名。

## Official distribution territory and assumption of risk

**Worldwide distribution excluding the European Economic Area (EEA).** The maintainer offers this non-commercial community release outside the EEA. The maintainer distributes this release free of charge, does not display advertisements in it, and does not collect or monetize users’ personal data in connection with its distribution. The EEA comprises the Member States of the European Union, Iceland, Liechtenstein and Norway. The maintainer does not offer official installers, system images, pre-built binaries, binary updates or support to persons located in the EEA. If you are located in the EEA, please do not download these materials from the maintainer’s official distribution channels.

**Source code and future releases.** The license accompanying each version governs that version. For any future version expressly released under separate terms excluding the EEA, persons located in the EEA must not download, clone or compile the covered source code to the extent provided by those terms and permitted by applicable law. This notice preserves rights already granted, including rights under applicable open-source and third-party licenses.

**Disclaimer and user responsibility.** To the fullest extent permitted by applicable law, the software and associated materials are provided “as is,” without warranty of any kind. Users assume the risks of their own acquisition, compilation, installation and use, and are responsible for complying with laws applicable to their conduct. Back up important data, isolate experimental workflows and verify automated output. To the fullest extent permitted by law, the maintainer disclaims liability for loss of data, damage to systems or other loss arising from such use. Mandatory statutory rights and liability that cannot lawfully be excluded remain unaffected.
