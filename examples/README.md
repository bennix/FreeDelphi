# FreeDelphi 组件样例

在 IDE 中选择「项目 → 打开项目」，打开对应的 .lpi 文件，然后运行。源码工作区的项目位于 examples 目录。采用新版打包脚本构建的 macOS 发行版会在首次启动时，将样例和组件源码安装到可编辑的位置：

    ~/Library/Application Support/FreeDelphi/ComponentKit/

在安装后的 ComponentKit 目录中打开 catalog.html，可按组件名查到项目、窗体源码和依赖包。源码工作区执行 setup.command 后，对应索引位于 .tools/component-catalog.html。

AI 样例的设计窗体均包含 Environment 和 Request。将 Request.Environment 连到 Environment，同一应用中的流式、生图和工具调用组件通过各自的 Request 属性复用它。多窗体应用可在共享数据模块放置这一组控件。离线预览直接加载随附数据。

| 项目 | 操作和预期结果 |
| --- | --- |
| examples/ai-tool-data/tooldata.lpi | 从需求生成模拟 CSV，由本地程序计算统计量并绘制柱状图。 |
| examples/ai-tool-system/toolsystem.lpi | 运行本机系统查询，把实际输出回传给模型。 |
| examples/ai-tool-pdf/toolpdf.lpi | 将需求生成的英文报告通过 pdfLaTeX 编译成 PDF。 |
| examples/language-editor/languageeditor.lpi | 从下拉框切换 22 种高亮配置，编辑对应代码。Multi 样例在 HTML 内嵌 JavaScript。 |
| examples/editor-tools/editortools.lpi | 在 Gutter 菜单切换五种边栏信息；在 Editor 菜单录制、回放输入，联动编辑选中的重复单词，或导出带高亮的 HTML。 |
| examples/column-picker/columnpicker.lpi | 右击媒体目录的列标题，从菜单隐藏或重新显示格式列。 |
| examples/custom-meter/custommeter.lpi | 用左右方向键调整绿色强度，自绘控件随按键刷新色块。 |
| examples/dialog-layout/dialoglayout.lpi | 打开预览窗，拖动调整大小并关闭。同一次运行中再次打开，会恢复上次关闭时的尺寸。 |
| examples/tabbed-notes/tabnotes.lpi | 点击 New note 新建笔记，在两页输入不同文字，切换标签可查看各自的内容。 |
| examples/editor-dialogs/editordialogs.lpi | 在便笺中查找与替换文本、插入日期、确认清空或选择 PNG 导出路径，演示五种对话框。 |
| examples/dataset-library/datasets.lpi | 三个分页分别读取 CSV、JSON 和内存记录。项目自带两种格式的图书数据，可检查含逗号的书名在三种数据源中是否一致。 |
| examples/local-worker/localworker.lpi | 启动独立后台进程，通过私有 IPC 通道接收结果，写入事件日志和 XML。控制台显示实际读取的 XML 和结果目录。 |
| examples/streaming-chat/streamchat.lpi | 输入提示后点 Send，观察回复结束前已显示的 Markdown；点 Stop 可停止并保留已显示文本。在窗体输入该应用自己的密钥和 API 根地址。 |
| examples/session-planner/planner.lpi | 在窗体设计器中打开会议计划表。设置时间、时长、主题和线上状态，点 Update plan 查看结束时间与摘要。 |
| examples/file-browser/filebrowser.lpi | 从配套目录选择文件，按扩展名筛选列表，拖动分隔条调整目录树的宽度。 |
| examples/pattern-studio/pattern.lpi | 在工具栏选择颜色，在 8×8 网格中画图，右侧同步预览。可在设计器打开复用的 TFrame。 |
| examples/chart-export/exportchart.lpi | 调整宽度、柱数、比例和网格线，再选择目录导出 PNG。 |
| examples/image-models/imagemodels.lpi | 输入独立 API Key、Base URL 和提示词，可在三个模型之间切换，后台生成图片并预览。默认 ZenMux 的 Google 与 Seedream 请求使用 Vertex 接口，其他网关可单独设置 VertexBaseURL。 |
| examples/inventory-fields/inventory.lpi | 将一条库存记录写入内存表，逐项读回整数、金额、日期时间、UTF-16 文本、图片 BLOB 和变体字段。 |
| examples/ai-designer/configdemo.lpi | 在设计器中选择 Request，查看 Environment 属性指向同一窗体的独立配置组件。运行后输入应用密钥和模型，点击 Apply configuration 验证绑定。 |
| examples/queued-preview/queuedpreview.lpi | 点击 Queue preview，把标签序列化到组件队列，空闲时还原并显示。再次打开时，输入框从 JSON 读取上次预览的文字。 |
| examples/filter-browser/filterbrowser.lpi | 在列表或树形页签中输入组件名的一部分，查看匹配的组件。 |
| examples/help-browser/helpbrowser.lpi | 通过 Guide 菜单查看目录、搜索文章、打开焦点控件的帮助或阅读使用说明，文章随程序提供。 |
| examples/standard-survey/survey.lpi | 输入姓名、选择语言并勾选订阅，点击按钮后列表会显示本次提交。可查看 TLabel、TEdit、TComboBox、TCheckBox、TButton、TListBox 和 TPanel 的协作方式。 |
| examples/sqlite-library/librarydemo.lpi | 切换图书后，在 Book details 页查看封面、作者、分类、印刷状态、装订、品相和日期。可用导航条编辑、提交或取消。项目创建内存 SQLite 图书表、分类表和封面 BLOB，展示 Data Controls 面板全部 15 个组件。每次启动重新载入样例数据。 |
| examples/media-studio/mediastudio.lpi | 左侧显示 PNG，右侧播放配套的两秒有声 MP4，可用播放器控件暂停、继续和拖动进度。 |
| examples/ai-preview/aipreview.lpi | 读取配套的多模态 JSON 响应，在同一个窗体中显示 Markdown、图片和有声短视频。可编辑 response.json，替换文本、图片或视频。 |
| examples/ai-response/airesponse.lpi | 按 F9 打开离线结果窗口，查看 Pascal 文本和 PNG 附件生成的请求片段数，以及模拟响应解析出的 Markdown、图片和视频地址。无需 API Key。 |

组件包位于 components/freedelphicontrols.lpk。媒体样例采用 macOS 原生 AVKit。保留 components 和 examples 的相对位置，以便编译器找到组件源码。

### 测试 AI 请求

编译 airesponse.lpi 后，在 examples/ai-response 目录运行 `python3 check_http.py`。脚本启动本机 HTTP 服务，核对请求的模型、鉴权头、文本和图片字节，再验证 Pascal 程序能输出中文响应。

连接 ZenMux 时，通过标准输入提供该应用自己的密钥，运行 `lib/airesponse https://zenmux.ai/api/v1/chat/completions openai/gpt-6.2-sol`。该操作会将样例源文件和测试图片发送给所选模型。TFDAIRequest.Send 是同步调用，GUI 项目应在工作线程中执行。

### AI 环境组件

在窗体放置 TFDAIEnvironment 和 TFDAIRequest，把请求的 Environment 指向环境组件。多个请求可共用同一配置。BaseURL 填 API 根地址（默认 https://zenmux.ai/api/v1），Model 填模型标识。调用 SendConfigured 时组件会自动拼接聊天接口路径。

每个环境组件独立保存自己的 BaseURL、Model 和运行时 APIKey。使用密码输入框给 APIKey 赋值；缺少密钥时会提示输入。密钥不会写入窗体文件。

编译 ai-response 后，运行 `lib/airesponse --probe openai/gpt-6.2-sol` 可通过环境组件发送最小文本请求。命令从标准输入读取一行独立密钥，只发送一句测试提示。

### 流式传输和渲染

TFDAIStream 使用 AI 环境组件发起异步 SSE 请求。OnDelta 在主线程逐段收到正文，OnComplete 和 OnError 分别处理结束与异常。将增量传给 TFDStreamingMarkdownView.Append，即可在接收过程中渲染。渲染器以 40 毫秒为间隔合并连续更新。请求结束或取消时调用 Flush 显示最后一段。

编译 streamchat.lpi 后，在 examples/streaming-chat 下运行 `python3 check_stream.py`，可在本地复现跨分片的中文和 Markdown 渲染。运行 `lib/streamchat --probe` 会从标准输入读取独立密钥并发送简短的流式测试请求。

### 网络接收

请求和响应共用 macOS 网络会话，跟随系统路由（包括 VPN）。设置 http_proxy、https_proxy 或 all_proxy 时，组件支持 HTTP 转发或 CONNECT 代理及 SOCKS5 代理；no_proxy 可指定主机或域名后缀。建立代理连接失败时，组件会尝试系统路由一次。收到 HTTP 响应、已开始接收数据或请求已取消后，不会重发生成请求。远端图片和通过代理获取的短视频也使用共享下载逻辑。

编译 ai-response 和 streaming-chat 后，运行 `python3 examples/streaming-chat/check_proxy.py` 可分别通过本机 HTTP 和 SOCKS5 服务检查普通响应、SSE 分段接收、代理绕过以及 HTTP 拒绝后的行为。
