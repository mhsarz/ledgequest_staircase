function drawStereoText(window, txt, rig, bgColour)
% DRAWSTEREOTEXT  Draw centred text to both eyes, left-right reversed
% (flipHorizontal = 1, as in the original code) so it reads normally
% through the stereoscope mirrors. Text size scales with the rig.

if nargin < 4, bgColour = []; end
Screen('TextSize', window, rig.textSize);
for eye = 0:1
    Screen('SelectStereoDrawBuffer', window, eye);
    if ~isempty(bgColour)
        Screen('FillRect', window, bgColour);
    end
    DrawFormattedText(window, txt, 'center', 'center', 255, 1000, 1, [], 5);
end
end
