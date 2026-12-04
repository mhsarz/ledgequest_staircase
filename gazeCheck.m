function gazeCheck(rigName)
% GAZECHECK  Check that the eye tracker's gaze lands where the ledge code
% draws, and whether gaze has to be mirrored (rig.et.mirrorGazeX).
%
%   gazeCheck            % flicker rig
%
% Calibrate in Tobii Pro Eye Tracker Manager (through window-mirror) and
% run alignEyes first. A cross appears at 5 places; look at its centre and
% press Space. Gaze is recorded for 1.5 s at each. At the end the error
% (degrees) is printed for both mappings, unmirrored and mirrored; the one
% with the small error is the right setting for rigSettings.m.

if nargin < 1, rigName = 'flicker'; end
rig = rigSettings(rigName);
KbName('UnifyKeyNames');
XY = getCalibration(rig.offsetsFile);

X = rig.screenX; Y = rig.screenY;
targets = [X/2 Y/2; X*0.25 Y*0.25; X*0.75 Y*0.25; X*0.25 Y*0.75; X*0.75 Y*0.75];
nT = size(targets, 1);
recS = 1.5;
L = rig.fixationLength; w = rig.fixationWidth;

ET = etInit(rig);
res = struct('target', num2cell(targets, 2), 'gazeRaw', [], 'nValid', 0);
try
    Screen('Preference','SkipSyncTests',1);
    window = Screen('OpenWindow', 0, [30 30 30], [], [], 2, 4);
    Screen('BlendFunction', window, 'GL_SRC_ALPHA', 'GL_ONE_MINUS_SRC_ALPHA');
    HideCursor;
    drawStereoText(window, ['A cross will appear in 5 places.\n' ...
        'Look at its centre and press Space.\nKeep looking until it moves.\n\nPress any key to start.'], rig);
    Screen('Flip', window);
    KbStrokeWait;

    for k = 1:nT
        t = targets(k, :);
        cross = [[0 0 -L/2 L/2] + t(1); [-L/2 L/2 0 0] + t(2)];
        for eye = 1:2
            Screen('SelectStereoDrawBuffer', window, eye-1);
            Screen('FillRect', window, [30 30 30]);
            Screen('DrawLines', window, cross, w, 255, XY{eye});
            Screen('DrawDots', window, t(:) + XY{eye}(:), max(2, round(w*0.8)), [255 0 0], [], 1);
        end
        Screen('Flip', window);
        KbReleaseWait;
        while true
            [~, keyCode] = KbStrokeWait;
            if keyCode(KbName('space')), break; end
            if keyCode(KbName('ESCAPE')), error('gazeCheck: stopped with Esc'); end
        end
        g0 = ET.buffer.peekN('gaze', 1); ts0 = g0.systemTimeStamp(end);
        WaitSecs(recS);
        g = ET.buffer.peekN('gaze', ceil(recS * rig.et.freq) + 30);
        keep = g.systemTimeStamp > ts0 & g.left.gazePoint.valid & g.right.gazePoint.valid;
        mid = (double(g.left.gazePoint.onDisplayArea(:, keep)) + double(g.right.gazePoint.onDisplayArea(:, keep))) / 2;
        res(k).gazeRaw = mid .* [X; Y];       % pixels, as reported by the tracker
        res(k).nValid = sum(keep);
    end
catch err
    ShowCursor; sca; ET.buffer.stop('gaze'); ET.deInit(); rethrow(err);
end
ShowCursor; sca;
ET.buffer.stop('gaze'); ET.deInit();

%% Errors for both mappings
toDeg = @(p) pix2deg(p, rig.viewDistanceCm, rig.screenWidthCm, X);
tgtMid = @(t) t(:) + (XY{1}(:) + XY{2}(:))/2;   % midpoint of the two eyes' crosses
fprintf('\n%-8s %-14s %7s %16s %16s\n', 'Target', 'pos (px)', 'samples', 'err unmirrored', 'err mirrored');
errU = nan(nT,1); errM = nan(nT,1);
for k = 1:nT
    p = res(k).gazeRaw;
    if isempty(p), continue; end
    pm = p; pm(1,:) = X - pm(1,:);
    tg = tgtMid(res(k).target);
    errU(k) = toDeg(norm(mean(p, 2)  - tg));
    errM(k) = toDeg(norm(mean(pm, 2) - tg));
    fprintf('%-8d %-14s %7d %14.2f deg %14.2f deg\n', k, sprintf('%.0f,%.0f', res(k).target), res(k).nValid, errU(k), errM(k));
end
fprintf('\nMean error: unmirrored %.2f deg, mirrored %.2f deg\n', mean(errU, 'omitnan'), mean(errM, 'omitnan'));
if mean(errM, 'omitnan') < mean(errU, 'omitnan')
    best = true;  fprintf('-> keep rig.et.mirrorGazeX = true in rigSettings.m\n');
else
    best = false; fprintf('-> set rig.et.mirrorGazeX = false in rigSettings.m\n');
end
if rig.et.mirrorGazeX ~= best
    fprintf(2, 'rigSettings.m currently has mirrorGazeX = %d: change it.\n', rig.et.mirrorGazeX);
end

%% Plot
figure('Name', 'Gaze check'); hold on; axis ij equal; xlim([0 X]); ylim([0 Y]);
for k = 1:nT
    tg = tgtMid(res(k).target);
    plot(tg(1), tg(2), 'k+', 'MarkerSize', 14, 'LineWidth', 2);
    p = res(k).gazeRaw;
    if isempty(p), continue; end
    if best, p(1,:) = X - p(1,:); end
    plot(p(1,:), p(2,:), '.', 'MarkerSize', 4);
end
title(sprintf('Targets (+) and gaze, mirrored = %d', best));
xlabel('x (px)'); ylabel('y (px)');

save(sprintf('gazeCheck_%s.mat', datestr(now, 'yyyymmdd_HHMMSS')), 'res', 'rig', 'XY');
end
