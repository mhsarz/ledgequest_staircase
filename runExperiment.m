function [par] = runExperiment(par)

% Create timestamp for unique filenames
timestamp = datestr(now, 'yyyymmdd_HHMMSS');

%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%% QUEST BOUNDS %%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%   - clampLo / clampHi: hard clamps applied to every QuestQuantile call
%               so no test value ever leaves the plausible range, regardless
%               of posterior drift
% -------------------------------------------------------------------------
clampLo  = log10(0.1);   % ~0.1 arcsec  (sub-pixel anyway)
clampHi  = par.startValue;   % ~400 arcsec  (hard upper limit)

% Screen Colour
bg_colour = [30 30 30]; % Background colour

Screen('Preference','SkipSyncTests',1); % skips various tests on the video hardware if the script works fine on your computer
[window,rect]=Screen('OpenWindow', 0, bg_colour, [],[], 2, 4);
Screen('BlendFunction', window, 'GL_SRC_ALPHA', 'GL_ONE_MINUS_SRC_ALPHA'); % enable anti-aliasing
%[X,Y] = RectCenter(rect);   % set centre of screen
XY = getCalibration;

% Screen Dimensions
viewDistance = 47;  %cm
screenX = 1920;
screenY = 1200;
screenWidth = 52;

globalDepth = 0; %arcsec

numDots = 8000*1.0;  % number of dots displayed to screen %  0.7 or 5600 total for Brittney's exp
% numDots = 8000*0.4;  % number of dots displayed to screen %30% off Bob
dotColor = 160;
% dotSize = 10;
dotSize = 4; % Brittney's exp was 0.4

fixationLineThickness = 5;
fixationLength = 120;
fixationColor = [255 255 255];
fixationTime = 1;  %second

d = fixationLength/2; % half length
fixation = [[0 0 -d d]+screenX/2; [-d d 0 0]+screenY/2 ];

eyes = [0 1];

% Intro screen describing/instructing about the experiment
Screen('TextSize',window,20); % text size

textMode1=['You will see two fields of dots. \n One on the upper part of the screen and the other '...
    'on the lower part of the screen. \n Please indicate whether the upper or lower dots appear '...
    'in front (closer to you). \n If the upper dots are in front the press up arrow. \n If the lower '...
    'dots are in front press the down arrow. \n Press any key to begin.'];
for i = 1:2
    Screen('SelectStereoDrawBuffer',window,eyes(i));
    DrawFormattedText(window,textMode1,'center','center',255,1000, 1,[],5);
end
Screen('Flip',window);
HideCursor;
KbWait;

%% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%% TEST TRIALS %%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Initialize both staircases
stair = initializeStaircase(par);
% stair2 = initializeStaircase(par2);

img = [];

%% Main interleaved loop
escaped = false;
globalTrialNumber = 0;
while ~stair.finished
    % Check if staircases finished
    if stair.finished
        break
    end
    
    % Increment global trial counter
    globalTrialNumber = globalTrialNumber + 1;
    
    % Run trial for selected staircase
    [stair, escaped] = runTrial(stair, globalTrialNumber);
    if escaped
        break;
    end
    
    WaitSecs(0.5);
end

%% Final display
if ~escaped
    % Exit Screen
    Screen('TextSize',window,20); % text size
    
    textMode1=['Thank you for participating! \n The session is complete. \n Please inform the experimenter you are done. \n Press any key to exit.'];
    for i = 1:2
        Screen('SelectStereoDrawBuffer',window,eyes(i));
        DrawFormattedText(window,textMode1,'center','center',255,1000, 1,[],5);
    end
    Screen('Flip', window);
    KbStrokeWait;
end

%% Cleanup
ShowCursor;
Screen('CloseAll');

%% Package results
allResults.staircase = stair;
% allResults.staircase2 = stair2;
allResults.escaped = escaped;

% Save Results
saveResultsToCSV(allResults);

% Plot both staircases
%% Plot both staircases
if ~escaped
    plotBothStaircases(stair);
end

%%
function [stair, escaped] = runTrial(stair, globalTrialNumber)
% Run a single trial for a staircase

escaped = false;

% Increment trial count
stair.trialCount = stair.trialCount + 1;

for i = 1:2
    Screen('SelectStereoDrawBuffer',window, eyes(i));
    Screen('FillRect', window, bg_colour);
    Screen('DrawLines',window, fixation, fixationLineThickness, fixationColor,  XY{i});
end
Screen('Flip',window);
WaitSecs(fixationTime);

%% Draw Stimulus
    
%%%%% DRAW DOTS %%%%%
% Get disparity from QUEST (in log arcsec)
% tTest = QuestQuantile(stair.q);
% disparity_arcsec = 10^tTest;
% stair.currentValueUnsigned = disparity_arcsec;
% stair.currentValue = disparity_arcsec * (2*randi([0, 1]) - 1); % randomly select cross or uncrossed
% 
% currentDisparity = deg2pix(stair.currentValue/60/60, viewDistance, screenWidth, screenX);



% Buffer or Real Trials
if stair.trialCount <= stair.bufferTrials
    % Buffer trials - simple staircase
    stair.currentValueUnsigned = stair.bufferCurrentValue;
    stair.currentValue = stair.bufferCurrentValue * (2*randi([0, 1]) - 1);
    currentDisparity = deg2pix(stair.currentValue/60/60, viewDistance, screenWidth, screenX);
else 
    % Get disparity from QUEST (in log arcsec)
    % This fixes the offset of the first value (with quantile it's tGuess + offset)
    if stair.trialCount == stair.bufferTrials + 1  % if First QUEST trial
        % Initialize QUEST at end of buffer trials
        finalBufferValue = log10(abs(stair.bufferCurrentValue));

        % Lower Edge is 0.1 arcsec or -1 logspace (upper bound still
        % 2*finalBuffer)
        lowerBound = clampLo; % -1
        pdCenter = (2 * finalBufferValue + lowerBound) / 2;
        pdRange = 2 * finalBufferValue - lowerBound;
        dynamicTGuessSd = finalBufferValue / 4;
        % stair.q = QuestCreate(finalBufferValue, stair.tGuessSd, stair.pThreshold, stair.beta, stair.delta, stair.gamma, [], finalBufferValue*2); % Initialize Quest Staircase
        stair.q = QuestCreate(pdCenter, dynamicTGuessSd, stair.pThreshold, stair.beta, stair.delta, stair.gamma, [], pdRange);
        stair.q.tGuess = finalBufferValue;
        tTest = stair.q.tGuess;  % or QuestMean(stair.q)
    else
        tTest = QuestQuantile(stair.q);
        % CLAMP tTest to clampLo and clampHi
        % tTest is clamped before converting to a disparity and before
        % being passed to QuestUpdate, so the posterior always stays consistent
        % with what was actually presented.
        tTest = max(min(tTest, clampHi), clampLo);
    end
    % tTest = QuestQuantile(stair.q);
    disparity_arcsec = 10^tTest;
    stair.currentValueUnsigned = disparity_arcsec;
    stair.currentValue = disparity_arcsec * (2*randi([0, 1]) - 1); % randomly select cross or uncrossed
    
    currentDisparity = deg2pix(stair.currentValue/60/60, viewDistance, screenWidth, screenX);
end








% Define Dot Coordinates  
globalDisparity = deg2pix(globalDepth/60/60, viewDistance, screenWidth, screenX);
dots = generateDots(numDots, screenX, screenY, currentDisparity, globalDisparity);

for i = 1:2
    Screen('SelectStereoDrawBuffer',window,eyes(i));
    Screen('FillRect',window, bg_colour);
    Screen('DrawDots', window, dots{i}, dotSize, dotColor, XY{i},1);
end
t0 = clock; % mark the time that the stimulus gets presented
Screen('Flip',window);

r = kbresponse;
%r=1;
%im = Screen('GetImage', window);
%img{trial} = im(1:par.screenY/2, :, 1);

if r==0
    sca; Screen('CloseAll'); return;
end
t1 = clock;

% Record trial data
stair.trials(end+1) = stair.currentValueUnsigned;
stair.responses(end+1) = r;
stair.globalTrialNumbers(end+1) = globalTrialNumber;
stair.reactionTimes(end+1) = etime(t1,t0); % Response time is the time elapsed from presentation of stimulus to the response

if r == -1
    escaped = true;
    return;
end

% Determine if response was correct
if (stair.currentValue>=0 && r==1) || (stair.currentValue < 0 && r==2)
    isCorrect = 1;
else
    isCorrect = 0;
end

% Record correctness
stair.correctness(end+1) = isCorrect;

% % Update QUEST
% stair.q = QuestUpdate(stair.q, tTest, isCorrect);

% Update QUEST or Buffer
if stair.trialCount <= stair.bufferTrials % Buffer trials - simple staircase
    if isCorrect
        stair.bufferCurrentValue = stair.bufferCurrentValue - stair.bufferStep;
    else
        stair.bufferCurrentValue = stair.bufferCurrentValue + stair.bufferStep;
    end
else  % QUEST trials
    stair.q = QuestUpdate(stair.q, tTest, isCorrect);
    fprintf('Trial %d | QUEST: SD %.4f log-arcsec\n', stair.trialCount, QuestSd(stair.q));
    
    stair.trialSD(end+1) = 10^QuestSd(stair.q);
    
    if stair.trialCount >= 20 && QuestSd(stair.q) <= 0.15
        stair.finished = true;
        fprintf('Trial %d | QUEST: SD %.4f log-arcsec, reached threshold so we quit\n', stair.trialCount, QuestSd(stair.q));
        threshold_log = QuestMean(stair.q);
        threshold_sd = QuestSd(stair.q);
        stair.threshold = 10^threshold_log; 
        stair.thresholdSD = 10^threshold_sd;
        stair.quest = stair.q;
    end
end

% pause after reponse
for i = 1:2
    Screen('SelectStereoDrawBuffer',window,eyes(i));
    Screen('FillRect',window,bg_colour);
end
Screen('Flip', window); 

% Check max trials
if stair.trialCount == stair.params.maxTrials
    stair.finished = true;
    fprintf('%s: Maximum trials reached\n', stair.params.name);
    
    threshold_log = QuestMean(stair.q);
    threshold_sd = QuestSd(stair.q);
    stair.threshold = 10^threshold_log; 
    stair.thresholdSD = 10^threshold_sd;
    stair.quest = stair.q;
end

end

function plotBothStaircases(stair)
% Plot results from both staircases

figure('Name', 'Stereoacuity Threshold', 'Position', [100 100 1200 400]);

% Staircase 1 plots
% Plot 1: Disparity over trials
subplot(1,3,1);
plot(1:length(stair.trials), stair.trials, 'b-o', 'MarkerSize', 4);
xlabel('Trial Number');
ylabel('Disparity (arcsec)');
title('Disparity Threshold');
grid on;
% add threshold line (yline requires R2018b+; using plot for R2016b compatibility)
hold on
threshVal1 = -10.^QuestMean(stair.q);
xlims1 = xlim;
plot(xlims1, [threshVal1 threshVal1], 'r--', 'LineWidth', 2);
text(xlims1(2), threshVal1, 'Final Estimate', 'Color', 'r', 'VerticalAlignment', 'bottom');

% Plot 2: Final Threshold
subplot(1,3,2);
if stair.practiceFlag == 0
    lastTrials = (length(stair.trials)):length(stair.trials);
else
    lastTrials = (length(stair.trials)-10):length(stair.trials);
end
plot(lastTrials, stair.trials(lastTrials), 'b-o', 'MarkerSize', 4);
% ax.YAxis.Exponent requires R2018b+; use manual tick formatting instead
ax = gca;
yTickVals = get(ax, 'YTick');
set(ax, 'YTickLabel', arrayfun(@(v) sprintf('%.4g', v), yTickVals, 'UniformOutput', false));
xlabel('Trial Number');
ylabel('Disparity (arcsec)');
title('Disparity Threshold');
grid on;
% add threshold line (yline requires R2018b+; using plot for R2016b compatibility)
hold on
xlims2 = xlim;
threshMean2  = 10.^QuestMean(stair.q);
threshLow2   = 10.^(QuestMean(stair.q) - QuestSd(stair.q));
threshHigh2  = 10.^(QuestMean(stair.q) + QuestSd(stair.q));
plot(xlims2, [threshMean2  threshMean2],  'r--', 'LineWidth', 2);
text(xlims2(2), threshMean2, 'Final Estimate', 'Color', 'r', 'VerticalAlignment', 'bottom');
plot(xlims2, [threshLow2   threshLow2],   'r:',  'LineWidth', 1.5);
plot(xlims2, [threshHigh2  threshHigh2],  'r:',  'LineWidth', 1.5);

% Plot 3: Poster probability distribution
subplot(1,3,3);
x = linspace(stair.q.tGuess - stair.q.tGuessSd, stair.q.tGuess + stair.q.tGuessSd, 100);
y = QuestPdf(stair.q, x);
plot(x, y, 'LineWidth', 2);
hold on
% xline requires R2018b+; using plot with ylim for R2016b compatibility
ylims3    = ylim;
questMean = QuestMean(stair.q);
questSdV  = QuestSd(stair.q);
plot([questMean questMean],                   ylims3, 'r--', 'LineWidth', 2);
text(questMean, ylims3(2), 'Mean', 'Color', 'r', 'VerticalAlignment', 'top');
hold on
plot([questMean - questSdV, questMean - questSdV], ylims3, 'r:', 'LineWidth', 1.5);
plot([questMean + questSdV, questMean + questSdV], ylims3, 'r:', 'LineWidth', 1.5);
xlabel('Log Disparity (arcsec)');
ylabel('Probability Density');
title('Posterior Distribution');
legend('PDF', 'Threshold Estimate', 'Location', 'best');
grid on;

subfolder = 'ledgeTest_staircase/ledgeTestData';

if ~exist(subfolder, 'dir')
    mkdir(subfolder);
end

if stair.practiceFlag == 0
    filename = fullfile(subfolder,sprintf('practice_%s_ledge_%s.png', stair.subjectName, timestamp));
else
    filename = fullfile(subfolder,sprintf('%s_ledge_%s.png', stair.subjectName, timestamp));
end
saveas(gcf, filename);

end

function saveResultsToCSV(allResults)
% Save staircase results to CSV files

subfolder = 'ledgeTest_staircase/ledgeTestData';
if ~exist(subfolder, 'dir')
    mkdir(subfolder);
end

% Save summary data
% Note: writecell requires R2019a+; using manual fprintf for R2016b compatibility
if allResults.staircase.practiceFlag == 0
    summaryFilename = fullfile(subfolder,sprintf('practice_%s_ledge_staircase_summary_%s.csv', allResults.staircase.subjectName, timestamp));
else
    summaryFilename = fullfile(subfolder,sprintf('%s_ledge_staircase_summary_%s.csv', allResults.staircase.subjectName, timestamp));
end
fid = fopen(summaryFilename, 'w');
fprintf(fid, 'ThresholdArcsec,ThresholdSDArcsec,Beta,Delta,Gamma,NumTrials\n');
fprintf(fid, '%f,%f,%f,%f,%f,%d\n', ...
    allResults.staircase.threshold, allResults.staircase.thresholdSD, ...
    allResults.staircase.beta, allResults.staircase.delta, ...
    allResults.staircase.gamma, allResults.staircase.trialCount);
fclose(fid);
fprintf('Summary saved to: %s\n', summaryFilename);

% Save detailed trial-by-trial data for Staircase 1
if ~isempty(allResults.staircase.trials)
    if allResults.staircase.practiceFlag == 0
        detailFilename1 = fullfile(subfolder,sprintf('practice_%s_ledge_stair_trials_%s.csv', allResults.staircase.subjectName, timestamp));
        Filename1 = strcat(fullfile(subfolder,sprintf('practice_%s_ledge_stair_trials_%s', allResults.staircase.subjectName, timestamp)));
    else
        detailFilename1 = fullfile(subfolder,sprintf('%s_ledge_stair_trials_%s.csv', allResults.staircase.subjectName, timestamp));
        Filename1 = strcat(fullfile(subfolder,sprintf('%s_ledge_stair_trials_%s', allResults.staircase.subjectName, timestamp)));
    end
    maxTrials1 = length(allResults.staircase.trials);
    
    trialTable1 = table(allResults.staircase.globalTrialNumbers', (1:maxTrials1)', allResults.staircase.trials', ...
                       allResults.staircase.responses', allResults.staircase.correctness', allResults.staircase.reactionTimes',allResults.staircase.trialSD', ...
                       'VariableNames', {'GlobalTrialNumber', 'StaircaseTrialNumber', 'DisparityArcSec', 'Response', 'Correct', 'ReactionTimeS', 'TrialSD'});
    writetable(trialTable1, detailFilename1);
    save(Filename1, 'stair');
    fprintf('Staircase 1 trials saved to: %s\n', detailFilename1);
end
end

function stair = initializeStaircase(params)
% Initialize a staircase structure

stair.params = params;
stair.startValue = params.startValue;
stair.currentValue = params.startValue;
stair.currentValueUnsigned = params.startValue;
% stair.direction = params.startDirection;
stair.range = params.range;
stair.tGuessSd = params.tGuessSd; % Standard deviation of guess (log scale)
stair.pThreshold = params.pThreshold; % Threshold criterion (75% correct)
stair.beta = params.beta; % Steepness of psychometric function
stair.delta = params.delta; % Lapse rate
stair.gamma = params.gamma; % Guess rate (0.5 for 2AFC)
% stair.q = QuestCreate(stair.currentValue, stair.tGuessSd, stair.pThreshold, stair.beta, stair.delta, stair.gamma, [], stair.range);
stair.normalizePdf = 1; % Normalize pdf for better performance
stair.subjectName = params.subjectName;
stair.trialCount = 0;
stair.bufferTrials = params.bufferTrials;
stair.bufferStep = params.bufferStep; % arcsec
stair.bufferCurrentValue = 10^params.startValue;

stair.trials = [];
stair.responses = [];
stair.correctness = [];
stair.globalTrialNumbers = [];
stair.reactionTimes = [];
stair.trialSD = [];
stair.threshold = NaN;
stair.thresholdSD = NaN;
stair.finished = false;
stair.quest = NaN;
stair.practiceFlag = params.practiceFlag;

end

end