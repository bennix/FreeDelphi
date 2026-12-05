program bluesky;
{$mode objfpc}{$H+}
uses Interfaces, DemoChat;
begin
  RunDemo('天空为什么是蓝的？', 'openai/gpt-6.1-sol',
    '天空为什么是蓝的？请用中文 Markdown，以小标题和列表解释瑞利散射，并说明日落为什么偏红。', False);
end.
