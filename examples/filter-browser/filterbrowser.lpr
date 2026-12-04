program FilterBrowser;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Classes, Controls, StdCtrls, ComCtrls, SysUtils,
  ListFilterEdit, TreeFilterEdit, ExtendedNotebook;
type
  TBrowser = class(TForm)
  private
    Tabs: TExtendedNotebook;
    List: TListBox;
    Tree: TTreeView;
    ListFilter: TListFilterEdit;
    TreeFilter: TTreeFilterEdit;
    Root: TTreeNode;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Check;
  end;

constructor TBrowser.Create(AOwner: TComponent);
var Page: TTabSheet; Branch: TTreeFilterBranch; S: string;
begin
  inherited CreateNew(AOwner);
  Caption := 'FreeDelphi | Component finder';
  SetBounds(150,150,520,380);
  Tabs := TExtendedNotebook.Create(Self);
  Tabs.Parent := Self;
  Tabs.Align := alClient;
  Page := TTabSheet.Create(Self);
  Page.PageControl := Tabs;
  Page.Caption := 'List';
  List := TListBox.Create(Self);
  List.Parent := Page;
  List.Align := alClient;
  ListFilter := TListFilterEdit.Create(Self);
  ListFilter.Parent := Page;
  ListFilter.Align := alTop;
  ListFilter.TextHint := 'Filter components';
  ListFilter.FilteredListbox := List;
  Page := TTabSheet.Create(Self);
  Page.PageControl := Tabs;
  Page.Caption := 'Tree';
  Tree := TTreeView.Create(Self);
  Tree.Parent := Page;
  Tree.Align := alClient;
  TreeFilter := TTreeFilterEdit.Create(Self);
  TreeFilter.Parent := Page;
  TreeFilter.Align := alTop;
  TreeFilter.TextHint := 'Filter tree nodes';
  TreeFilter.FilteredTreeview := Tree;
  Root := Tree.Items.Add(nil,'Installed components');
  Branch := TreeFilter.GetCleanBranch(Root);
  for S in ['TButton','TMemo','TLabel'] do begin
    ListFilter.Items.Add(S);
    Branch.AddNodeData(S,nil);
  end;
  ListFilter.InvalidateFilter;
  Branch.InvalidateBranch;
  TreeFilter.InvalidateFilter;
  Root.Expand(False);
  Tabs.ActivePageIndex := 0;
end;

procedure TBrowser.Check;
begin
  ListFilter.Filter := 'Memo';
  Application.Idle(False);
  if (List.Items.Count <> 1) or (List.Items[0] <> 'TMemo') then
    raise Exception.Create('List filter did not select TMemo');
  Tabs.ActivePageIndex := 1;
  TreeFilter.Filter := 'Label';
  Application.Idle(False);
  if (Root.Count <> 1) or (Root.Items[0].Text <> 'TLabel') then
    raise Exception.Create('Tree filter did not select TLabel');
end;

var Window: TBrowser;
begin
  Application.Initialize;
  try
    Application.CreateForm(TBrowser,Window);
    if FindCmdLineSwitch('self-test') then begin
      Window.Show;
      Window.Check;
    end else Application.Run;
  except
    on E: Exception do begin WriteLn(StdErr,E.Message); Halt(1) end;
  end;
end.
