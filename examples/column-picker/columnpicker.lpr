program ColumnPicker;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Classes, Controls, SysUtils, Menus, laz.VirtualTrees, laz.VTHeaderPopup;
type
  TCatalog = class(TForm)
  private
    Tree: TLazVirtualStringTree;
    ColumnMenu: TLazVTHeaderPopupMenu;
    procedure Cell(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
      TextType: TVSTTextType; var CellText: string);
    procedure CheckMenu(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    procedure Check;
  end;
const
  Headers: array[0..1] of string = ('File','Format');
  Rows: array[0..1,0..1] of string = (('Landscape','PNG'),('Trailer','MP4'));

constructor TCatalog.Create(AOwner: TComponent);
var Title: string;
begin
  inherited CreateNew(AOwner);
  Caption := 'Media catalog | Right-click a column heading';
  SetBounds(100,100,520,310);
  Tree := TLazVirtualStringTree.Create(Self);
  Tree.Parent := Self;
  Tree.Align := alClient;
  Tree.Header.Options := Tree.Header.Options + [hoVisible];
  for Title in Headers do
    with Tree.Header.Columns.Add do begin Text := Title; Width := 180 end;
  Tree.OnGetText := @Cell;
  Tree.RootNodeCount := Length(Rows);
  ColumnMenu := TLazVTHeaderPopupMenu.Create(Self);
  Tree.Header.PopupMenu := ColumnMenu;
end;

procedure TCatalog.Cell(Sender: TBaseVirtualTree; Node: PVirtualNode; Column: TColumnIndex;
  TextType: TVSTTextType; var CellText: string);
begin
  if Column in [0,1] then CellText := Rows[Node^.Index,Column];
end;

procedure TCatalog.CheckMenu(Sender: TObject);
begin
  if (ColumnMenu.Items.Count <> 2) or (ColumnMenu.Items[1].Caption <> Headers[1]) then Halt(1);
  ColumnMenu.Items[1].Click;
  { Clear the test menu before LCL starts native mouse tracking. }
  ColumnMenu.Items.Clear;
end;

procedure TCatalog.Check;
begin
  ColumnMenu.PopupComponent := Tree;
  ColumnMenu.OnPopup := @CheckMenu;
  ColumnMenu.Popup(0,0);
  if coVisible in Tree.Header.Columns[1].Options then Halt(1);
  ColumnMenu.Popup(0,0);
  if not (coVisible in Tree.Header.Columns[1].Options) then Halt(1);
end;

var Window: TCatalog;
begin
  Application.Initialize;
  Application.CreateForm(TCatalog,Window);
  if FindCmdLineSwitch('self-test') then Window.Check else Application.Run;
end.
