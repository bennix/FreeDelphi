unit toolsystemform;
{$mode objfpc}{$H+}
interface
uses Classes, Forms, StdCtrls, ToolDemo, FDAI;
type
  TSystemForm = class(TForm)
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
var SystemForm: TSystemForm;
implementation
uses ToolWork;
{$R *.lfm}

procedure TSystemForm.FormCreate(Sender: TObject);
begin
  Controller := TToolController.Create(Self);
  BaseEdit.Text := Environment.BaseURL;
  ModelEdit.Text := Environment.Model;
end;

procedure TSystemForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  CanClose := Controller.Idle;
end;

procedure TSystemForm.RunClick(Sender: TObject);
begin
  Controller.Start(Request, dkSystem, KeyEdit.Text, BaseEdit.Text, ModelEdit.Text,
    PromptEdit.Text, RunButton, OpenButton, Output);
end;

procedure TSystemForm.OpenClick(Sender: TObject);
begin
  Controller.OpenResult;
end;
end.
