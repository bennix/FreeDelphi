unit airesponselayout;
{$mode objfpc}{$H+}
interface
uses Forms, StdCtrls;
type
  TAiresponseLayout = class(TForm)
    LayoutOutputView: TMemo;
  end;
var AiresponseWindow: TAiresponseLayout;
implementation
{$R *.lfm}
end.
