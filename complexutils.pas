unit ComplexUtils;

{$mode objfpc}{$H+}

interface

type
  TComplex = record
    Re, Im: Double;
  end;

function C(re, im: Double): TComplex;
function CAdd(a, b: TComplex): TComplex;
function CSub(a, b: TComplex): TComplex;
function CMul(a, b: TComplex): TComplex;
function CDiv(a, b: TComplex): TComplex;
function CExp(a: TComplex): TComplex;
function CSqrt(a: TComplex): TComplex;
function CPowReal(a: TComplex; p: Double): TComplex;
function CAbs(a: TComplex): Double;
function CArg(a: TComplex): Double;   // радианы
function CScale(a: TComplex; s: Double): TComplex;

implementation

uses Math;

function C(re, im: Double): TComplex;
begin
  Result.Re := re; Result.Im := im;
end;

function CAdd(a, b: TComplex): TComplex;
begin
  Result.Re := a.Re + b.Re; Result.Im := a.Im + b.Im;
end;

function CSub(a, b: TComplex): TComplex;
begin
  Result.Re := a.Re - b.Re; Result.Im := a.Im - b.Im;
end;

function CMul(a, b: TComplex): TComplex;
begin
  Result.Re := a.Re*b.Re - a.Im*b.Im;
  Result.Im := a.Re*b.Im + a.Im*b.Re;
end;

function CDiv(a, b: TComplex): TComplex;
var d: Double;
begin
  d := b.Re*b.Re + b.Im*b.Im;
  Result.Re := (a.Re*b.Re + a.Im*b.Im)/d;
  Result.Im := (a.Im*b.Re - a.Re*b.Im)/d;
end;

function CExp(a: TComplex): TComplex;
var e: Double;
begin
  e := Exp(a.Re);
  Result.Re := e*Cos(a.Im);
  Result.Im := e*Sin(a.Im);
end;

function CSqrt(a: TComplex): TComplex;
var r, th: Double;
begin
  r  := Sqrt(a.Re*a.Re + a.Im*a.Im);
  th := ArcTan2(a.Im, a.Re);
  Result.Re := Sqrt(r)*Cos(th/2);
  Result.Im := Sqrt(r)*Sin(th/2);
end;

function CPowReal(a: TComplex; p: Double): TComplex;
var r, th: Double;
begin
  r  := Sqrt(a.Re*a.Re + a.Im*a.Im);
  th := ArcTan2(a.Im, a.Re);
  Result.Re := Power(r, p)*Cos(p*th);
  Result.Im := Power(r, p)*Sin(p*th);
end;

function CAbs(a: TComplex): Double;
begin
  Result := Sqrt(a.Re*a.Re + a.Im*a.Im);
end;

function CArg(a: TComplex): Double;
begin
  Result := ArcTan2(a.Im, a.Re);
end;

function CScale(a: TComplex; s: Double): TComplex;
begin
  Result.Re := a.Re*s; Result.Im := a.Im*s;
end;

end.

