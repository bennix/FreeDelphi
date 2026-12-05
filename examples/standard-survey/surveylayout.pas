unit surveylayout;
{$mode objfpc}{$H+}
interface
uses Forms, StdCtrls, ExtCtrls;
type
  TSurveyLayout = class(TForm)
    LayoutHeader: TPanel;
    LayoutPrompt: TLabel;
    LayoutParticipant: TEdit;
    LayoutLanguage: TComboBox;
    LayoutNewsletter: TCheckBox;
    LayoutSubmit: TButton;
    LayoutSubmissions: TListBox;
  end;
var SurveyWindow: TSurveyLayout;
implementation
{$R *.lfm}
end.
