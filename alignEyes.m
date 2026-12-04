Afunction alignEyes(rigName)
% ALIGNEYES  Make the per-eye offsets file for a rig (replaces the old
% C:\projects\monitorOffsets.mat for that rig).
%
%   alignEyes            % flicker rig -> rigSettings('flicker').offsetsFile
%   alignEyes('old')
%
% The left eye sees a cross, the right eye a square. Look at the centre
% and move the square with the arrow keys until the cross sits exactly in
% the middle of the square. The current offset is shown at the top.
%   arrows          move 4 px (hold the key to keep moving)
%   Shift + arrows  move 20 px
%   Ctrl + arrows   move 1 px (fine)
%   Enter           save and quit
%   Esc             quit without saving
% Arrow directions are as you SEE them through the mirrors.

if nargin < 1, rigName = 'flicker'; end
rig = rigSettings(rigName);
KbName('UnifyKeyNames');

% start from the existing offsets for this rig, if any
dx = 0; dy = 0;
if exist(rig.offsetsFile, 'file')

    XY = getCalibration(rig.offsetsFile);
    dx = XY{2}(1) - XY{1}(1);
    dy = XY{2}(2) - XY{1}(2);
    fprintf('Starting from existing offsets: dx = %g, dy = %g px\n', dx, dy);
end

cx = rig.screenX/2; cy = rig.screenY/2;
L = rig.fixationLength; w = rig.fixationWidth;
cross  = [[0 0 -L/2 L/2] + cx; [-L/2 L/2 0 0] + cy];
sq     = L*0.6;
square = [cx-sq cy-sq cx+sq cy+sq];

keys.left = KbName('LeftArrow'); keys.right = KbName('RightArrow');
keys.up = KbName('UpArrow'); keys.down = KbName('DownArrow');
keys.enter = KbName('Return'); keys.esc = KbName('ESCAPE');
keys.shift = [KbName('LeftShift') KbName('RightShift')];
keys.ctrl = [KbName('LeftControl') KbName('RightControl')];

saved = false;
try
    Screen('Preference','SkipSyncTests',1);
    window = Screen('OpenWindow', 0, [30 30 30], [], [], 2, 4);
    Screen('BlendFunction', window, 'GL_SRC_ALPHA', 'GL_ONE_MINUS_SRC_ALPHA');
    HideCursor;
    drawStereoText(window, ['Left eye: cross. Right eye: square.\n' ...
        'Move the square with the arrow keys.\nShift = big steps, Ctrl = fine steps. Hold to keep moving.\n' ...
        'until the cross is exactly in its centre.\n' ...
        'Enter = save, Esc = quit.\n\nPress any key to start.'], rig);
    Screen('Flip', window);
    KbStrokeWait;

    while true
        offL = [-dx/2 -dy/2];   % split the offset between the eyes, as getCalibration does
        offR = [ dx/2  dy/2];
        Screen('SelectStereoDrawBuffer', window, 0);
        Screen('FillRect', window, [30 30 30]);
        Screen('DrawLines', window, cross, w, 255, offL);
        Screen('SelectStereoDrawBuffer', window, 1);
        Screen('FillRect', window, [30 30 30]);
        Screen('FrameRect', window, 255, OffsetRect(square, offR(1), offR(2)), w);
        info = sprintf('offset  x %+d px   y %+d px', round(dx), round(dy));
        for eye = 0:1
            Screen('SelectStereoDrawBuffer', window, eye);
            Screen('TextSize', window, rig.textSize);
            DrawFormattedText(window, info, 'center', rig.screenY*0.15, 200, [], 1);
        end
        Screen('Flip', window);

        % wait for a key (no need to release it: holding repeats)
        [~, ~, keyCode] = KbCheck;
        while ~any(keyCode)
            WaitSecs(0.005);
            [~, ~, keyCode] = KbCheck;
        end
        if any(keyCode(keys.shift))
            step = 20;
        elseif any(keyCode(keys.ctrl))
            step = 1;
        else
            step = 4;
        end
        % horizontal is reversed by the mirrors: move the way it LOOKS
        moved = false;
        if keyCode(keys.left),  dx = dx + step; moved = true; end
        if keyCode(keys.right), dx = dx - step; moved = true; end
        if keyCode(keys.up),    dy = dy - step; moved = true; end
        if keyCode(keys.down),  dy = dy + step; moved = true; end
        if keyCode(keys.enter), saved = true; break; end
        if keyCode(keys.esc),   break; end
        if moved
            fprintf('offset x %+d px, y %+d px\n', round(dx), round(dy));
            WaitSecs(0.08);      % repeat rate while a key is held
        else
            WaitSecs(0.01);      % only Shift/Ctrl (or another key) held: keep waiting for an arrow
        end
    end
catch err
    ShowCursor; sca; rethrow(err);
end
ShowCursor; sca;

if saved
    % stored in the format getCalibration expects:
    % coords(1) = right eye, coords(2) = left eye, y sign flipped
    coords(1).xoff =  dx/2;  coords(1).yoff = -dy/2;
    coords(2).xoff = -dx/2;  coords(2).yoff =  dy/2;
    if exist(rig.offsetsFile, 'file')
        backup = [rig.offsetsFile(1:end-4) '_backup_' datestr(now, 'yyyymmdd_HHMMSS') '.mat'];
        copyfile(rig.offsetsFile, backup);
        fprintf('Previous offsets backed up to %s\n', backup);
    end
    save(rig.offsetsFile, 'coords');
    XY = getCalibration(rig.offsetsFile);
    fprintf('Saved %s\n  left eye  [%g %g] px\n  right eye [%g %g] px\n', ...
        rig.offsetsFile, XY{1}, XY{2});
else
    fprintf('Not saved.\n');
end
end
