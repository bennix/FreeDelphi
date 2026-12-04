program HelpBrowser;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, Classes, SysUtils, StdCtrls, ActnList, StdActns, Menus;
type
  TGuide = class(TForm)
  private
    Query: TEdit;
    Body: TMemo;
    HelpMenu: TMenuItem;
    procedure ShowHelp(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    procedure Check;
  end;

const
  Topics: array[0..2] of string = ('Form designer','Code editor','Compiler');
  Articles: array[0..2] of string = (
    'Place a button from the palette on a form. Double-click it to write its click handler.',
    'Open a Pascal unit and press Command+I to request completion at the cursor.',
    'Open a project and choose Run to compile its main program and start the executable.');

constructor TGuide.Create(AOwner: TComponent);
var Main: TMainMenu; Actions: TActionList;
  procedure AddHelp(Action: THelpAction; const Title: string);
  var Item: TMenuItem;
  begin
    Action.Caption := Title;
    Action.ActionList := Actions;
    Action.OnExecute := @ShowHelp;
    Item := TMenuItem.Create(Main);
    Item.Action := Action;
    HelpMenu.Add(Item);
  end;
begin
  inherited CreateNew(AOwner);
  Caption := 'FreeDelphi | Offline help';
  SetBounds(120,120,600,340);
  Main := TMainMenu.Create(Self);
  Menu := Main;
  Actions := TActionList.Create(Self);
  HelpMenu := TMenuItem.Create(Main);
  HelpMenu.Caption := 'Guide';
  Main.Items.Add(HelpMenu);
  AddHelp(THelpContents.Create(Self),'Contents');
  AddHelp(THelpTopicSearch.Create(Self),'Search topics');
  AddHelp(THelpContextAction.Create(Self),'Help for this field');
  AddHelp(THelpOnHelp.Create(Self),'Using help');
  AddHelp(THelpAction.Create(Self),'About this guide');
  Query := TEdit.Create(Self);
  Query.Parent := Self;
  Query.Align := alTop;
  Query.TextHint := 'Type a topic and choose Guide > Search topics';
  Query.HelpKeyword := 'topic search';
  Body := TMemo.Create(Self);
  Body.Parent := Self;
  Body.Align := alClient;
  Body.ReadOnly := True;
  HelpMenu.Items[0].Click;
end;

procedure TGuide.ShowHelp(Sender: TObject);
var I: Integer; Needle: string;
begin
  Body.Clear;
  if Sender is THelpContents then begin
    for I := Low(Topics) to High(Topics) do Body.Lines.Add(Topics[I]);
  end else if Sender is THelpTopicSearch then begin
    Needle := LowerCase(Trim(Query.Text));
    for I := Low(Topics) to High(Topics) do
      if (Needle = '') or (Pos(Needle,LowerCase(Topics[I]+' '+Articles[I])) > 0) then begin
        Body.Lines.Add(Topics[I]);
        Body.Lines.Add(Articles[I]);
      end;
    if Body.Lines.Count = 0 then Body.Lines.Add('No matching topics.');
  end else if Sender is THelpContextAction then begin
    if ActiveControl = Query then Body.Lines.Add('Topic search: enter words from a title or article.')
    else Body.Lines.Add('Article viewer: use the Guide menu to browse or search.');
  end else if Sender is THelpOnHelp then
    Body.Lines.Add('Start with Contents, or type a word and select Search topics.')
  else Body.Lines.Add('FreeDelphi offline guide: three bundled articles.');
end;

procedure TGuide.Check;
begin
  HelpMenu.Items[0].Click;
  if Body.Lines.Count <> 3 then Halt(1);
  Query.Text := 'completion';
  HelpMenu.Items[1].Click;
  if (Body.Lines.Count <> 2) or (Body.Lines[0] <> 'Code editor') then Halt(2);
  Query.SetFocus;
  HelpMenu.Items[2].Click;
  if Pos('Topic search:',Body.Text) <> 1 then Halt(3);
  HelpMenu.Items[3].Click;
  if Pos('Start with Contents',Body.Text) <> 1 then Halt(4);
  HelpMenu.Items[4].Click;
  if Pos('three bundled articles',Body.Text) = 0 then Halt(5);
end;

var Window: TGuide;
begin
  Application.Initialize;
  Application.CreateForm(TGuide,Window);
  if FindCmdLineSwitch('self-test') then begin Window.Show; Window.Check end
  else Application.Run;
end.
