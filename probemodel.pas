unit ProbeModel;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Types, Math, ucomplex, UserTypes;

type
  TDoubleDynArray = Types.TDoubleDynArray;

// Поле магнитного диполя Hzz на расстоянии L (в дюймах)
// в среде с проводимостью sig (См/м) на частоте f (Гц)
function P(f, L, sig: Double): Complex;

// Нормированное отношение сигналов на приёмниках L±3 дюйма,
// нормированное на вакуум
function D(f, L, sig: Double): Complex;

// Прямая модель зонда. reg — код вида 'P16L', 'A22H' и т.п.
function S(const a: TMatrix3; sig: Double; const reg: String): Double;

function GenProbeToC(const a: TMatrix3; probeValue: Double; const name: String): Double;

// Обратное преобразование: 12 измеренных значений -> 12 проводимостей
function ProbeToC(const a: TMatrix3; const SP: array of Double): TDoubleDynArray;

implementation

const
  Mu0      = 1.25663706212e-06;
  Epsilon0 = 8.8541878128e-12;

{ ---------- Комплексные помощники ---------- }

// z^p для комплексного z и вещественного p
function CPowReal(const z: Complex; p: Double): Complex;
var
  r, theta, lnr: Double;
begin
  r := cmod(z);
  if r = 0 then
  begin
    if p = 0 then Exit(cinit(1, 0));
    Exit(cinit(0, 0));
  end;
  theta := carg(z);
  lnr   := Ln(r) * p;
  theta := theta * p;
  Result := cinit(Exp(lnr) * Cos(theta), Exp(lnr) * Sin(theta));
end;

{ ---------- Прямая модель ---------- }

function P(f, L, sig: Double): Complex;
var
  omega, Lm: Double;
  sigC, k, k2, L2, L3, L4, bracket, num, den: Complex;
begin
  Lm := L * 0.0254;            // дюймы -> метры
  omega := 2.0 * Pi * f;

  // sigC = sig - j*omega*epsilon0
  sigC := cinit(sig, -omega * Epsilon0);

  // k = sqrt( j*omega*mu0*sigC )
  k := csqrt( cinit(0, 1) * (cinit(omega * Mu0, 0) * sigC) );

  k2 := k * k;
  L2 := cinit(Lm * Lm, 0);
  L3 := cinit(Lm * Lm * Lm, 0);
  L4 := cinit(Lm * Lm * Lm * Lm, 0);

  // bracket = k^2 + j*k/L - (k^2*L^2+1)/L^2 - 3*j*k*L^2/L^3 + 3*L^2/L^4
  bracket := k2;
  bracket := bracket + (cinit(0, 1) * k) / cinit(Lm, 0);
  bracket := bracket - (k2 * L2 + cinit(1, 0)) / L2;
  bracket := bracket - (cinit(3, 0) * k * L2) / L3;
  bracket := bracket + (cinit(3, 0) * L2) / L4;

  // Hzz = exp(j*k*L)/(4*pi*L) * bracket
  num := cexp( cinit(0, 1) * k * cinit(Lm, 0) );
  den := cinit(4.0 * Pi * Lm, 0);

  Result := (num / den) * bracket;
end;

function D(f, L, sig: Double): Complex;
var
  num, den: Complex;
begin
  num := P(f, L + 3.0, sig) / P(f, L - 3.0, sig);
  den := P(f, L + 3.0, 1e-15) / P(f, L - 3.0, 1e-15);
  Result := num / den;
end;

function S(const a: TMatrix3; sig: Double; const reg: String): Double;
var
  f: Double;
  idx: Integer;
  D16, D22, D34: Complex;
  Svals: array[0..2] of Complex;
  Sval: Complex;
begin
  if Pos('L', reg) > 0 then f := 404000.0
  else if Pos('H', reg) > 0 then f := 1818000.0
  else raise Exception.CreateFmt('Нет частоты в reg="%s"', [reg]);

  if Pos('16', reg) > 0 then idx := 0
  else if Pos('22', reg) > 0 then idx := 1
  else if Pos('34', reg) > 0 then idx := 2
  else raise Exception.CreateFmt('Нет длины зонда в reg="%s"', [reg]);

  D16 := D(f, 16.0, sig);
  D22 := D(f, 22.0, sig);
  D34 := D(f, 34.0, sig);

  Svals[0] := CPowReal(D16, a[1,1]) * CPowReal(D22, a[1,2]) * CPowReal(D34, a[1,3]);
  Svals[1] := CPowReal(D16, a[2,1]) * CPowReal(D22, a[2,2]) * CPowReal(D34, a[2,3]);
  Svals[2] := CPowReal(D16, a[3,1]) * CPowReal(D22, a[3,2]) * CPowReal(D34, a[3,3]);

  Sval := Svals[idx];

  if Pos('P', reg) > 0 then
    Result := carg(Sval) * 180.0 / Pi       // фаза в градусах
  else if Pos('A', reg) > 0 then
    Result := -20.0 * Log10(cmod(Sval))     // амплитуда в дБ
  else
    raise Exception.CreateFmt('Нет типа (P/A) в reg="%s"', [reg]);
end;

{ ---------- Кубический сплайн (натуральный) ---------- }

procedure CubicSplineSecondDerivs(const x, y: array of Double; var y2: TDoubleDynArray);
var
  n, i, k: Integer;
  p, sig, un, qn, un2: Double;
  u: TDoubleDynArray;
begin
  n := High(x);
  SetLength(y2, n + 1);
  SetLength(u, n + 1);
  for i := 0 to n do y2[i] := 0.0;

  u[0] := 0.0;
  for i := 1 to n - 1 do
  begin
    sig := (x[i] - x[i-1]) / (x[i+1] - x[i-1]);
    p := sig * y2[i-1] + 2.0;
    y2[i] := (sig - 1.0) / p;
    u[i] := (y[i+1] - y[i]) / (x[i+1] - x[i]) - (y[i] - y[i-1]) / (x[i] - x[i-1]);
    u[i] := (6.0 * u[i] / (x[i+1] - x[i-1]) - sig * u[i-1]) / p;
  end;

  qn := 0.0; un2 := 0.0;
  y2[n] := (un2 - qn * u[n-1]) / (qn * y2[n-1] + 1.0);
  for k := n - 1 downto 0 do
    y2[k] := y2[k] * y2[k+1] + u[k];
end;

function CubicSplineEval(const x, y, y2: array of Double; xval: Double): Double;
var
  klo, khi, k: Integer;
  h, aa, bb, a, b: Double;
begin
  klo := Low(x);
  khi := High(x);
  while khi - klo > 1 do
  begin
    k := (khi + klo) div 2;
    if x[k] > xval then khi := k else klo := k;
  end;

  h := x[khi] - x[klo];
  if h = 0.0 then
    raise Exception.Create('CubicSplineEval: нулевой шаг сетки');

  a := (x[khi] - xval) / h;
  b := (xval - x[klo]) / h;
  Result := a * y[klo] + b * y[khi]
          + ((a*a*a - a) * y2[klo] + (b*b*b - b) * y2[khi]) * (h*h) / 6.0;
end;

{ ---------- Обратное преобразование ---------- }

function GenProbeToC(const a: TMatrix3; probeValue: Double; const name: String): Double;
const
  N = 10001;
  MIN_VALID = 10;   // минимум точек для устойчивого сплайна
var
  xMin, xMax, lx, sigma, sval, pv, sign: Double;
  xs, ys, y2: TDoubleDynArray;
  j, nvalid: Integer;
  logAbs, logSigma: Double;
  tmp: double;
begin
  xMin := -6.0;
  xMax := Log10(20.0);

  SetLength(xs, N);
  SetLength(ys, N);
  nvalid := 0;

  for j := 0 to N - 1 do
  begin
    lx := xMin + (xMax - xMin) * j / (N - 1);
    sigma := Power(10.0, lx);
    sval := S(a, sigma, name);

    // Пропускаем точки, где Log10 не определён
    if not (sval > 0.0) then
      Continue;

    xs[nvalid] := lx;
    ys[nvalid] := Log10(sval);
    Inc(nvalid);
  end;

  if nvalid < MIN_VALID then
    raise Exception.CreateFmt(
      'Канал %s: только %d валидных точек (нужно >= %d). ' +
      'Проверьте формулу P/Hzz или диапазон проводимостей.',
      [name, nvalid, MIN_VALID]);

  // Обрезаем массивы до фактического числа точек
  SetLength(xs, nvalid);
  SetLength(ys, nvalid);
  SetLength(y2, nvalid);

  // Защита от нулей у измеренного значения (как в оригинале)
  pv := probeValue;
  if (pv <= 1e-6) and (pv >= 0) then pv := 1e-6;
  if (pv >= -1e-6) and (pv < 0) then pv := -1e-6;

  if pv < 0 then sign := -1.0 else sign := 1.0;
  logAbs := Log10(Abs(pv));

  // Обратный сплайн: по y (log сигнала) -> x (log проводимости)
  CubicSplineSecondDerivs(ys, xs, y2);

  if logAbs > ys[High(ys)] then
  logAbs := ys[High(ys)]   // clamp к правому концу
else if logAbs < ys[0] then
  logAbs := ys[0];

  // Проверка: logAbs должен попадать в диапазон ys
  if (logAbs < ys[0]) or (logAbs > ys[High(ys)]) then
    raise Exception.CreateFmt(
      'Канал %s: измеренное значение %.4g вне диапазона модели [%.4g, %.4g]',
      [name, logAbs, ys[0], ys[nvalid-1]]);

  logSigma := CubicSplineEval(ys, xs, y2, logAbs);
  Result := sign * Power(10.0, logSigma);
end;


function ProbeToC(const a: TMatrix3; const SP: array of Double): TDoubleDynArray;
const
  names: array[0..11] of String = (
    'P16L','P22L','P34L','A16L','A22L','A34L',
    'P16H','P22H','P34H','A16H','A22H','A34H'
  );
var
  i: Integer;
begin
  if Length(SP) <> 12 then
    raise Exception.Create('SP должен содержать 12 значений');

  SetLength(Result, 12);
  for i := 0 to 11 do
    Result[i] := GenProbeToC(a, SP[i], names[i]);
end;

end.
