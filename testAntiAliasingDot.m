clear all
close all

par.bgColor = 0;
par.dotColor = 255;
par.dotSize = 4;

Screen('Preference','SkipSyncTests',1); % skips various tests on the video hardware if the script works fine on your computer
[window,rect]=Screen('OpenWindow', 0, par.bgColor, [],[], 2, 4);
Screen('BlendFunction', window, 'GL_SRC_ALPHA', 'GL_ONE_MINUS_SRC_ALPHA'); % enable anti-aliasing

eyes = [0 1];

% Intro screen describing/instructing about the experiment

par.screenX = 1920;
par.screenY = 1200;
%dotShift = [0, 0.1, 0.2, 0.5, 0.7, 1];
n = 5;
dotShift = linspace(0, 1, n)
im1 = [];
for j = 1:n
    dot = [par.screenX/2 + dotShift(j), par.screenY/2];
    for i = 1:2
        Screen('SelectStereoDrawBuffer',window,eyes(i));
        Screen('FillRect',window, par.bgColor);
        Screen('DrawDots', window, dot, par.dotSize, par.dotColor, [],1);
        Screen('DrawDots', window, dot, par.dotSize, par.dotColor, [],1);
    end
    Screen('Flip',window);
    im = Screen('GetImage', window);
    im1{j} = im(par.screenY/2-5:par.screenY/2+5, par.screenX/2-5:par.screenX/2+5, 1);
end

figure;
for i = 1:n
    subplot(n, 1, i)
    imagesc(im1{i}); axis image; colormap(gray)
    title([num2str(dotShift(i)), ' pix'])
end
r = kbresponse;
if r==0
    sca; Screen('CloseAll'); return;
end
sca; Screen('CloseAll'); return;