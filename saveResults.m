function saveResults(par, saveFlag)

if nargin == 1
    saveFlag = 1;
end

length(par.response)
if length(par.response)~=par.numTrials
    return;
end

fileDir = 'ledgeTest_staircase/ledgeTestData/';
[~, ~] = mkdir(fileDir);
% create output file name
% create output file name
ck=clock;
if par.practiceFlag
    filename = strcat(fileDir, par.subjectName, '_prac_', num2str(ck(2)), num2str(ck(3)), num2str(ck(4)), num2str(ck(5)));
else
    filename = strcat(fileDir, par.subjectName, '_', num2str(ck(2)), num2str(ck(3)), num2str(ck(4)), num2str(ck(5)));
end
par.filenameCSV = [filename, '.csv'];

disparity = par.trialsSeq(:, 2)';
correct = (disparity>=0 & par.response==1) | (disparity<0 & par.response==2) ;
par.correct = correct;
correct(disparity<0) = 1-correct(disparity<0);   % to fit psymet function


if saveFlag
    save(filename, 'par');
    saveCSV(par);
end

d = unique(disparity);
data = [];
pc = [];
for i = 1:length(d)
    ind = disparity==d(i);
    pc(i) = mean(correct(ind));
    data(i, 1) = d(i);
    data(i, 2) = sum(correct(ind));
    data(i, 3) = sum(ind);
end


if par.practiceFlag
    figure;
    plot(d, pc, '*-');
    xlabel('Depth');
    ylabel('% Top Ledge in Front');
    title('Ledge test');
else
    h = fitData(data);
    print(h,[filename, '.pdf'],'-dpdf','-r0');
end

function saveCSV(par)
% write header to file
fh = fopen(par.filenameCSV, 'w');
fprintf(fh, '# ============================================================\r\n');
fprintf(fh, '%s,%s,%s,%s,%s,%s\r\n',  'block', 'depth', 'globalDepth', 'response', 'responseTime', 'correct');
for trial = 1:par.numTrials
    block = par.trialsSeq(trial, 1);
    depth = par.trialsSeq(trial, 2);
    globalDepth = par.trialsSeq(trial, 3);
    fprintf(fh, '%d,%f,%f,%f,%f,%d\r\n',  block, depth, globalDepth, par.response(trial), par.responseTime(trial), par.correct(trial));
end
fclose(fh);
