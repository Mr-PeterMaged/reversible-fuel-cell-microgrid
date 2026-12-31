function build_models()
%BUILD_MODELS  Generate day_model.slx (seconds to hours) and inverter_model.slx (microseconds).
load_system('fl_lib'); load_system('nesl_utility'); E = 'fl_lib/Electrical/'; H = 'fl_lib/Thermal/';
% ---- Day model. Run-time: c, z, wx = [t P_stack_W To(K)], T0 (K), m0, Ns, Ac
[m,f,a,w] = start('day_model');
a('simulink/Sources/From Workspace','Wanted power',[30 100],'VariableName','wx','SampleTime','60','Interpolate','off','OutputAfterFinalValue','Holding final value'); a('simulink/Signal Routing/Demux','split',[130 90],'Outputs','2'); w('Wanted power/1','split/1');
a('simulink/User-Defined Functions/MATLAB Function','DC-DC control',[220 60]); ch = find(sfroot,'-isa','Stateflow.EMChart','Path',[m '/DC-DC control']); ch.ChartUpdate = 'DISCRETE'; ch.SampleTime = '60';
ch.Script = sprintf(['function [I,P,Qc] = control(Pw,T,mh,To,c,z,Ns,Ac)\n%%#codegen\n%% Current that gives the wanted power at the present temperature and tank pressure.\np = max(2,30*mh/z.tank); [P,~,q,i] = stack_step(c,Ns*Ac,T-273.15,p,Pw); I = i*Ac;\nQc = min(0,-(q-z.ely*c.G*(c.Tmax+273.15-To)+20*z.ely*(T-273.15-c.Tmax)));\nend\n']);
for q = {'c','z','Ns','Ac'}, d = ch.find('-isa','Stateflow.Data','Name',q{1}); d.Scope = 'Parameter'; d.Tunable = false; end
w('split/1','DC-DC control/1'); a('nesl_utility/Simulink-PS Converter','I',[330 60],'Unit','A'); w('DC-DC control/1','I/1');
a([E 'Electrical Sources/Controlled Current Source'],'DC-DC converter',[430 60]); a([E 'Electrical Elements/Electrical Reference'],'ground',[430 260]); a('nesl_utility/Solver Configuration','Solver',[330 260]); w('Solver/RConn1','ground/LConn1');
b = a('nesl_utility/Simscape Component','Reversible stack',[560 60]); set_param(b,'Position',[560 60 650 160],'SourceFile','reversible_cell'); for q = {'cells','Ns';'A','Ac';'i0','c.i0';'al','c.alpha';'R0','c.R';'Rt','c.Rt';'ix','c.ix'}', set_param(b,q{1},q{2}); end
w('I/RConn1','DC-DC converter/RConn1'); w('DC-DC converter/RConn2','ground/LConn1'); w('DC-DC converter/LConn1','Reversible stack/LConn1'); w('Reversible stack/LConn2','ground/LConn1');
a([H 'Thermal Elements/Thermal Mass'],'Stack heat capacity',[720 60],'mass','c.Ct*z.ely/1000','sp_heat','1000','T_specify','on','T_priority','High','T','T0'); a([H 'Thermal Elements/Thermal Resistance'],'Heat loss',[720 180],'resistance','1/(z.ely*c.G)'); a([H 'Thermal Sources/Controlled Temperature Source'],'Outside',[820 180]); a([H 'Thermal Elements/Thermal Reference'],'cold',[920 260]);
w('Reversible stack/RConn1','Stack heat capacity/LConn1'); w('Heat loss/LConn1','Stack heat capacity/LConn1'); w('Heat loss/RConn1','Outside/LConn1'); w('Outside/RConn2','cold/LConn1'); a('nesl_utility/Simulink-PS Converter','To',[720 260],'Unit','K'); w('split/2','To/1'); w('To/RConn1','Outside/RConn1');
a([H 'Thermal Sensors/Temperature Sensor'],'Thermometer',[820 60]); w('Thermometer/LConn1','Stack heat capacity/LConn1'); w('Thermometer/RConn1','cold/LConn1'); a('nesl_utility/PS-Simulink Converter','T',[920 60],'Unit','K'); w('Thermometer/RConn2','T/LConn1');
a('nesl_utility/PS-Simulink Converter','H2 flow',[720 340],'Unit','kg/s'); w('Reversible stack/RConn2','H2 flow/LConn1'); a('simulink/Continuous/Integrator','Tank kg',[820 340],'InitialCondition','m0'); w('H2 flow/1','Tank kg/1');
a('simulink/Math Operations/Gain','Pressure bar',[920 340],'Gain','30/z.tank'); a('simulink/Discontinuities/Saturation','2 bar minimum',[1010 340],'LowerLimit','2','UpperLimit','100'); w('Tank kg/1','Pressure bar/1'); w('Pressure bar/1','2 bar minimum/1'); a('nesl_utility/Simulink-PS Converter','p',[470 160],'Unit','1'); w('2 bar minimum/1','p/1'); w('p/RConn1','Reversible stack/LConn3');
a('simulink/Discrete/Unit Delay','T sample',[1010 60],'SampleTime','60','InitialCondition','T0'); a('simulink/Discrete/Unit Delay','m sample',[1010 420],'SampleTime','60','InitialCondition','m0'); w('T/1','T sample/1'); w('Tank kg/1','m sample/1'); w('T sample/1','DC-DC control/2'); w('m sample/1','DC-DC control/3'); w('split/2','DC-DC control/4');
a('nesl_utility/Simulink-PS Converter','Qc',[430 420],'Unit','W'); a([H 'Thermal Sources/Controlled Heat Flow Rate Source'],'Cooling',[560 420]); w('DC-DC control/3','Qc/1'); w('Qc/RConn1','Cooling/RConn1'); w('Cooling/LConn1','Stack heat capacity/LConn1'); w('Cooling/RConn2','cold/LConn1');
a('simulink/Signal Routing/Mux','log',[1120 100],'Inputs','3'); w('T sample/1','log/1'); w('m sample/1','log/2'); w('DC-DC control/2','log/3'); a('simulink/Sinks/Out1','y',[1200 100]); w('log/1','y/1'); finish(m,f,'5','(0:60:wx(end,1))''','wx(end,1)','ode23t','1e-6');
% ---- Inverter. Run-time: inv (Vdc V L R fsw Ts P1 P2 tstep)
[m,f,a,w] = start('inverter_model');
a('simulink/User-Defined Functions/MATLAB Function','Current control',[220 60]); ch = find(sfroot,'-isa','Stateflow.EMChart','Path',[m '/Current control']); ch.ChartUpdate = 'DISCRETE'; ch.SampleTime = '1/inv.fsw';
ch.Script = sprintf(['function d = control(i,t,inv)\n%%#codegen\n%% dq current control with grid feed-forward and decoupling; half a period of delay is advanced in angle.\npersistent x\nif isempty(x), x = [0;0]; end\n' ...
    'w = 2*pi*50; th = w*t; k = 2/3*[cos(th) cos(th-2*pi/3) cos(th+2*pi/3);-sin(th) -sin(th-2*pi/3) -sin(th+2*pi/3)]; y = k*i(:);\nP = inv.P1; if t>=inv.tstep, P = inv.P2; end\nr = [P/(1.5*inv.V);0]; e = r-y;\n' ...
    'Kp = inv.L*inv.fsw/4; Ki = Kp*inv.fsw/40; x = x+Ki/inv.fsw*e; v = Kp*e+x+[inv.V-w*inv.L*y(2);w*inv.L*y(1)];\ntd = th+w*1.0/inv.fsw; u = [cos(td) -sin(td);cos(td-2*pi/3) -sin(td-2*pi/3);cos(td+2*pi/3) -sin(td+2*pi/3)]*v;\n' ...
    'u = u-(max(u)+min(u))/2; d = min(0.98,max(0.02,0.5+u/inv.Vdc));\nend\n']); d = ch.find('-isa','Stateflow.Data','Name','inv'); d.Scope = 'Parameter'; d.Tunable = false;
a('simulink/Sources/Digital Clock','clock',[120 140],'SampleTime','1/inv.fsw'); w('clock/1','Current control/2'); a('simulink/Discrete/Unit Delay','Computation delay',[320 60],'SampleTime','1/inv.fsw','InitialCondition','0.5'); w('Current control/1','Computation delay/1');
a('simulink/Discrete/Zero-Order Hold','Duty',[400 60],'SampleTime','inv.Ts'); w('Computation delay/1','Duty/1'); a('simulink/Sources/Repeating Sequence','Carrier',[320 160],'rep_seq_t','[0 0.5 1]/inv.fsw','rep_seq_y','[0 1 0]'); a('simulink/Discrete/Zero-Order Hold','Carrier hold',[400 160],'SampleTime','inv.Ts'); w('Carrier/1','Carrier hold/1');
a('simulink/Logic and Bit Operations/Relational Operator','PWM',[490 80],'Operator','>'); w('Duty/1','PWM/1'); w('Carrier hold/1','PWM/2'); a('simulink/Signal Attributes/Data Type Conversion','double',[570 80],'OutDataTypeStr','double'); w('PWM/1','double/1'); a('nesl_utility/Simulink-PS Converter','gates',[650 80],'Unit','1'); w('double/1','gates/1');
b = a('nesl_utility/Simscape Component','Bridge',[760 60]); set_param(b,'Position',[760 60 840 180],'SourceFile','bridge'); w('gates/RConn1','Bridge/LConn1'); a([E 'Electrical Sources/DC Voltage Source'],'DC bus',[650 180],'v0','inv.Vdc'); a([E 'Electrical Elements/Electrical Reference'],'ground',[650 280]); a('nesl_utility/Solver Configuration','Solver',[540 280]);
w('DC bus/LConn1','Bridge/LConn2'); w('DC bus/RConn1','Bridge/LConn3'); w('DC bus/RConn1','ground/LConn1'); w('Solver/RConn1','ground/LConn1'); a([E 'Electrical Elements/Resistor'],'Neutral',[1240 420],'R','1e6'); w('Neutral/RConn1','ground/LConn1');
a('simulink/Signal Routing/Mux','currents',[1240 40],'Inputs','3'); ph = 'abc';
for k = 1:3
    y = 60+110*(k-1); a([E 'Electrical Elements/Resistor'],['R' ph(k)],[880 y],'R','inv.R'); a([E 'Electrical Elements/Inductor'],['L' ph(k)],[960 y],'l','inv.L','r','0','g','1e-9'); a([E 'Electrical Sensors/Current Sensor'],['I' ph(k)],[1040 y]); a([E 'Electrical Sources/AC Voltage Source'],['Grid ' ph(k)],[1140 y],'amp','inv.V','shift',sprintf('%d',90-120*(k-1)),'frequency','50');
    w(sprintf('Bridge/RConn%d',k),['R' ph(k) '/LConn1']); w(['R' ph(k) '/RConn1'],['L' ph(k) '/LConn1']); w(['L' ph(k) '/RConn1'],['I' ph(k) '/LConn1']); w(['I' ph(k) '/RConn2'],['Grid ' ph(k) '/LConn1']); w(['Grid ' ph(k) '/RConn1'],'Neutral/LConn1');
    a('nesl_utility/PS-Simulink Converter',['i' ph(k)],[1140 y+50],'Unit','A'); w(['I' ph(k) '/RConn1'],['i' ph(k) '/LConn1']); w(['i' ph(k) '/1'],sprintf('currents/%d',k));
end
a('simulink/Discrete/Zero-Order Hold','Sample',[120 60],'SampleTime','1/inv.fsw'); w('currents/1','Sample/1'); w('Sample/1','Current control/1'); a('simulink/Sinks/Out1','y',[1320 50]); w('currents/1','y/1'); finish(m,f,'inv.Ts','(0:inv.Ts:0.2)''','0.2','ode23t','1e-4');
end
function [m,f,a,w] = start(m)
f = fullfile(fileparts(mfilename('fullpath')),[m '.slx']); if bdIsLoaded(m), close_system(m,0); end, if exist(f,'file'), delete(f); end, new_system(m);   % generated file
a = @(l,n,p,varargin) add_block(l,[m '/' n],'Position',[p p(1)+50 p(2)+36],varargin{:}); w = @(x,y) add_line(m,x,y,'autorouting','on');
end
function finish(m,f,step,times,stop,solver,tol)
set_param(m,'Solver',solver,'RelTol',tol,'MaxStep',step,'SaveFormat','Array','SaveOutput','on','SaveTime','on','ReturnWorkspaceOutputs','on','OutputOption','SpecifiedOutputTimes','OutputTimes',times,'StopTime',stop); save_system(m,f); close_system(m);
end
