program tooldata;
{$mode objfpc}{$H+}
uses cthreads, Interfaces, ToolDemo, ToolWork;
begin
  RunDemo(dkData,'Dataset and chart','生成一组包含六个月份的模拟销售额，计算均值，绘制柱状图。');
end.
