unit airesponselayout;
{$mode objfpc}{$H+}
interface
uses Forms, StdCtrls, FDAI;
type
  TAiresponseLayout = class(TForm)
    Environment: TFDAIEnvironment;
    Request: TFDAIRequest;
    LayoutOutputView: TMemo;
  end;
var AiresponseWindow: TAiresponseLayout;
implementation
{$R *.lfm}
end.
