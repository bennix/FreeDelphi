# AI 工具调用 / AI tool calling

完整解压 ZIP，在 FreeDelphi 打开下列任一 .lpi，按 F9。输入应用自己的 ZenMux API Key，可以修改 Base URL、模型和需求。点击 Run 后，窗口显示每次本地工具实际返回的结果以及模型的最终答复。输入的密钥只保存在本次运行的内存中。

| 工程 | 默认需求与产物 |
| --- | --- |
| ai-tool-data/tooldata.lpi | 生成六个月的模拟销售数据。本地 Pascal 代码写入 dataset.csv，计算总和、均值和最大值，生成可离线打开的 HTML 柱状图。支持负值和零值。 |
| ai-tool-system/toolsystem.lpi | 查询 macOS 版本和 CPU 架构。工具用固定参数运行 sw_vers 和 uname，并把标准输出按调用 ID 回传。 |
| ai-tool-pdf/toolpdf.lpi | 生成英文水循环报告。程序将模型提供的标题和段落作为文本写入固定 LaTeX 模板，调用本机 pdfLaTeX，保留 report.tex 和 report.pdf。需要 MacTeX、BasicTeX 或 PATH 中可用的 pdflatex；本例支持可打印 ASCII 正文。 |

图表和 PDF 可通过「打开结果」按钮查看。每次生成使用独立的 Documents/FreeDelphi Tool Examples 子目录。

## Connect the components

Place one TFDAIEnvironment and one TFDAIRequest on the form or a shared data module. Bind Request.Environment to Environment and set the API key at runtime. Assign Session.Request to the same Request. Streams, image generators and tool sessions can share it across forms. Add one TFDAITool per local operation. Set its Session, ToolName, Description and Parameters (a JSON object schema), then bind OnExecute. The handler receives a borrowed JSON object, validates its fields, and assigns the tool result to Value. Raising an exception returns an error to the model. Only include exception details suitable for the model.

Call Session.Run(prompt) from a worker thread. Both the synchronous request and handlers run on the calling thread. Keep the session, environment and tools alive and their configuration fixed until Run returns. Each Run starts a fresh conversation. Multiple tool calls in a response execute in order. MaxRounds bounds successive tool rounds (default six), with up to 32 calls per response. Use a model and endpoint that implement Chat Completions function tools. No streaming is required by these examples.

After building, run python3 examples/ai-tool-system/check_tools.py for local protocol tests. Each example executable also accepts --probe and reads its API key from standard input, using the same worker and tools as the GUI.
