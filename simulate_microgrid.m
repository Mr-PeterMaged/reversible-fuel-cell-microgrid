function r = simulate_microgrid(w,z)
%SIMULATE_MICROGRID  One year, hourly, for many designs at once (fields of z are 1 x n).
% z: pv (kWp), bat (kWh), ely (kW rated DC), tank (kg), rev (1: can also generate),
% grid (1: connected), goal (kg/day to customers), load (mean kW).
c = cell_params(); N = numel(w.T); u = w.G/1000.*(1-0.0037*(w.T+0.025*w.G-25))*0.9; h = mod((0:N-1)',24); shape = 1+0.35*sin((h-13)/12*pi)+0.35*exp(-((h-20)/2).^2); shape = shape/mean(shape);
o = 0*z.pv; A = z.ely*1000/(c.imax*0.8*cell_voltage(c,c.imax*0.8,65,20)); sb = 0.5*z.bat; m = 0.5*z.tank; T = o+40; want = o+z.goal/24; ax = c.conv*(1-c.bop); r = struct('imp',o,'curt',o,'made',o,'sold',o,'Eely',o,'Efc',o,'h2fc',o,'unmet',o); keep = numel(o)==1; m0 = m;
if keep, r.log = zeros(N,7); end
for k = 1:N
    pv = z.pv*u(k); L = z.load*shape(k); net = pv-L; s = max(net,0); d = max(-net,0); p = max(2,30*m./max(z.tank,1e-9));
    a = min(min(s,z.ely/ax),(z.tank-m+want)*50); a = a.*(a>=0.15*z.ely); g = min(min(s-a,(z.bat-sb)/0.95),z.bat/2); sb = sb+0.95*g; r.curt = r.curt+s-a-g;      % surplus: electrolyser above 15 % load, then battery
    f = max(0,min(min(d,(sb-0.1*z.bat)*0.95),z.bat/2)); sb = sb-f/0.95; d = d-f; gen = z.rev.*(m>0.1*z.tank).*min(d,0.35*z.ely); d = d-gen;                     % shortage: battery, fuel cell, then grid
    x = z.grid.*(m<0.15*z.tank).*max(0,min(z.ely/ax,want*70)-a).*(gen==0); r.imp = r.imp+z.grid.*d+x; r.unmet = r.unmet+(1-z.grid).*d; a = a+x;                    % grid keeps customers supplied
    [Pr,h2,q] = stack_step(c,A,T,p,(a*ax-gen/ax)*1000); dm = h2*3600; m = m+dm; y = dm>0; r.Eely = r.Eely+a; r.made = r.made+dm.*y; r.Efc = r.Efc+gen; r.h2fc = r.h2fc-dm.*(gen>0);
    v = min(want,max(m,0)); m = m-v; r.sold = r.sold+v;
    Te = w.T(k)+q./(z.ely*c.G); T = min(c.Tmax,Te+(T-Te)*exp(-3600*c.G/c.Ct));
    if keep, r.log(k,:) = [pv L Pr/1000 m sb T dm]; end                       % T, m and sb at the end of the hour
end
r.kwhkg = r.Eely./max(r.made,1e-9); r.etaF = r.Efc./max(r.h2fc*39.4,1e-9); r.supplied = r.sold./(want*N); r.unmet = r.unmet/(z.load*N); r.pvkwh = z.pv*sum(u); r.A = A; r.balance = r.made-r.h2fc-r.sold-(m-m0); r.end = m-m0;
end
