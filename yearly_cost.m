function [y,kg,co2] = yearly_cost(z,r)
%YEARLY_COST  Assumed prices (USD). y: yearly cost; kg: cost per kg of hydrogen after crediting the
% site load at the grid price; co2: kg CO2 per kg of hydrogen from grid imports beyond the load.
f = @(n) 0.07/(1-1.07^-n); g = 0.12;                          % 7 % interest; grid USD/kWh
y = z.pv*800*(f(25)+0.015)+z.bat*300*(f(12)+0.01)+z.ely.*(1200+300*z.rev)*(f(15)+0.03)+z.tank*600*(f(25)+0.01)+r.imp*g;
served = z.load*8760*(1-r.unmet); kg = (y-served*g)./max(r.sold,1); co2 = 0.4*max(0,r.imp-served)./max(r.sold,1);   % grid 0.4 kg/kWh
end
