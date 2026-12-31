function w = load_city(name)
%LOAD_CITY  NASA POWER hourly weather for 2023, local solar time.
L = strsplit(fileread(fullfile(fileparts(mfilename('fullpath')),'data',[name '.csv'])),newline);
d = dlmread(fullfile(fileparts(mfilename('fullpath')),'data',[name '.csv']),',',find(startsWith(L,'YEAR'),1),0);
assert(size(d,1)==8760&&all(d(:)>-900),'incomplete weather'); w.T = d(:,5); w.dew = d(:,6); w.G = d(:,7); w.name = strrep(name,'_',' ');
end
