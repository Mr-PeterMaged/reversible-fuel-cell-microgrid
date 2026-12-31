function [P,h2,q,i] = stack_step(c,A,T,p,Pdc)
%STACK_STEP  Current for a wanted DC power Pdc (W; > 0 electrolysis, < 0 generation).
% Works on arrays. A: total active area in cm^2 (cells x area). Returns the power reached, net
% hydrogen (kg/s, positive when made), heat released (W) and current density (A/cm^2).
%#codegen
lo = -0.7*c.imax*(Pdc<0); hi = c.imax*(Pdc>=0);          % generation stays below the peak-power current
for k = 1:28, m = (lo+hi)/2; up = m.*A.*cell_voltage(c,m,T,p)<Pdc; lo = lo+(m-lo).*up; hi = hi+(m-hi).*(~up); end
on = double(Pdc~=0); i = (lo+hi)/2.*on; V = cell_voltage(c,i,T,p); P = i.*A.*V; h2 = (i-c.ix*on).*A*c.Mh/(2*c.F); q = i.*A.*(V-c.Vtn)+c.ix*A*c.Vtn.*on;
end
