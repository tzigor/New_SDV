unit P2CUnit;

interface

function p2c(p, f: Double; n: Integer): Double;

implementation

uses Math;

function p2c(p, f: Double; n: Integer): Double;
const
  err = 1e-7;
  in_ = 0.0254;            // дюйм → метр
  m0  = 4 * Pi * 1e-7;     // μ0
  // Коэффициенты синтезированных зондов (3 зонда × 3 пары)
  a: array[1..3, 1..3] of Double = (
    ( 2/3,  1/2, -1/6),
    ( 1/3,  1/2,  1/6),
    (-1/3,  1/2,  5/6)
  );
var
  zt, zr: array[1..3] of Double;   // zt: 3 передатчика, zr: 2 приёмника
  L: array[1..6] of Double;
  tmp: array[1..6] of Double;
  i, j: Integer;
  q, s, ds: Double;
  L1,L2,L3,L4,L5,L6: Double;
  dL1,dL2,dL3: Double;
  denom, term: Double;
  iter: Integer;
begin
  // Защитные проверки
  if p = 0 then
  begin
    p2c := 0;
    Exit;
  end;
  if IsNan(p) then
  begin
    p2c := NaN;
    Exit;
  end;
  p := Abs(p);

  // Позиции катушек (в метрах)
  zt[1] := -22 * in_;
  zt[2] :=  16 * in_;
  zt[3] :=  34 * in_;
  zr[1] :=  -3 * in_;
  zr[2] :=   3 * in_;

  // L = sort(abs([zt+zr(1), zt+zr(2)])) — 6 значений
  // Сначала заполняем: первые 3 — с zr[1], следующие 3 — с zr[2]
  for i := 1 to 3 do
    tmp[i]   := Abs(zt[i] + zr[1]);
  for i := 1 to 3 do
    tmp[i+3] := Abs(zt[i] + zr[2]);

  // Сортировка по возрастанию (простая вставками — 6 элементов)
  for i := 2 to 6 do
  begin
    q := tmp[i];
    j := i - 1;
    while (j >= 1) and (tmp[j] > q) do
    begin
      tmp[j+1] := tmp[j];
      Dec(j);
    end;
    tmp[j+1] := q;
  end;
  for i := 1 to 6 do
    L[i] := tmp[i];

  L1 := L[1]; L2 := L[2]; L3 := L[3];
  L4 := L[4]; L5 := L[5]; L6 := L[6];

  dL1 := L2 - L1;
  dL2 := L4 - L3;
  dL3 := L6 - L5;

  // Начальное приближение (квадратичное разложение)
  denom := a[n,1]*(L2*L2 - L1*L1)
         + a[n,2]*(L4*L4 - L3*L3)
         + a[n,3]*(L6*L6 - L5*L5);
  q := Sqrt(p / denom);

  // Ньютон–Рафсон
  iter := 0;
  while True do
  begin
    Inc(iter);
    if iter > 1000 then
      Break;  // защита от бесконечного цикла

    // Невязка s = p - sum_i a_i * F_i(q)
    // F_i(q) = q*dL - arctan( q*dL / ((1+q*Lb)*(1+q*La) + q^2*La*Lb) )

    // Пара 1: La=L1, Lb=L2, dL=dL1
    term := q * dL1 / ((1 + q*L2)*(1 + q*L1) + q*q*L1*L2);
    s := a[n,1] * (q*dL1 - ArcTan(term));

    // Пара 2: La=L3, Lb=L4, dL=dL2
    term := q * dL2 / ((1 + q*L4)*(1 + q*L3) + q*q*L3*L4);
    s := s + a[n,2] * (q*dL2 - ArcTan(term));

    // Пара 3: La=L5, Lb=L6, dL=dL3
    term := q * dL3 / ((1 + q*L6)*(1 + q*L5) + q*q*L5*L6);
    s := s + a[n,3] * (q*dL3 - ArcTan(term));

    s := p - s;   // невязка p - model

    // Производная ds = d/dq [ sum_i a_i F_i(q) ]
    ds := a[n,1] * dL1 *
          (1 + (2*L1*L2*q*q - 1) /
               ((2*L2*q*(L2*q + 1) + 1) * (2*L1*q*(L1*q + 1) + 1)));
    ds := ds + a[n,2] * dL2 *
          (1 + (2*L3*L4*q*q - 1) /
               ((2*L4*q*(L4*q + 1) + 1) * (2*L3*q*(L3*q + 1) + 1)));
    ds := ds + a[n,3] * dL3 *
          (1 + (2*L5*L6*q*q - 1) /
               ((2*L6*q*(L6*q + 1) + 1) * (2*L5*q*(L5*q + 1) + 1)));

    if ds = 0 then
      Break;  // защита от деления на ноль

    q := q + s / ds;

    if Abs(s / ds / q) < err then
      Break;
  end;

  // Финальное преобразование
  p2c := q*q / (m0 * Pi * f);
end;

end.
