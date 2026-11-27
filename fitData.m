function [hf, thd,pse,jnd, slope75,slope50, p] = fitData(data)

if nargin == 0
    data(:, 1) = (1:7)';
    data(:, 2) = [0 0.1 0.2 0.6 0.7 0.8 1]'*10;
    data(:, 3) = 10*ones(7, 1);
end

depthLevels = data(:, 1);
numCorrect = round(data(:, 2));
nTrialsPerLevel = data(:, 3);
pCorrect =  numCorrect./nTrialsPerLevel;



p = fitFunction(depthLevels, numCorrect, nTrialsPerLevel);
thd1 = invPsymet(0.25, p);
thd2 = invPsymet(0.75, p);
pse = invPsymet(0.5, p);
thd = thd2-thd1;
jnd = (thd2-thd1)/2;
slope75=normSlope(thd2, p);
slope50=normSlope(pse, p);


sLevel=linspace(min(depthLevels), max(depthLevels),30);
fitData = psymet(sLevel,p);

hf = figure;
x = min(depthLevels) + abs(min(depthLevels))*0.1;
%keyboard
%pCorrect(1) = NaN;
plot(depthLevels,pCorrect, 'bo')
hold on;
plot(sLevel,fitData, 'r-', 'LineWidth', 3);
set(gca, 'ylim', [0 1]);
text(x, 0.55, ['PSE=', num2str(pse(1))]);
text(x, 0.60, ['Thd(0.25)=', num2str(thd1)]);
text(x, 0.65, ['Thd(0.75)=', num2str(thd2)]);
text(x, 0.70, ['JND=', num2str(jnd(1))]);
fprintf('threshold:  %.2f,  %.2f\n',thd1, thd2);
fprintf('PSE CI: %.2f\n',pse(1));
fprintf('JND CI: %.2f\n',jnd(1));
fprintf('\n');


function p = fitFunction(depthLevels, numCorrect, nTrialsPerLevel)

A = [min(depthLevels), 1];   %minimum init guess
B = [max(depthLevels), 10];   % max
n = 10;   %try n times and choose the best

option = optimset('MaxFunEvals', 10000);

for i = 1:n
    AB = unifrnd(A, B);
    [p{i}, fval(i)] = fminsearch( @functionErr,AB,option,depthLevels,nTrialsPerLevel,numCorrect);
end

[minFval, ind] = min(fval);

if sum(find(abs(fval-minFval)<0.001)) < 2
    warning('The results is not stable!!!!!!!');
end
p = p{ind};
return;


function e = functionErr( p, stimlev, ntrials, ncorrect)
wpc = psymet(stimlev, p);
e = -sum(log( binopdf(ncorrect,ntrials,wpc) ));

e = sum((ncorrect./ntrials-wpc).^2);
return

function y = psymet(x, p)
y=normcdf1(x, p);
return

function y = invPsymet(x, p)
y=norminv1(x, p);
return

function y=normcdf1(x, p)
%y=normcdf(x, p(1), p(2))/2+0.5;
y=normcdf(x,  p(1), p(2));

return

function y=norminv1(x, p)
%x = (x-0.5)*2;
%y=(norminv(x, p(1), p(2)));
y=norminv(x, p(1), p(2));
return

function y=normSlope(x, p)
y=normpdf(x, p(1), p(2));
return
