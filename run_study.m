function run_study()
%RUN_STUDY  Four sites: cheapest design of each type that supplies 20 kg/day and a 30 kW load.
C = {'Berlin','Madrid','Alexandria','Aswan'}; K = {'Grid only','Solar and grid','Off-grid, battery','Off-grid, reversible cell','Off-grid, both'}; n = numel(C); R = cell(n,1);
parfor i = 1:n
    w = load_city(C{i}); [P,B,E,M,V,G] = ndgrid([0 200 300 400 550 700 1000 1400 2000 3000 4500],[0 150 300 600 1200],[60 100 200 400 700],[25 50 150 400 1000 2500],[0 1],[0 1]);
    ok = (G(:)==1&B(:)==0&V(:)==0&M(:)<400)|(G(:)==0&P(:)>=400&(B(:)>0|V(:)==1)); s = @(x) x(ok)'; z = struct('pv',s(P),'bat',s(B),'ely',s(E),'tank',s(M),'rev',s(V),'grid',s(G),'goal',20,'load',30);
    r = simulate_microgrid(w,z); [~,kg,co2] = yearly_cost(z,r); good = r.supplied>=0.95&r.unmet<=0.01; t = {z.grid&z.pv==0,z.grid&z.pv>0,~z.grid&~z.rev,~z.grid&z.rev&z.bat==0,~z.grid&z.rev&z.bat>0}; q = nan(5,10);
    for j = 1:5, f = find(t{j}&good); if isempty(f), continue, end, [v,b] = min(kg(f)); b = f(b); q(j,:) = [v co2(b) z.pv(b) z.bat(b) z.ely(b) z.tank(b) r.kwhkg(b) r.etaF(b) 100*r.curt(b)/max(r.pvkwh(b),1) r.unmet(b)*100]; end
    R{i} = q;
end
for i = 1:n, fprintf('\n%s\n%-27s USD/kg CO2/kg  PV  bat  ely tank kWh/kg fc-eff curt%% unmet%%\n',C{i},''); for j = 1:5, fprintf('%-27s %6.2f %6.1f %5.0f %4.0f %4.0f %4.0f %5.1f %5.2f %4.0f %5.2f\n',K{j},R{i}(j,:)); end, end
f = figure('Visible','off','Position',[0 0 1150 400]); subplot(1,2,1); Y = cellfun(@(q) q(:,1)',R,'UniformOutput',false); bar(vertcat(Y{:})); set(gca,'XTickLabel',C); ylabel('Hydrogen cost (USD per kg)'); legend(K,'Location','northeast'); grid on;
c = cell_params(); i = -1.05:0.01:1.5; subplot(1,2,2); for T = [20 45 70], plot(i,cell_voltage(c,i,T,20),'LineWidth',1.5); hold on; end, plot([0 0],[0.4 2.2],'k:'); grid on; xlabel('Current density (A/cm^2): power out < 0 < hydrogen made'); ylabel('Cell voltage (V)'); legend('20 C','45 C','70 C','Location','northwest'); print(f,'-dpng','-r130','results/study.png');
end
