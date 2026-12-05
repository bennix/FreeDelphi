unit toolpdfform;
{$mode objfpc}{$H+}
interface
uses Classes, Forms, StdCtrls, ToolDemo, FDAI;
type
  TPdfForm = class(TForm)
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
var PdfForm: TPdfForm;
implementation
uses ToolWork;
{$R *.lfm}

procedure TPdfForm.FormCreate(Sender: TObject);
begin
  Controller := TToolController.Create(Self);
  BaseEdit.Text := Environment.BaseURL;
  ModelEdit.Text := Environment.Model;
end;

procedure TPdfForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  CanClose := Controller.Idle;
end;

procedure TPdfForm.RunClick(Sender: TObject);
begin
  Controller.Start(Request, dkPDF, KeyEdit.Text, BaseEdit.Text, ModelEdit.Text,
    PromptEdit.Text, RunButton, OpenButton, Output);
end;

procedure TPdfForm.OpenClick(Sender: TObject);
begin
  Controller.OpenResult;
end;
end.
