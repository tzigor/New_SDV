unit CalibrationsForm;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, Math;

type

  { TCalibrationForm }

  TCalibrationForm = class(TForm)
    CalibrationList: TMemo;
  private

  public

  end;

procedure CalibrationFormUpdate();

var
  CalibrationForm: TCalibrationForm;

implementation

uses channelsform, Main, UserTypes, SIBRParam;

{$R *.lfm}

procedure CalibrationFormUpdate();
var i    : Integer;
    Temp : Integer = 0;
    sign : String;
begin
  SetLength(sign, 1);
  CalibrationForm.Left:= ShowChannelForm.Left + ShowChannelForm.Width + 3;
  CalibrationForm.Top:= ShowChannelForm.Top;
  CalibrationForm.CalibrationList.Clear;
  CalibrationForm.CalibrationList.Append('Tool serial number: ' + IntToStr(DataSources[CurrentSource].TffSerial));
  CalibrationForm.CalibrationList.Append('Tool serial number in the calibration file: ' + IntToStr(DataSources[CurrentSource].CalSerial));
  CalibrationForm.CalibrationList.Append('Calibration date: ' + DataSources[CurrentSource].CalDate);
  CalibrationForm.CalibrationList.Append('Calibration coefficients:');
  CalibrationForm.CalibrationList.Append('');
  CalibrationForm.CalibrationList.Append(IntToStr(Temp) + ' Cel deg');
  for i:=0 to 95 do begin
     if IsNan(CalCoefficients[i].re) then CalCoefficients[i].re:= 0;
     if IsNan(CalCoefficients[i].im) then CalCoefficients[i].im:= 0;
     if CalCoefficients[i].im >= 0 then sign:= '+'
     else sign:= '';
     CalibrationForm.CalibrationList.Append(FloatToStrF(CalCoefficients[i].re, ffFixed, 16, 15) + ' ' + sign +
                                            FloatToStrF(CalCoefficients[i].im, ffFixed, 16, 15) + 'i');
     if (i+1) mod 6 = 0 then begin
       Inc(Temp, 10);
       CalibrationForm.CalibrationList.Append('');
       if Temp < 160 then CalibrationForm.CalibrationList.Append(IntToStr(Temp) + ' deg C');
     end;
  end;
end;

end.

