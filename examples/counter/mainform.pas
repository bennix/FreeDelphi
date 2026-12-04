unit MainForm;
{$mode objfpc}{$H+}
interface
uses Classes, Forms, StdCtrls, SysUtils;
type
  TCounterForm = class(TForm)
    CountLabel: TLabel;
    AddButton: TButton;
    procedure AddButtonClick(Sender: TObject);
  private
    FCount: Integer;
  end;
var
  CounterForm: TCounterForm;
implementation
{$R *.lfm}
procedure TCounterForm.AddButtonClick(Sender: TObject);
begin
  Inc(FCount);
  CountLabel.Caption := Format('计数：%d', [FCount]);
end;
end.
