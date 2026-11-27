unit ChartOptions;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, Spin,
  IniPropStorage, ColorBox, TAGraph, TACustomSource, TAChartUtils;

type

  { TChartOptionsForm }

  TChartOptionsForm = class(TForm)
    Button1: TButton;
    AtDataOnly: TCheckBox;
    ExponentMarks: TCheckBox;
    GChartBGColor: TColorBox;
    IniPropStorage2: TIniPropStorage;
    Label4: TLabel;
    Label5: TLabel;
    LogBase: TFloatSpinEdit;
    YInvertedChk: TCheckBox;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    RangeMax: TFloatSpinEdit;
    RangeMin: TFloatSpinEdit;
    UseRangeChk: TCheckBox;
    LogarithmicChk: TCheckBox;
    IntervalCount: TSpinEdit;
    procedure AtDataOnlyChange(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure ExponentMarksChange(Sender: TObject);
    procedure FormActivate(Sender: TObject);
    procedure FormPaint(Sender: TObject);
    procedure GChartBGColorChange(Sender: TObject);
    procedure IntervalCountChange(Sender: TObject);
    procedure LogarithmicChkChange(Sender: TObject);
    procedure LogBaseChange(Sender: TObject);
    procedure RangeMaxChange(Sender: TObject);
    procedure RangeMinChange(Sender: TObject);
    procedure UseRangeChkChange(Sender: TObject);
    procedure YInvertedChkChange(Sender: TObject);
  private

  public

  end;

var
  ChartOptionsForm: TChartOptionsForm;

implementation

uses
  Main, ChartUtils;

{$R *.lfm}

{ TChartOptionsForm }

procedure TChartOptionsForm.Button1Click(Sender: TObject);
begin
  Close;
end;

procedure TChartOptionsForm.ExponentMarksChange(Sender: TObject);
begin
  GetChart(SelectedChart).Repaint;
end;

procedure TChartOptionsForm.FormActivate(Sender: TObject);
var Chart : TChart;
    dr    : TDoubleRect;
begin
  Caption:= 'Chart ' + IntToStr(SelectedChart);
  Chart:= GetChart(SelectedChart);
  dr:= Chart.LogicalExtent;
  RangeMin.Value:= dr.a.Y;
  RangeMax.Value:= dr.b.Y;
  ChartOptionsFormActivated:= True;
end;

procedure TChartOptionsForm.FormPaint(Sender: TObject);
var Chart : TChart;
    dr    : TDoubleRect;
begin
  Chart:= GetChart(SelectedChart);
  dr:= Chart.LogicalExtent;
  RangeMin.Value:= dr.a.Y;
  RangeMax.Value:= dr.b.Y;
  ChartOptionsFormActivated:= True;
end;

procedure TChartOptionsForm.GChartBGColorChange(Sender: TObject);
begin
  GetChart(SelectedChart).BackColor:= ChartOptionsForm.GChartBGColor.Selected;
end;

procedure TChartOptionsForm.AtDataOnlyChange(Sender: TObject);
var Chart: TChart;
begin
  Chart:= GetChart(SelectedChart);
  Chart.AxisList[0].Marks.AtDataOnly:= ChartOptionsForm.AtDataOnly.Checked;
end;

procedure TChartOptionsForm.LogarithmicChkChange(Sender: TObject);
var Chart: TChart;
begin
  Chart:= GetChart(SelectedChart);
  GetLogarithmTransform(SelectedChart).Enabled:= LogarithmicChk.Checked;
  GetLogarithmTransform(SelectedChart).Base:= ChartOptionsForm.LogBase.Value;
  if Not LogarithmicChk.Checked then ChartDefaultSettings(Chart)
  else begin
    Chart.AxisList[0].Intervals.Count:= IntervalCount.Value;
    Chart.AxisList[0].Intervals.Options:= [aipUseCount];
    UseRangeChk.Checked:= False;
  end;
end;

procedure TChartOptionsForm.LogBaseChange(Sender: TObject);
var Chart: TChart;
begin
  if (SelectedChart > 0) And (LogBase.Value > 0) And (Not (LogBase.Value = 1)) then begin
    GetLogarithmTransform(SelectedChart).Base:= LogBase.Value;
  end;
end;

procedure TChartOptionsForm.RangeMaxChange(Sender: TObject);
var Chart: TChart;
   dr    : TDoubleRect;
begin
  if (SelectedChart > 0) then begin
    Chart:= GetChart(SelectedChart);
    //Chart.AxisList[0].Range.Max:= RangeMax.Value;
    //Chart.Extent.XMax:= RangeMax.Value;

    dr:= Chart.LogicalExtent;
    dr.b.Y:= RangeMax.Value;
    Chart.LogicalExtent:= dr;

  end;
end;

procedure TChartOptionsForm.RangeMinChange(Sender: TObject);
var Chart: TChart;
   dr    : TDoubleRect;
begin
  if (SelectedChart > 0) then begin
    Chart:= GetChart(SelectedChart);
    //Chart.AxisList[0].Range.Min:= RangeMin.Value;
    //Chart.Extent.XMin:= RangeMin.Value;

    dr:= Chart.LogicalExtent;
    dr.a.Y:= RangeMin.Value;
    Chart.LogicalExtent:= dr;

  end;
end;

procedure TChartOptionsForm.IntervalCountChange(Sender: TObject);
var Chart: TChart;
begin
  if SelectedChart > 0 then begin
    Chart:= GetChart(SelectedChart);
    Chart.AxisList[0].Intervals.Count:= ChartOptionsForm.IntervalCount.Value;
  end;
end;

procedure TChartOptionsForm.UseRangeChkChange(Sender: TObject);
var Chart : TChart;
    dr    : TDoubleRect;
begin
  if ChartOptionsFormActivated then begin
    Chart:= GetChart(SelectedChart);
    dr:= Chart.LogicalExtent;
    RangeMin.Value:= dr.a.Y;
    RangeMax.Value:= dr.b.Y;
    RangeMin.Enabled:= UseRangeChk.Checked;
    RangeMax.Enabled:= UseRangeChk.Checked;
    IntervalCount.Enabled:= UseRangeChk.Checked;
    if UseRangeChk.Checked then Chart.AxisList[0].Intervals.Options:= [aipUseCount]
    else ChartDefaultSettings(Chart);
  end;
end;

procedure TChartOptionsForm.YInvertedChkChange(Sender: TObject);
var Chart: TChart;
begin
  Chart:= GetChart(SelectedChart);
  Chart.AxisList[0].Inverted:= YInvertedChk.Checked;
end;

end.

