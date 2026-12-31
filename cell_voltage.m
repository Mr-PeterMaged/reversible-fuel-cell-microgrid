function V = cell_voltage(c,i,T,p)
%CELL_VOLTAGE  One curve for both directions. i > 0 makes hydrogen, i < 0 makes power (A/cm^2).
% T in C, p hydrogen pressure in bar. Oxygen side at atmospheric air.
%#codegen
K = T+273.15; b = 8.314*K/c.F; E = 1.229-0.85e-3*(K-298.15)+b/2.*log(max(p,0.1)*sqrt(0.21));
V = E+b/c.alpha.*asinh(i/(2*c.i0))+c.R*exp(c.Rt*(1./K-1/333.15)).*i;
end
