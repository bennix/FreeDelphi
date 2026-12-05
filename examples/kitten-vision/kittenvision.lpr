program kittenvision;
{$mode objfpc}{$H+}
uses Interfaces, DemoChat;
begin
  RunDemo('看图描述小猫', 'openai/gpt-6.1-sol',
    '请观察这张图片，用中文 Markdown 描述小猫的毛色、姿势和周围环境。只描述图中可见的细节。', True);
end.
