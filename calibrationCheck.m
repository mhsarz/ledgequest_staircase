clear all
close all

Screen('Preference','SkipSyncTests',1); % skips various tests on the video hardware if the script works fine on your computer
[window,rect]=Screen('OpenWindow', 0, 0, [],[], 2, 4);
Screen('BlendFunction', window, 'GL_SRC_ALPHA', 'GL_ONE_MINUS_SRC_ALPHA'); % enable anti-aliasing
XY = getCalibration;
d = 60;
X = 1920;
Y = 1200;
fixation = [[0 0 -d d]+X/2; [-d d 0 0]+Y/2];
eyes = [0 1];
for i = 1:2
        Screen('SelectStereoDrawBuffer',window, eyes(i));
        Screen('FillRect', window, 0);
        Screen('DrawLines',window,fixation, 2, 255, XY{i} );
end
Screen('Flip',window);
kbresponse;

dots = [[-50 0 50]+X/2;[-0 0 0]+Y/2] ;
for i = 1:2
        Screen('SelectStereoDrawBuffer',window, eyes(i));
        Screen('FillRect', window, 0);
        Screen('DrawDots',window,dots, 3, 255, XY{i} );
end
Screen('Flip',window);
kbresponse;



sca; Screen('CloseAll'); return;
