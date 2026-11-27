unit LimitsForm;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, Spin,
  LineSerieUtils, ChartUtils,  UserTypes, TASeries, TAGraph, TATypes, LCLType,
  TAChartUtils, DateUtils, StrUtils, SIBRParam, uComplex,
  Math, ExtCtrls, TAChartAxis, TACustomSource, TATransformations,
  TAChartAggPas;

type

  { TLimitForm }

  TLimitForm = class(TForm)
    CancelBtn: TButton;
    OkBtn: TButton;
    Minimum: TFloatSpinEdit;
    Maximum: TFloatSpinEdit;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Parameter: TLabel;
    procedure CancelBtnClick(Sender: TObject);
    procedure OkBtnClick(Sender: TObject);
  private

  public

  end;

var
  LimitForm: TLimitForm;

implementation
uses Main;

{$R *.lfm}

{ TLimitForm }

procedure TLimitForm.CancelBtnClick(Sender: TObject);
begin
  LimitForm.Hide;
end;

procedure TLimitForm.OkBtnClick(Sender: TObject);
var
   dr : TDoubleRect;
   Chart : TChart;
begin
  Chart:= GetChart(SelectedChart);

  //Inc(HorLineCount);
  //AddHorLineSerie(Chart, GetFreeHorizontalLine(), LimitForm.Minimum.Value);
  //Inc(HorLineCount);
  //AddHorLineSerie(Chart, GetFreeHorizontalLine(), LimitForm.Maximum.Value);

  dr:= Chart.LogicalExtent;
  dr.a.Y:= LimitForm.Minimum.Value;
  dr.b.Y:= LimitForm.Maximum.Value;
  Chart.LogicalExtent:= dr;

  LimitForm.Hide;
end;

end.

