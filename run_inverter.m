function x = run_inverter()
%RUN_INVERTER  Switched grid inverter: power step from half to full, distortion and losses.
inv = struct('Vdc',750,'V',400*sqrt(2/3),'L',1.5e-3,'R',0.03,'fsw',10e3,'Ts',2e-6,'P1',25e3,'P2',50e3,'tstep',0.1); load_system(fullfile(fileparts(mfilename('fullpath')),'inverter_model.slx'));
in = Simulink.SimulationInput('inverter_model'); in = in.setVariable('inv',inv); o = sim(in); [t,j] = unique(o.tout,'last'); i = o.yout(j,:); g = (0.16:inv.Ts:0.2-inv.Ts)'; y = interp1(t,i,g); F = abs(fft(y(:,1)))/numel(g)*2; k = 3;    % two periods: fundamental is bin 3
x.amp = F(k); x.want = inv.P2/(1.5*inv.V); x.err = 100*abs(x.amp/x.want-1); h = F(1+2*(2:50)); x.thd = 100*sqrt(sum(h.^2))/F(k); x.ripple = 100*sqrt(max(0,mean(y(:,1).^2)*2-F(k)^2))/F(k); v = inv.V*[cos(2*pi*50*g) cos(2*pi*50*g-2*pi/3) cos(2*pi*50*g+2*pi/3)]; x.P = mean(sum(v.*y,2)); x.loss = mean(sum(y.^2,2))*(inv.R+3e-3);
f = figure('Visible','off','Position',[0 0 950 340]); z = t>0.08&t<0.14; plot(t(z)*1000,i(z,:)); grid on; xlabel('Time (ms)'); ylabel('Grid current (A)'); title('Switched inverter: 25 to 50 kW step at 100 ms'); legend('a','b','c'); print(f,'-dpng','-r130','results/inverter.png'); close_system('inverter_model',0);
end
