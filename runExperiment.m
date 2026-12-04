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

%% Rig settings (see rigSettings.m)
rig = par.rig;

% Screen Colour
bg_colour = [30 30 30]; % Background colour

% Screen Dimensions
viewDistance = rig.viewDistanceCm;  %cm
screenX = rig.screenX;
screenY = rig.screenY;
screenWidth = rig.screenWidthCm;

globalDepth = 0; %arcsec

numDots = rig.numDots;   % same dot density (dots/deg^2) as the original 8000 dots at 1920x1200
dotColor = 160;
dotSize = rig.dotSize;   % same size in degrees as the original 4 px

fixationLineThickness = rig.fixationWidth;
fixationLength = rig.fixationLength;
fixationColor = [255 255 255];

d = fixationLength/2; % half length
fixation = [[0 0 -d d]+screenX/2; [-d d 0 0]+screenY/2 ];

eyes = [0 1];

fprintf('Rig "%s": %dx%d px, %.1f cm wide, %.0f cm away -> %.1f arcsec/pixel\n', ...
    rig.name, screenX, screenY, screenWidth, viewDistance, rig.arcsecPerPixel);
fprintf('Dots: %d of %d px; cross %d px; eye tracking %d\n', numDots, dotSize, fixationLength, par.eyeTracking);

XY = getCalibration(rig.offsetsFile);
% gaze target = midpoint of the two eyes' cross centres
fixTargetPx = [screenX/2 screenY/2] + (XY{1} + XY{2})/2;

ET = [];
window = [];
stair = initializeStaircase(par);
escaped = false;

try
    Screen('Preference','SkipSyncTests',1); % skips various tests on the video hardware if the script works fine on your computer
    [window,rect]=Screen('OpenWindow', 0, bg_colour, [],[], 2, 4);
    Screen('BlendFunction', window, 'GL_SRC_ALPHA', 'GL_ONE_MINUS_SRC_ALPHA'); % enable anti-aliasing

    if par.eyeTracking
        ET = etInit(rig);
        ET.sendMessage(sprintf('SESSION_START %s %s', par.subjectName, timestamp));
    end

    % Intro screen describing/instructing about the experiment
    textMode1=['You will see two fields of dots. \n One on the upper part of the screen and the other '...
        'on the lower part of the screen. \n Please indicate whether the upper or lower dots appear '...
        'in front (closer to you). \n If the upper dots are in front the press up arrow. \n If the lower '...
        'dots are in front press the down arrow. \n Press any key to begin.'];
    drawStereoText(window, textMode1, rig);
    Screen('Flip',window);
    HideCursor;
    KbStrokeWait;

    %% %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    %%%%% TEST TRIALS %%%%%
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

    img = [];

    %% Main loop
    globalTrialNumber = 0;
    while ~stair.finished
        % Increment global trial counter
        globalTrialNumber = globalTrialNumber + 1;

        % Run trial
        [stair, escaped] = runTrial(stair, globalTrialNumber);
        if escaped
            break;
        end

        WaitSecs(0.5);
    end

    %% Final display
    if ~escaped
        textMode1=['Thank you for participating! \n The session is complete. \n Please inform the experimenter you are done. \n Press any key to exit.'];
        drawStereoText(window, textMode1, rig);
        Screen('Flip', window);
        KbStrokeWait;
    end
catch err
    % make sure the screen closes and whatever was collected gets saved
    escaped = true;
    fprintf(2, 'ERROR during the session: %s\n', err.message);
    saveEverything();
    ShowCursor; sca;
    rethrow(err);
end

%% Cleanup
ShowCursor;
Screen('CloseAll');

saveEverything();

% Plot staircase
if ~escaped
    plotBothStaircases(stair);
end

%%
function saveEverything()
    % Package results
    allResults.staircase = stair;
    allResults.escaped = escaped;
    allResults.rig = rig;

    % Save Results
    try
        saveResultsToCSV(allResults);
    catch saveErr
        fprintf(2, 'Could not save the CSV results: %s\n', saveErr.message);
        save(fullfile(pwd, sprintf('EMERGENCY_%s_%s.mat', par.subjectName, timestamp)), 'stair');
    end

    % Save gaze data (Titta .mat: samples, event messages, tracker info)
    if ~isempty(ET)
        try
            ET.sendMessage('SESSION_END');
            ET.buffer.stop('gaze');
            dat = ET.collectSessionData();
            ET.saveData(dat, fullfile(outputFolder(), [fileBase() '_gaze']), true);
            fprintf('Gaze data saved to: %s\n', fullfile(outputFolder(), [fileBase() '_gaze']));
            ET.deInit();
        catch etErr
            fprintf(2, 'Could not save gaze data: %s\n', etErr.message);
        end
        ET = [];
    end
end

function f = outputFolder()
    f = 'ledgeTest_staircase/ledgeTestData';
    if ~exist(f, 'dir')
        mkdir(f);
    end
end

function b = fileBase()
    % <ID>_ledge or practice_<ID>_ledge (practiceFlag 0 = practice)
    if par.practiceFlag == 0
        b = sprintf('practice_%s_ledge_%s', par.subjectName, timestamp);
    else
        b = sprintf('%s_ledge_%s', par.subjectName, timestamp);
    end
end

function drawCross()
    for i = 1:2
        Screen('SelectStereoDrawBuffer',window, eyes(i));
        Screen('FillRect', window, bg_colour);
        Screen('DrawLines',window, fixation, fixationLineThickness, fixationColor,  XY{i});
    end
end

%%
function [stair, escaped] = runTrial(stair, globalTrialNumber)
% Run a single trial for a staircase

escaped = false;

% Increment trial count
stair.trialCount = stair.trialCount + 1;

%% Fixation (eye-tracker gated when eye tracking is on)
fixRes = etWaitForFixation(ET, window, rig, @drawCross, fixTargetPx, ...
                        sprintf('trial %d', globalTrialNumber), bg_colour);
if fixRes.escaped
    stair.trialCount = stair.trialCount - 1;
    escaped = true;
    return;
end

%% Draw Stimulus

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
tStim = Screen('Flip',window);
if ~isempty(ET)
    ET.sendMessage(sprintf('STIM_ON trial %d disparity %.4f', globalTrialNumber, stair.currentValue), tStim);
end

r = kbresponse;   % 1 = down arrow, 2 = up arrow, 0 = Esc
t1 = clock;
if ~isempty(ET)
    ET.sendMessage(sprintf('RESPONSE trial %d key %d', globalTrialNumber, r));
end

if r == 0
    % Esc: end the session cleanly (the trial is not recorded)
    stair.trialCount = stair.trialCount - 1;
    escaped = true;
    return;
end

% Record trial data
stair.trials(end+1) = stair.currentValueUnsigned;
stair.responses(end+1) = r;
stair.globalTrialNumbers(end+1) = globalTrialNumber;
stair.reactionTimes(end+1) = etime(t1,t0); % Response time is the time elapsed from presentation of stimulus to the response

% Record fixation for this trial
stair.fixAchieved(end+1) = fixRes.achieved;
stair.fixBypassed(end+1) = fixRes.bypassed;
stair.fixTimeouts(end+1) = fixRes.timeouts;
stair.fixTimeS(end+1)    = fixRes.fixTimeS;
stair.fixMeanDistDeg(end+1) = fixRes.meanDistDeg;
stair.fixSpreadLDeg(end+1)  = fixRes.spreadLDeg;
stair.fixSpreadRDeg(end+1)  = fixRes.spreadRDeg;

% Determine if response was correct
if (stair.currentValue>=0 && r==1) || (stair.currentValue < 0 && r==2)
    isCorrect = 1;
else
    isCorrect = 0;
end

% Record correctness
stair.correctness(end+1) = isCorrect;

% Update QUEST or Buffer
if stair.trialCount <= stair.bufferTrials % Buffer trials - simple staircase
    if isCorrect
        stair.bufferCurrentValue = stair.bufferCurrentValue - stair.bufferStep;
    else
        stair.bufferCurrentValue = stair.bufferCurrentValue + stair.bufferStep;
    end
    stair.trialSD(end+1) = NaN;   % no QUEST yet: keeps the columns the same length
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
threshVal1 = 10.^QuestMean(stair.q);
xlims1 = xlim;
plot(xlims1, [threshVal1 threshVal1], 'r--', 'LineWidth', 2);
text(xlims1(2), threshVal1, 'Final Estimate', 'Color', 'r', 'VerticalAlignment', 'bottom');

% Plot 2: Final Threshold
subplot(1,3,2);
if stair.practiceFlag == 0
    lastTrials = (length(stair.trials)):length(stair.trials);
else
    lastTrials = max(1, length(stair.trials)-10):length(stair.trials);
end
plot(lastTrials, stair.trials(lastTrials), 'b-o', 'MarkerSize', 4);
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
% format the tick labels only after everything is drawn, so they match the final axis limits
% (drawnow makes MATLAB recompute the limits with the threshold lines included before they are frozen)
ax = gca;
drawnow;
set(ax, 'YLimMode', 'manual', 'YTickMode', 'manual');
yTickVals = get(ax, 'YTick');
set(ax, 'YTickLabel', arrayfun(@(v) sprintf('%.4g', v), yTickVals, 'UniformOutput', false));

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

saveas(gcf, fullfile(outputFolder(), [fileBase() '.png']));

end

function saveResultsToCSV(allResults)
% Save staircase results to CSV files

subfolder = outputFolder();
s = allResults.staircase;

% Save summary data
% Note: writecell requires R2019a+; using manual fprintf for R2016b compatibility
if s.practiceFlag == 0
    summaryFilename = fullfile(subfolder,sprintf('practice_%s_ledge_staircase_summary_%s.csv', s.subjectName, timestamp));
else
    summaryFilename = fullfile(subfolder,sprintf('%s_ledge_staircase_summary_%s.csv', s.subjectName, timestamp));
end
fid = fopen(summaryFilename, 'w');
fprintf(fid, 'ThresholdArcsec,ThresholdSDArcsec,Beta,Delta,Gamma,NumTrials,Rig,EyeTracking,ArcsecPerPixel,Escaped\n');
fprintf(fid, '%f,%f,%f,%f,%f,%d,%s,%d,%f,%d\n', ...
    s.threshold, s.thresholdSD, s.beta, s.delta, s.gamma, s.trialCount, ...
    allResults.rig.name, par.eyeTracking, allResults.rig.arcsecPerPixel, allResults.escaped);
fclose(fid);
fprintf('Summary saved to: %s\n', summaryFilename);

% Save detailed trial-by-trial data
if ~isempty(s.trials)
    if s.practiceFlag == 0
        detailFilename1 = fullfile(subfolder,sprintf('practice_%s_ledge_stair_trials_%s.csv', s.subjectName, timestamp));
        Filename1 = fullfile(subfolder,sprintf('practice_%s_ledge_stair_trials_%s', s.subjectName, timestamp));
    else
        detailFilename1 = fullfile(subfolder,sprintf('%s_ledge_stair_trials_%s.csv', s.subjectName, timestamp));
        Filename1 = fullfile(subfolder,sprintf('%s_ledge_stair_trials_%s', s.subjectName, timestamp));
    end
    n = length(s.trials);
    col = @(v) reshape(v(1:n), [], 1);   % all columns the same length

    trialTable1 = table(col(s.globalTrialNumbers), (1:n)', col(s.trials), ...
                       col(s.responses), col(s.correctness), col(s.reactionTimes), col(s.trialSD), ...
                       col(s.fixAchieved), col(s.fixBypassed), col(s.fixTimeouts), col(s.fixTimeS), ...
                       col(s.fixMeanDistDeg), col(s.fixSpreadLDeg), col(s.fixSpreadRDeg), ...
                       'VariableNames', {'GlobalTrialNumber', 'StaircaseTrialNumber', 'DisparityArcSec', ...
                       'Response', 'Correct', 'ReactionTimeS', 'TrialSD', ...
                       'FixAchieved', 'FixBypassed', 'FixTimeouts', 'FixTimeS', ...
                       'FixMeanErrDeg', 'FixSpreadLDeg', 'FixSpreadRDeg'});
    writetable(trialTable1, detailFilename1);
    save(Filename1, 'stair');
    fprintf('Trials saved to: %s\n', detailFilename1);
end
end

function stair = initializeStaircase(params)
% Initialize a staircase structure

stair.params = params;
stair.startValue = params.startValue;
stair.currentValue = params.startValue;
stair.currentValueUnsigned = params.startValue;
stair.range = params.range;
stair.tGuessSd = params.tGuessSd; % Standard deviation of guess (log scale)
stair.pThreshold = params.pThreshold; % Threshold criterion (75% correct)
stair.beta = params.beta; % Steepness of psychometric function
stair.delta = params.delta; % Lapse rate
stair.gamma = params.gamma; % Guess rate (0.5 for 2AFC)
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
stair.fixAchieved = [];
stair.fixBypassed = [];
stair.fixTimeouts = [];
stair.fixTimeS = [];
stair.fixMeanDistDeg = [];
stair.fixSpreadLDeg = [];
stair.fixSpreadRDeg = [];
stair.threshold = NaN;
stair.thresholdSD = NaN;
stair.finished = false;
stair.quest = NaN;
stair.practiceFlag = params.practiceFlag;

end

end
