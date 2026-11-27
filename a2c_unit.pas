unit a2c_unit;

{$mode objfpc}{$H+}

interface

function a2c(Att, f: Double; n: Integer): Double;

implementation

uses
  Math;

function a2c(Att, f: Double; n: Integer): Double;
const
  err = 1e-7;
  in_ = 0.0254;
  m0  = 4 * Pi * 1e-7;
var
  zt, zr: array[0..2] of Double;
  L: array[0..5] of Double;      // 6 длин проб (L(1)..L(6) в MATLAB)
  a: array[0..2, 0..2] of Double;
  q, Ft, dF, tmp: Double;
  i, j: Integer;
  // временные переменные для сортировки
  swapTmp: Double;
begin
  // --- геометрия зонда ---
  zt[0] := -22 * in_;
  zt[1] :=  16 * in_;
  zt[2] :=  34 * in_;

  zr[0] := -3 * in_;
  zr[1] :=  3 * in_;

  // --- шесть длин проб: abs(zt[k] + zr[j]) ---
  // порядок заполнения: сначала все пары, затем сортировка
  L[0] := Abs(zt[0] + zr[0]);
  L[1] := Abs(zt[0] + zr[1]);
  L[2] := Abs(zt[1] + zr[0]);
  L[3] := Abs(zt[1] + zr[1]);
  L[4] := Abs(zt[2] + zr[0]);
  L[5] := Abs(zt[2] + zr[1]);

  // --- сортировка по возрастанию (простая вставками) ---
  for i := 1 to 5 do
  begin
    swapTmp := L[i];
    j := i - 1;
    while (j >= 0) and (L[j] > swapTmp) do
    begin
      L[j + 1] := L[j];
      Dec(j);
    end;
    L[j + 1] := swapTmp;
  end;

  // --- коэффициенты синтезированных проб ---
  a[0,0] :=  2/3;  a[0,1] :=  1/2;  a[0,2] := -1/6;
  a[1,0] :=  1/3;  a[1,1] :=  1/2;  a[1,2] :=  1/6;
  a[2,0] := -1/3;  a[2,1] :=  1/2;  a[2,2] :=  5/6;

  // --- краевые случаи ---
  if Att = 0 then
  begin
    Result := 0;
    Exit;
  end;
  if IsNan(Att) then
  begin
    Result := NaN;
    Exit;
  end;
  Att := Abs(Att);

  // --- начальное приближение q ---
  tmp := a[n-1,0] * (Power(L[1],3) - Power(L[0],3)) +
         a[n-1,1] * (Power(L[3],3) - Power(L[2],3)) +
         a[n-1,2] * (Power(L[5],3) - Power(L[4],3));

  q := Power(Att / 3 / Ln(10) / 40 / tmp, 1/3);

  // --- итерации Ньютона ---
  while True do
  begin
    // невязка Ft
    Ft := Att + 20 * Log10(
           Power(
             Sqrt((2*L[1]*q*(L[1]*q+1)+1) / (2*L[0]*q*(L[0]*q+1)+1))
             * Exp((L[0]-L[1])*q),
             a[n-1,0])
           *
           Power(
             Sqrt((2*L[3]*q*(L[3]*q+1)+1) / (2*L[2]*q*(L[2]*q+1)+1))
             * Exp((L[2]-L[3])*q),
             a[n-1,1])
           *
           Power(
             Sqrt((2*L[5]*q*(L[5]*q+1)+1) / (2*L[4]*q*(L[4]*q+1)+1))
             * Exp((L[4]-L[5])*q),
             a[n-1,2])
         );

    // производная dF
    dF := 40 * q * q / Ln(10) *
          (
            a[n-1,0] * (L[1]-L[0]) *
              (2*Sqr(L[0])*Sqr(L[1])*q*q
               + 2*(Sqr(L[0])*L[1] + L[0]*Sqr(L[1]))*q
               + Sqr(L[0]) + L[0]*L[1] + Sqr(L[1]))
              / (2*L[1]*q*(L[1]*q+1)+1)
              / (2*L[0]*q*(L[0]*q+1)+1)
            +
            a[n-1,1] * (L[3]-L[2]) *
              (2*Sqr(L[2])*Sqr(L[3])*q*q
               + 2*(Sqr(L[2])*L[3] + L[2]*Sqr(L[3]))*q
               + Sqr(L[2]) + L[2]*L[3] + Sqr(L[3]))
              / (2*L[3]*q*(L[3]*q+1)+1)
              / (2*L[2]*q*(L[2]*q+1)+1)
            +
            a[n-1,2] * (L[5]-L[4]) *
              (2*Sqr(L[4])*Sqr(L[5])*q*q
               + 2*(Sqr(L[4])*L[5] + L[4]*Sqr(L[5]))*q
               + Sqr(L[4]) + L[4]*L[5] + Sqr(L[5]))
              / (2*L[5]*q*(L[5]*q+1)+1)
              / (2*L[4]*q*(L[4]*q+1)+1)
          );

    // шаг Ньютона
    q := q + Ft / dF;

    // проверка сходимости
    if Abs(Ft / dF / q) < err then
      Break;
  end;

  // --- пересчёт в проводимость ---
  Result := q * q / (m0 * Pi * f);
end;

end.
