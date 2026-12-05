# 三个 ZenMux 组件工程

完整解压 ZIP，保留 components 和 examples 的相对位置，在 FreeDelphi 打开对应的 .lpi，按 F9。

| 工程 | 默认操作 |
| --- | --- |
| kitten-art/kittenart.lpi | 输入应用自己的 API Key，点击「画一只小猫」。openai/gpt-image-2.5-flare 返回图片后，可保存为 PNG。 |
| blue-sky/bluesky.lpi | 点击 Send，openai/gpt-6.1-sol 回答「天空为什么是蓝的？」，Markdown 随回复逐段渲染。Stop 停止接收。 |
| kitten-vision/kittenvision.lpi | 窗体预载第一例实际生成的小猫，也可选择自己的 PNG/JPEG。点击 Send，将图片与问题一起发送给 openai/gpt-6.1-sol，流式显示描述。 |

每个应用独立接收 API Key 和 Base URL。默认地址为 https://zenmux.ai/api/v1。真实调用使用所填账号的额度。程序不保存输入的密钥。

配图随工程离线提供：kitten-art/assets/kitten.png 是绘图模型的原图；kitten-vision/assets/kitten.jpg 是同一张图的上传版本；blue-sky/assets/daylight.jpg 是 AI 生成的日间蓝天配图，仅供观察。天空问答向模型发送文字问题。
