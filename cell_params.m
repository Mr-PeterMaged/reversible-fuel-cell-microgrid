function c = cell_params()
%CELL_PARAMS  Reversible PEM cell; typical literature-level values, not one product.
c.i0 = 1e-3; c.alpha = 0.5; c.R = 0.15;         % A/cm^2; transfer coefficient; ohm cm^2 at 60 C
c.Rt = 1300; c.ix = 0.01; c.imax = 1.5;         % K (membrane temperature effect); crossover A/cm^2; limit A/cm^2
c.F = 96485; c.Mh = 2.016e-3; c.Vtn = 1.481;    % thermoneutral voltage (higher heating value)
c.bop = 0.04; c.conv = 0.97;                    % share used by pumps and controls; DC/DC converter efficiency
c.Ct = 2500; c.G = 1; c.Tmax = 70;              % per kW rated: heat capacity J/K, natural heat loss W/K; cooling set point C
end
