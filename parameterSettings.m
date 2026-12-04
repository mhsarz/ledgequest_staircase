function par = parameterSettings()

% INITIALIZATION

prompt={'Participant ID:', 'Practice (0) or Full Experiment (1):', 'Include Buffer Trials (0 or 1):', ...
        'Rig (flicker or old):', 'Eye Tracking (0 or 1):'};
name='Ledge Test Parameters';
numlines=1;
defaultanswer={'test','0','0','flicker','1'};
options.Resize='on';
options.WindowStyle='normal';
options.PromptFontSize=12;  % Increase font size
answer=inputdlg(prompt,name,numlines,defaultanswer,options);
if isempty(answer)
    error('Ledge test cancelled.');
end
subjectName = answer{1};
practiceFlag = str2double(answer{2});
bufferFlag = str2double(answer{3});
rigName = strtrim(answer{4});
eyeTrackingFlag = str2double(answer{5});
% QUEST staircase procedure

% Returns: allResults structure with data

%% Rig (display + eye tracker)
par.rig = rigSettings(rigName);
par.eyeTracking = eyeTrackingFlag == 1;
if par.eyeTracking && ~par.rig.hasEyeTracker
    warning('Rig "%s" has no eye tracker: eye tracking switched off.', par.rig.name);
    par.eyeTracking = false;
end

%% Define parameters
% Staircase Parameters:
par.startValue = log10(400); % Initial guess: 400 arcsec (log scale)
par.tGuessSd = 1.0; % Standard deviation of guess (log scale)
par.pThreshold = 0.75; % Threshold criterion (75% correct)
par.beta = 2.5; % Steepness of psychometric function
% Citation for 4.3: Serrano-Pedraza, I., Brash, C., Read, J. C. A., & Vancleef, K. (2020). Efficient estimation of stereo thresholds: What slope should be assumed for the psychometric function? PLOS ONE, 15(1), e0226822.
par.delta = 0.01; % Lapse rate
par.gamma = 0.5; % Guess rate (0.5 for 2AFC)
par.startDirection = -1;  % Start going up
par.name = 'Staircase (Ascending)';
par.subjectName = subjectName;
par.range = par.startValue*2;
par.practiceFlag = practiceFlag;
par.bufferTrials = bufferFlag * 10; % Add 10 buffer trials if bufferFlag is 1
par.bufferStep = 25; % arcsec

if practiceFlag == 0
    par.maxTrials = 10 + par.bufferTrials;
else
    par.maxTrials = 50 + par.bufferTrials;
end
