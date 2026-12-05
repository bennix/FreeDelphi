unit tooldataform;
{$mode objfpc}{$H+}
interface
uses Classes, Forms, StdCtrls, ToolDemo, FDAI;
type
  TDataForm = class(TForm)
    Environment: TFDAIEnvironment;
    Request: TFDAIRequest;
    KeyEdit, BaseEdit, ModelEdit, PromptEdit: TEdit;
    RunButton, OpenButton: TButton;
    Output: TMemo;
    procedure FormCreate(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure RunClick(Sender: TObject);
    procedure OpenClick(Sender: TObject);
  private
    Controller: TToolController;
  end;
var DataForm: TDataForm;
implementation
uses ToolWork;
{$R *.lfm}

procedure TDataForm.FormCreate(Sender: TObject);
begin
  Controller := TToolController.Create(Self);
  BaseEdit.Text := Environment.BaseURL;
  ModelEdit.Text := Environment.Model;
end;

procedure TDataForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  CanClose := Controller.Idle;
end;

procedure TDataForm.RunClick(Sender: TObject);
begin
  Controller.Start(Request, dkData, KeyEdit.Text, BaseEdit.Text, ModelEdit.Text,
    PromptEdit.Text, RunButton, OpenButton, Output);
end;

procedure TDataForm.OpenClick(Sender: TObject);
begin
  Controller.OpenResult;
end;
end.
