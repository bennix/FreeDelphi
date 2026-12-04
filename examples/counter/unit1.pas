unit Unit1;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, Graphics, StdCtrls, ExtCtrls,
  LCLType;

type

  { TForm1 }

  TForm1 = class(TForm)
    Btn0: TButton;
    Btn1: TButton;
    Btn2: TButton;
    Btn3: TButton;
    Btn4: TButton;
    Btn5: TButton;
    Btn6: TButton;
    Btn7: TButton;
    Btn8: TButton;
    Btn9: TButton;
    BtnAdd: TButton;
    BtnBackspace: TButton;
    BtnClear: TButton;
    BtnDecimal: TButton;
    BtnDiv: TButton;
    BtnEquals: TButton;
    BtnMul: TButton;
    BtnPercent: TButton;
    BtnSign: TButton;
    BtnSub: TButton;
    LblDisplay: TLabel;
    LblExpression: TLabel;
    PnlDisplay: TPanel;
    procedure BtnBackspaceClick(Sender: TObject);
    procedure BtnClearClick(Sender: TObject);
    procedure BtnDecimalClick(Sender: TObject);
    procedure BtnEqualsClick(Sender: TObject);
    procedure BtnPercentClick(Sender: TObject);
    procedure BtnSignClick(Sender: TObject);
    procedure DigitButtonClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FormKeyPress(Sender: TObject; var Key: char);
    procedure OperatorButtonClick(Sender: TObject);
  private
    FFormatSettings: TFormatSettings;
    FAccumulator: Double;
    FLastOperand: Double;
    FOperator: Char;
    FLastOperator: Char;
    FCurrentInput: string;
    FWaitingForOperand: Boolean;
    FError: Boolean;
    FErrorMessage: string;
    function FormatNumber(AValue: Double): string;
    function OperatorSymbol(AOp: Char): string;
    function ParseCurrentValue: Double;
    function Calculate(ALeft, ARight: Double; AOp: Char; out AResult: Double): Boolean;
    procedure SetError(const AMessage: string);
    procedure UpdateDisplay;
    procedure ClearAll;
    procedure InputDigit(ADigit: Char);
    procedure InputDecimal;
    procedure InputOperator(AOp: Char);
    procedure DoEquals;
    procedure DoBackspace;
    procedure DoToggleSign;
    procedure DoPercent;
  public

  end;

var
  Form1: TForm1;

implementation

{$R *.lfm}

{ TForm1 }

procedure TForm1.FormCreate(Sender: TObject);
begin
  Application.Title := '计算器';
  FFormatSettings := DefaultFormatSettings;
  FFormatSettings.DecimalSeparator := '.';
  ClearAll;
end;

function TForm1.FormatNumber(AValue: Double): string;
begin
  if AValue = 0 then
    Exit('0');
  Result := FloatToStrF(AValue, ffGeneral, 12, 0, FFormatSettings);
  if Result = '-0' then
    Result := '0';
end;

function TForm1.OperatorSymbol(AOp: Char): string;
begin
  case AOp of
    '+': Result := '+';
    '-': Result := '-';
    '*': Result := '×';
    '/': Result := '÷';
  else
    Result := '';
  end;
end;

function TForm1.ParseCurrentValue: Double;
begin
  if not TryStrToFloat(FCurrentInput, Result, FFormatSettings) then
    Result := 0;
end;

function TForm1.Calculate(ALeft, ARight: Double; AOp: Char; out AResult: Double): Boolean;
begin
  Result := False;
  case AOp of
    '+': AResult := ALeft + ARight;
    '-': AResult := ALeft - ARight;
    '*': AResult := ALeft * ARight;
    '/':
      begin
        if ARight = 0 then
        begin
          SetError('不能除以 0');
          Exit;
        end;
        AResult := ALeft / ARight;
      end;
  else
    AResult := ARight;
  end;
  if IsNan(AResult) or IsInfinite(AResult) then
  begin
    SetError('计算溢出');
    Exit;
  end;
  Result := True;
end;

procedure TForm1.SetError(const AMessage: string);
begin
  FError := True;
  FErrorMessage := AMessage;
  FOperator := #0;
  FLastOperator := #0;
  FWaitingForOperand := True;
  LblExpression.Caption := '';
  UpdateDisplay;
end;

procedure TForm1.UpdateDisplay;
var
  TextToShow: string;
begin
  if FError then
    TextToShow := FErrorMessage
  else
    TextToShow := FCurrentInput;
  if Length(TextToShow) <= 11 then
    LblDisplay.Font.Height := -32
  else if Length(TextToShow) <= 15 then
    LblDisplay.Font.Height := -24
  else
    LblDisplay.Font.Height := -18;
  LblDisplay.Caption := TextToShow;
end;

procedure TForm1.ClearAll;
begin
  FAccumulator := 0;
  FLastOperand := 0;
  FOperator := #0;
  FLastOperator := #0;
  FCurrentInput := '0';
  FWaitingForOperand := True;
  FError := False;
  FErrorMessage := '';
  LblExpression.Caption := '';
  UpdateDisplay;
end;

procedure TForm1.InputDigit(ADigit: Char);
begin
  if FError then
    ClearAll;
  if FWaitingForOperand then
  begin
    FCurrentInput := ADigit;
    FWaitingForOperand := False;
    if FOperator = #0 then
    begin
      FLastOperator := #0;
      FLastOperand := 0;
      LblExpression.Caption := '';
    end;
  end
  else
  begin
    if Length(FCurrentInput) >= 16 then
      Exit;
    if FCurrentInput = '0' then
      FCurrentInput := ADigit
    else if FCurrentInput = '-0' then
      FCurrentInput := '-' + ADigit
    else
      FCurrentInput := FCurrentInput + ADigit;
  end;
  UpdateDisplay;
end;

procedure TForm1.InputDecimal;
begin
  if FError then
    ClearAll;
  if FWaitingForOperand then
  begin
    FCurrentInput := '0.';
    FWaitingForOperand := False;
    if FOperator = #0 then
    begin
      FLastOperator := #0;
      FLastOperand := 0;
      LblExpression.Caption := '';
    end;
  end
  else if Pos('.', FCurrentInput) = 0 then
    FCurrentInput := FCurrentInput + '.';
  UpdateDisplay;
end;

procedure TForm1.InputOperator(AOp: Char);
var
  CurrentVal, Res: Double;
begin
  if FError then
    Exit;
  CurrentVal := ParseCurrentValue;
  if (FOperator <> #0) and (not FWaitingForOperand) then
  begin
    if not Calculate(FAccumulator, CurrentVal, FOperator, Res) then
      Exit;
    FAccumulator := Res;
    FCurrentInput := FormatNumber(FAccumulator);
  end
  else
    FAccumulator := CurrentVal;
  FOperator := AOp;
  FLastOperator := #0;
  FWaitingForOperand := True;
  LblExpression.Caption := FormatNumber(FAccumulator) + ' ' + OperatorSymbol(FOperator);
  UpdateDisplay;
end;

procedure TForm1.DoEquals;
var
  LeftVal, RightVal, Res: Double;
  LeftStr, RightStr: string;
  Op: Char;
begin
  if FError then
    Exit;
  if FOperator <> #0 then
  begin
    RightVal := ParseCurrentValue;
    LeftStr := FormatNumber(FAccumulator);
    RightStr := FormatNumber(RightVal);
    Op := FOperator;
    if not Calculate(FAccumulator, RightVal, Op, Res) then
      Exit;
    LblExpression.Caption := LeftStr + ' ' + OperatorSymbol(Op) + ' ' + RightStr + ' =';
    FAccumulator := Res;
    FLastOperand := RightVal;
    FLastOperator := Op;
    FOperator := #0;
    FCurrentInput := FormatNumber(Res);
    FWaitingForOperand := True;
    UpdateDisplay;
  end
  else if FLastOperator <> #0 then
  begin
    LeftVal := ParseCurrentValue;
    if not Calculate(LeftVal, FLastOperand, FLastOperator, Res) then
      Exit;
    LblExpression.Caption := FormatNumber(LeftVal) + ' ' + OperatorSymbol(FLastOperator) + ' ' +
      FormatNumber(FLastOperand) + ' =';
    FAccumulator := Res;
    FCurrentInput := FormatNumber(Res);
    FWaitingForOperand := True;
    UpdateDisplay;
  end;
end;

procedure TForm1.DoBackspace;
begin
  if FError then
  begin
    ClearAll;
    Exit;
  end;
  if FWaitingForOperand then
    Exit;
  if Length(FCurrentInput) > 1 then
  begin
    Delete(FCurrentInput, Length(FCurrentInput), 1);
    if (FCurrentInput = '-') or (FCurrentInput = '-0') then
      FCurrentInput := '0';
  end
  else
    FCurrentInput := '0';
  UpdateDisplay;
end;

procedure TForm1.DoToggleSign;
begin
  if FError then
    Exit;
  if FCurrentInput = '0' then
    Exit;
  if (Length(FCurrentInput) > 0) and (FCurrentInput[1] = '-') then
    Delete(FCurrentInput, 1, 1)
  else
    FCurrentInput := '-' + FCurrentInput;
  if (FOperator = #0) and FWaitingForOperand then
    FAccumulator := ParseCurrentValue;
  UpdateDisplay;
end;

procedure TForm1.DoPercent;
var
  Val: Double;
begin
  if FError then
    Exit;
  Val := ParseCurrentValue;
  if (FOperator = '+') or (FOperator = '-') then
    Val := FAccumulator * Val / 100.0
  else
    Val := Val / 100.0;
  if IsNan(Val) or IsInfinite(Val) then
  begin
    SetError('计算溢出');
    Exit;
  end;
  FCurrentInput := FormatNumber(Val);
  FWaitingForOperand := False;
  UpdateDisplay;
end;

procedure TForm1.DigitButtonClick(Sender: TObject);
begin
  if Sender is TButton then
    InputDigit(Chr(Ord('0') + TButton(Sender).Tag));
end;

procedure TForm1.OperatorButtonClick(Sender: TObject);
begin
  if Sender = BtnAdd then
    InputOperator('+')
  else if Sender = BtnSub then
    InputOperator('-')
  else if Sender = BtnMul then
    InputOperator('*')
  else if Sender = BtnDiv then
    InputOperator('/');
end;

procedure TForm1.BtnDecimalClick(Sender: TObject);
begin
  InputDecimal;
end;

procedure TForm1.BtnEqualsClick(Sender: TObject);
begin
  DoEquals;
end;

procedure TForm1.BtnClearClick(Sender: TObject);
begin
  ClearAll;
end;

procedure TForm1.BtnBackspaceClick(Sender: TObject);
begin
  DoBackspace;
end;

procedure TForm1.BtnSignClick(Sender: TObject);
begin
  DoToggleSign;
end;

procedure TForm1.BtnPercentClick(Sender: TObject);
begin
  DoPercent;
end;

procedure TForm1.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  case Key of
    VK_RETURN:
      begin
        DoEquals;
        Key := 0;
      end;
    VK_BACK:
      begin
        DoBackspace;
        Key := 0;
      end;
    VK_ESCAPE, VK_DELETE:
      begin
        ClearAll;
        Key := 0;
      end;
  end;
end;

procedure TForm1.FormKeyPress(Sender: TObject; var Key: char);
begin
  case Key of
    '0'..'9':
      begin
        InputDigit(Key);
        Key := #0;
      end;
    '.':
      begin
        InputDecimal;
        Key := #0;
      end;
    '+', '-', '*', '/':
      begin
        InputOperator(Key);
        Key := #0;
      end;
    '%':
      begin
        DoPercent;
        Key := #0;
      end;
    '=':
      begin
        DoEquals;
        Key := #0;
      end;
    'c', 'C':
      begin
        ClearAll;
        Key := #0;
      end;
    #8, #13, #27:
      Key := #0;
  end;
end;

end.
