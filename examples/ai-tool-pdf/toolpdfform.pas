unit toolpdfform;
{$mode objfpc}{$H+}
interface
uses Classes, Forms, StdCtrls, ToolDemo;
type
  TPdfForm = class(TForm)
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
end;

procedure TPdfForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  CanClose := Controller.Idle;
end;

procedure TPdfForm.RunClick(Sender: TObject);
begin
  Controller.Start(dkPDF, KeyEdit.Text, BaseEdit.Text, ModelEdit.Text,
    PromptEdit.Text, RunButton, OpenButton, Output);
end;

procedure TPdfForm.OpenClick(Sender: TObject);
begin
  Controller.OpenResult;
end;
end.
