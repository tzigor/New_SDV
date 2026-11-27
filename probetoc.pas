unit ProbeToC;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Math, ComplexUtils, UserTypes;

const
  MU0       = 1.25663706212e-06;
  EPS0      = 8.8541878128e-12;
  PI_D      = 3.14159265358979323846;

type
  TComplexArr = array of TComplex;
  TDoubleArr  = array of Double;
  //TMatrix3       = array[0..2, 0..2] of Double;

function GenProbeToC(a: TMatrix3; probe: Double; const name: string): Double;

implementation

  { ---------- Прямая модель ---------- }

function P(f, L, sig: Double): TComplex;
var
  Lm, omega: Double;
  s, k: TComplex;
  t1, t2, t3, t4, t5, sum: TComplex;
  pref: TComplex;
begin
  Lm    := L * 0.0254;                 // дюймы → метры
  omega := 2*PI_D*f;
  // sig = sig - 1j*omega*epsilon_0
  s := C(sig, -omega*EPS0);
  // k = sqrt(1j*omega*mu_0*sig)
  k := CSqrt( CMul(C(0, omega*MU0), s) );

  // Hzz = (exp(1j*k*L)/(4*pi*L)) *
  //   ( k^2 + 1j*k/L - (k^2*L^2+1)/L^2
  //     - 3*1j*k*L^2/L^3 + 3*L^2/L^4 )
  t1 := CMul(k, k);                                    // k^2
  t2 := CScale(k, 1.0/Lm); t2.Im := t2.Im + 1.0/Lm;    // 1j*k/L
  // (k^2*L^2+1)/L^2  = k^2 + 1/L^2
  t3 := CAdd(t1, C(1.0/(Lm*Lm), 0));                   // k^2 + 1/L^2
  // 3*1j*k*L^2/L^3 = 3*1j*k/L
  t4 := CScale(k, 3.0/Lm); t4.Im := t4.Im + 3.0/Lm;    // 3*1j*k/L
  // 3*L^2/L^4 = 3/L^2
  t5 := C(3.0/(Lm*Lm), 0);

  sum := CSub(CAdd(CSub(t1, t2), t3), CAdd(t4, t5));

  // pref = exp(1j*k*L)/(4*pi*L)
  pref := CExp( CMul(C(0,1), CMul(k, C(Lm,0))) );
  pref := CScale(pref, 1.0/(4*PI_D*Lm));

  Result := CMul(pref, sum);
end;

function D(f, L, sig: Double): TComplex;
var
  num, den, air: TComplex;
begin
  // (P(L+3)/P(L-3)) / (P_air(L+3)/P_air(L-3))
  num := CDiv(P(f, L+3, sig), P(f, L-3, sig));
  air := CDiv(P(f, L+3, 1e-15), P(f, L-3, 1e-15));
  Result := CDiv(num, air);
end;

{ Возвращает фазу (град) или затухание (дБ) для (i, freq-reg, mode) }
function S(a: TMatrix3; sig: Double; const reg: string): Double;
var
  f: Double;
  i: Integer;
  D16, D22, D34, Sval: TComplex;
  exps: array[0..2] of Double;
begin
  if Pos('L', reg) > 0 then f := 404000;
  if Pos('H', reg) > 0 then f := 1818000;

  if Pos('16', reg) > 0 then i := 1;
  if Pos('22', reg) > 0 then i := 2;
  if Pos('34', reg) > 0 then i := 3;

  D16 := D(f, 16, sig);
  D22 := D(f, 22, sig);
  D34 := D(f, 34, sig);

  exps[0] := a[i,1]; exps[1] := a[i,2]; exps[2] := a[i,3];

  Sval := CMul(CPowReal(D16, exps[0]),
          CMul(CPowReal(D22, exps[1]),
               CPowReal(D34, exps[2])));

  if Pos('P', reg) > 0 then
    Result := CArg(Sval) * 180.0/PI_D
  else if Pos('A', reg) > 0 then
    Result := -20.0*Log10(CAbs(Sval))
  else
    Result := 0;
end;

{ ---------- Сплайн-интерполяция (упрощённый кубический) ---------- }

type
  TSpline = record
    X, Y: TDoubleArr;
    N: Integer;
  end;

function BuildSpline(x, y: TDoubleArr): TSpline;
begin
  Result.X := Copy(x, 0, Length(x));
  Result.Y := Copy(y, 0, Length(y));
  Result.N := Length(x);
end;

{ Линейная + кубическая (Catmull-Rom) интерполяция по возрастающему X }
function EvalSpline(const sp: TSpline; xv: Double): Double;
var
  i, i0, i1, i2, i3: Integer;
  t, x0, x1, x2, x3, y0, y1, y2, y3: Double;
begin
  if xv <= sp.X[0] then
  begin
    // линейная экстраполяция слева
    Result := sp.Y[0] + (xv - sp.X[0]) *
      (sp.Y[1] - sp.Y[0]) / (sp.X[1] - sp.X[0]);
    Exit;
  end;
  if xv >= sp.X[sp.N-1] then
  begin
    Result := sp.Y[sp.N-1] + (xv - sp.X[sp.N-1]) *
      (sp.Y[sp.N-1] - sp.Y[sp.N-2]) / (sp.X[sp.N-1] - sp.X[sp.N-2]);
    Exit;
  end;

  // бинарный поиск интервала
  i0 := 0; i1 := sp.N - 1;
  while i1 - i0 > 1 do
  begin
    i := (i0 + i1) div 2;
    if sp.X[i] <= xv then i0 := i else i1 := i;
  end;

  i1 := i0 + 1;
  i2 := Min(i0 + 2, sp.N - 1);
  i3 := Min(i0 + 3, sp.N - 1);
  i0 := Max(i0 - 0, 0);

  x0 := sp.X[i0]; x1 := sp.X[i1];
  x2 := sp.X[i2]; x3 := sp.X[i3];
  y0 := sp.Y[i0]; y1 := sp.Y[i1];
  y2 := sp.Y[i2]; y3 := sp.Y[i3];

  t := (xv - x1) / (x2 - x1);   // параметр внутри [x1,x2]

  // Catmull-Rom
  Result := 0.5 * (
      (2*y1) +
      (-y0 + y2)*t +
      (2*y0 - 5*y1 + 4*y2 - y3)*t*t +
      (-y0 + 3*y1 - 3*y2 + y3)*t*t*t );
end;

{ ---------- Обратное отображение probe -> conductivity ---------- }

//function GenProbeToC(a: TMat3; probe: TDoubleArr; const name: string): TDoubleArr;
//var
//  xp, yp, res: TDoubleArr;
//  sp: TSpline;
//  i, M: Integer;
//  p, l10: Double;
//  sign: Double;
//begin
//  M := 10001;
//  SetLength(xp, M);
//  SetLength(yp, M);
//
//  // x_points = linspace(-6, log10(20), 10001)
//  for i := 0 to M-1 do
//  begin
//    xp[i] := -6.0 + (Log10(20.0) + 6.0) * i / (M - 1);
//    yp[i] := Log10( S(a, Power(10.0, xp[i]), name) );
//  end;
//
//  sp := BuildSpline(yp, xp);   // обратная зависимость: y=log10(S) -> x=log10(sig)
//
//  SetLength(res, Length(probe));
//  for i := 0 to High(probe) do
//  begin
//    p := probe[i];
//
//    // ограничение |p| >= 1e-6
//    if (p >= 0) and (p <= 1e-6) then p := 1e-6;
//    if (p >= -1e-6) and (p < 0) then p := -1e-6;
//
//    if p < 0 then sign := -1 else sign := 1;
//
//    l10 := EvalSpline(sp, Log10(Abs(p)));
//    res[i] := sign * Power(10.0, l10);
//  end;
//
//  Result := res;
//end;

function GenProbeToC(a: TMatrix3; probe: Double; const name: string): Double;
var
  xp, yp: TDoubleArr;
  sp: TSpline;
  i, M: Integer;
  pr, sign, wD, yv: Double;
begin
  M := 10001;
  SetLength(xp, M); SetLength(yp, M);
  for i := 0 to M-1 do
  begin
    xp[i] := -6.0 + (Log10(20.0) + 6.0) * i / (M - 1);
    yv := S(a, Power(10.0, xp[i]), name);
    if (IsNaN(yv)) or (yv = Infinity) or (yv = -Infinity) then
      yp[i] := -300.0   // «очень маленькое» в логарифме
    else
      yp[i] := Log10(Abs(yv));

    //yp[i] := Log10(S(a, Power(10.0, xp[i]), name));
  end;
  sp := BuildSpline(yp, xp);

  pr := probe;
  if (pr >= 0) and (pr <= 1e-6) then pr := 1e-6;
  if (pr >= -1e-6) and (pr < 0) then pr := -1e-6;
  if pr < 0 then sign := -1 else sign := 1;

  Result := sign * Power(10.0, EvalSpline(sp, Log10(Abs(pr))));
end;

end.
