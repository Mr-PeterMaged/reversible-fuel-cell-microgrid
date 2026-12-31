function run_tests()
%RUN_TESTS  Cell physics, balances, and the three model levels against each other.
c = cell_params(); report('cell voltage at zero current vs Nernst',abs(cell_voltage(c,0,25,1)-(1.229+8.314*298.15/(2*c.F)*log(sqrt(0.21)))),1e-9,'V');
[P,h,q,i] = stack_step(c,5e4,60,20,[3e4 -1.5e4]); report('stack power reached',max(abs(P-[3e4 -1.5e4])),1,'W'); report('energy balance: power = hydrogen + heat',max(abs(P-h*2*c.F/c.Mh*c.Vtn-q)),1e-6,'W'); report('hydrogen vs Faraday law',max(abs(h./((i-c.ix)*5e4*c.Mh/2/c.F)-1)),1e-9,'');
report('round trip efficiency is below 1',-P(2)*h(1)/(P(1)*-h(2)),1,'');
w = load_city('Madrid'); z = struct('pv',[1000 1000],'bat',[0 300],'ely',[400 400],'tank',[400 400],'rev',[1 1],'grid',[1 0],'goal',20,'load',30); r = simulate_microgrid(w,z); report('hydrogen balance over a year',max(abs(r.balance)),1e-6,'kg'); z1 = z; for f = {'pv','bat','ely','tank','rev','grid'}, z1.(f{1}) = z.(f{1})(2); end, s = simulate_microgrid(w,z1); report('one design alone equals the batch',abs(s.sold-r.sold(2)),1e-9,'kg');
z0 = z1; z0.pv = 0; z0.ely = 200; z0.rev = 0; z0.grid = 1; z0.bat = 0; e = simulate_microgrid(w,z0); report('grid-only site: energy in = load + electrolyser',abs(e.imp-30*8760-e.Eely),1e-3,'kWh');
x = verify_simscape(); report('Simscape hydrogen, largest difference in 3 days',x.h2,3,'%'); report('Simscape stack temperature, RMS',x.temp,2,'C'); report('stack kept below limit',x.max,c.Tmax+3,'C'); fprintf('     made %.1f kg, used %.1f kg\n',x.moved);
v = run_inverter(); report('inverter current against command',v.err,1,'%'); report('grid current distortion (2nd to 50th harmonic)',v.thd,5,'%');
end
function report(n,v,lim,u), s = {'FAIL','PASS'}; fprintf('%s %s: %.3g %s (limit %g)\n',s{(v<=lim)+1},n,v,u,lim); assert(v<=lim,'%s',n); end
