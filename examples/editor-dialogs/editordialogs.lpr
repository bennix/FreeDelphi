program EditorDialogs;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, Classes, SysUtils, StdCtrls, ExtCtrls,
  Dialogs, ExtDlgs, LazUTF8, Graphics;

type
  TEditor = class(TForm)
  private
    Memo: TMemo;
    FindBox: TFindDialog;
    ReplaceBox: TReplaceDialog;
    DateBox: TCalendarDialog;
    ConfirmBox: TTaskDialog;
    ExportBox: TSavePictureDialog;
    procedure Command(Sender: TObject);
    procedure FindText(Sender: TObject);
    procedure ReplaceText(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
  end;

constructor TEditor.Create(AOwner: TComponent);
const Captions: array[0..4] of string = ('Find', 'Replace', 'Insert date', 'Clear', 'Export PNG');
var Bar: TPanel; B: TButton; I: Integer;
begin
  inherited CreateNew(AOwner);
  Caption := 'FreeDelphi | Editor dialogs';
  SetBounds(120, 120, 620, 400);
  Bar := TPanel.Create(Self);
  Bar.Parent := Self;
  Bar.Align := alTop;
  Bar.Height := 48;
  for I := Low(Captions) to High(Captions) do begin
    B := TButton.Create(Self);
    B.Parent := Bar;
    B.SetBounds(8 + 116 * I, 8, 108, 30);
    B.Caption := Captions[I];
    B.Tag := I;
    B.OnClick := @Command;
  end;
  Memo := TMemo.Create(Self);
  Memo.Parent := Self;
  Memo.Align := alClient;
  Memo.Text := 'Find this note, replace a word, or insert a date.';
  FindBox := TFindDialog.Create(Self);
  FindBox.Options := [frDown, frMatchCase, frHideMatchCase, frHideWholeWord, frHideUpDown, frHideEntireScope];
  FindBox.OnFind := @FindText;
  ReplaceBox := TReplaceDialog.Create(Self);
  ReplaceBox.Options := FindBox.Options + [frHidePromptOnReplace];
  ReplaceBox.OnFind := @FindText;
  ReplaceBox.OnReplace := @ReplaceText;
  DateBox := TCalendarDialog.Create(Self);
  ConfirmBox := TTaskDialog.Create(Self);
  ConfirmBox.Title := 'Clear this note?';
  ConfirmBox.CommonButtons := [tcbYes, tcbNo];
  ExportBox := TSavePictureDialog.Create(Self);
  ExportBox.Filter := 'PNG image|*.png';
  ExportBox.DefaultExt := 'png';
end;

procedure TEditor.FindText(Sender: TObject);
var Term: string; Index: Integer;
begin
  Term := TFindDialog(Sender).FindText;
  if Term = '' then Exit;
  Index := UTF8Pos(Term, Memo.Text, Memo.SelStart + Memo.SelLength + 1);
  if Index = 0 then Index := UTF8Pos(Term, Memo.Text);
  if Index > 0 then begin
    Memo.SelStart := Index - 1;
    Memo.SelLength := UTF8Length(Term);
  end;
end;

procedure TEditor.ReplaceText(Sender: TObject);
begin
  if ReplaceBox.FindText = '' then Exit;
  if frReplaceAll in ReplaceBox.Options then
    Memo.Text := StringReplace(Memo.Text, ReplaceBox.FindText, ReplaceBox.ReplaceText, [rfReplaceAll])
  else begin
    if Memo.SelText <> ReplaceBox.FindText then FindText(Sender);
    if Memo.SelText = ReplaceBox.FindText then Memo.SelText := ReplaceBox.ReplaceText;
  end;
end;

procedure TEditor.Command(Sender: TObject);
var Picture: TPortableNetworkGraphic; Bitmap: TBitmap;
begin
  case TButton(Sender).Tag of
    0: FindBox.Execute;
    1: ReplaceBox.Execute;
    2: if DateBox.Execute then Memo.SelText := DateToStr(DateBox.Date);
    3: if ConfirmBox.Execute and (ConfirmBox.ModalResult = mrYes) then Memo.Clear;
    4: if ExportBox.Execute then begin
      Bitmap := TBitmap.Create;
      Picture := TPortableNetworkGraphic.Create;
      try
        Bitmap.SetSize(Memo.Width, Memo.Height);
        Memo.PaintTo(Bitmap.Canvas, 0, 0);
        Picture.Assign(Bitmap);
        Picture.SaveToFile(ExportBox.FileName);
      finally
        Picture.Free;
        Bitmap.Free;
      end;
    end;
  end;
end;

var Window: TEditor;
begin
  Application.Initialize;
  Application.CreateForm(TEditor, Window);
  if FindCmdLineSwitch('self-test') then begin
    Window.Show;
    Window.Memo.Text := '查找 note';
    Window.FindBox.FindText := 'note';
    Window.FindText(Window.FindBox);
    if Window.Memo.SelText <> 'note' then Halt(1);
    Window.ReplaceBox.FindText := 'note';
    Window.ReplaceBox.ReplaceText := 'document';
    Window.ReplaceText(Window.ReplaceBox);
    if Pos('document', Window.Memo.Text) = 0 then Halt(2);
  end else Application.Run;
end.
