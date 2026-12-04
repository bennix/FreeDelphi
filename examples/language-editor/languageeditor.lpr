program LanguageEditor;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Classes, Controls, StdCtrls, SysUtils, SynEdit, SynEditHighlighter,
  SynHighlighterAny, SynHighlighterBat, SynHighlighterCpp, SynHighlighterCss, SynHighlighterDiff, SynHighlighterHTML, SynHighlighterIni, SynHighlighterJava, SynHighlighterJScript, SynHighlighterLFM, SynHighlighterPas, SynHighlighterPerl, SynHighlighterPHP, SynHighlighterPo, SynHighlighterPython, SynHighlighterSQL, SynHighlighterTeX, synhighlighterunixshellscript, SynHighlighterVB, SynHighlighterXML, SynHighlighterMulti;
type
  TWorkshop = class(TForm)
  private
    Choice: TComboBox;
    Editor: TSynEdit;
    Samples: TStringList;
    procedure AddLanguage(const Title: string; Lexer: TSynCustomHighlighter; const Code: string);
    procedure SelectLanguage(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Check;
  end;

procedure TWorkshop.AddLanguage(const Title: string; Lexer: TSynCustomHighlighter; const Code: string);
begin
  Choice.Items.AddObject(Title,Lexer);
  Samples.Add(Code);
end;

constructor TWorkshop.Create(AOwner: TComponent);
var Mixed: TSynMultiSyn;
begin
  inherited CreateNew(AOwner);
  Caption := 'Language highlighter workshop';
  SetBounds(100,100,660,400);
  Samples := TStringList.Create;
  Editor := TSynEdit.Create(Self);
  Editor.Parent := Self;
  Editor.Align := alClient;
  Choice := TComboBox.Create(Self);
  Choice.Parent := Self;
  Choice.Align := alTop;
  Choice.Style := csDropDownList;
  Choice.OnChange := @SelectLanguage;
  AddLanguage('Any', TSynAnySyn.Create(Self), 'stage build');
  AddLanguage('Bat', TSynBatSyn.Create(Self), '@echo off');
  AddLanguage('Cpp', TSynCppSyn.Create(Self), 'int main() { return 0; }');
  AddLanguage('Css', TSynCssSyn.Create(Self), 'body { color: green; }');
  AddLanguage('Diff', TSynDiffSyn.Create(Self), '+added line');
  AddLanguage('HTML', TSynHTMLSyn.Create(Self), '<h1>Welcome</h1>');
  AddLanguage('Ini', TSynIniSyn.Create(Self), '[editor]'+LineEnding+'font=Mono');
  AddLanguage('Java', TSynJavaSyn.Create(Self), 'class Sample { int count = 2; }');
  AddLanguage('JScript', TSynJScriptSyn.Create(Self), 'const sum = (a, b) => a + b;');
  AddLanguage('LFM', TSynLFMSyn.Create(Self), 'object MainForm: TForm'+LineEnding+'  Width = 400'+LineEnding+'end');
  AddLanguage('FreePascal', TSynFreePascalSyn.Create(Self), '{$mode objfpc}'+LineEnding+'begin WriteLn(42) end.');
  AddLanguage('Pas', TSynPasSyn.Create(Self), 'procedure Reset; begin Count := 0 end;');
  AddLanguage('Perl', TSynPerlSyn.Create(Self), 'my $count = 3;');
  AddLanguage('PHP', TSynPHPSyn.Create(Self), '<?php echo 42; ?>');
  AddLanguage('Po', TSynPoSyn.Create(Self), 'msgid "Open"'+LineEnding+'msgstr "打开"');
  AddLanguage('Python', TSynPythonSyn.Create(Self), 'def add(a, b):'+LineEnding+'    return a + b');
  AddLanguage('SQL', TSynSQLSyn.Create(Self), 'select name from books order by name;');
  AddLanguage('TeX', TSynTeXSyn.Create(Self), '\section{Results}');
  AddLanguage('UNIXShellScript', TSynUNIXShellScriptSyn.Create(Self), '#!/bin/sh'+LineEnding+'echo "$PWD"');
  AddLanguage('VB', TSynVBSyn.Create(Self), 'Dim total As Integer');
  AddLanguage('XML', TSynXMLSyn.Create(Self), '<book id="1">Pascal</book>');
  AddLanguage('Multi', TSynMultiSyn.Create(Self), '<script>const value = 42;</script>');
  TSynAnySyn(Choice.Items.Objects[Choice.Items.IndexOf('Any')]).KeyWords.Add('stage');
  Mixed := TSynMultiSyn(Choice.Items.Objects[Choice.Items.IndexOf('Multi')]);
  Mixed.DefaultHighlighter := TSynHTMLSyn(Choice.Items.Objects[Choice.Items.IndexOf('HTML')]);
  with TSynHighlighterMultiScheme(Mixed.Schemes.Add) do begin
    StartExpr := '<script>'; EndExpr := '</script>';
    Highlighter := TSynJScriptSyn(Choice.Items.Objects[Choice.Items.IndexOf('JScript')]);
  end;
  Choice.ItemIndex := Choice.Items.IndexOf('FreePascal');
  SelectLanguage(Self);
end;

destructor TWorkshop.Destroy;
begin
  Samples.Free;
  inherited Destroy;
end;

procedure TWorkshop.SelectLanguage(Sender: TObject);
begin
  Editor.Highlighter := TSynCustomHighlighter(Choice.Items.Objects[Choice.ItemIndex]);
  Editor.Text := Samples[Choice.ItemIndex];
end;

procedure TWorkshop.Check;
var I: Integer; Token: string; Attr: TSynHighlighterAttributes;
begin
  for I := 0 to Choice.Items.Count-1 do begin
    Choice.ItemIndex := I;
    SelectLanguage(Self);
    if not Editor.GetHighlighterAttriAtRowCol(Point(1,1),Token,Attr) or (Token='') or (Attr=nil) then
      raise Exception.Create('Missing token for '+Choice.Text);
  end;
end;

var Window: TWorkshop;
begin
  Application.Initialize;
  Application.CreateForm(TWorkshop,Window);
  if FindCmdLineSwitch('self-test') then begin Window.Show; Window.Check end else Application.Run;
end.
