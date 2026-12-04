function res = etWaitForFixation(ET, window, rig, drawCross, targetPx, label, bgColour)
% ETWAITFORFIXATION  Show the fixation cross until the subject fixates it.
%
% Without an eye tracker (ET empty) this is the old behaviour: the cross is
% shown for rig.et.minWaitS (1 s) and the trial goes on.
%
% With an eye tracker: the cross stays up for at least rig.et.minWaitS and
% until the last rig.et.windowMs of gaze passes etCheckFixation. After
% rig.et.maxFixTimeS without fixation, a reminder is shown and the
% fixation starts again (counted in res.timeouts).
%   Space = experimenter bypass (trial goes on, res.bypassed = true)
%   Esc   = quit the session (res.escaped = true)
%
% drawCross : function handle that draws the cross to both eyes (no Flip)
% label     : text added to the event messages, e.g. 'trial 12'

res = struct('achieved', false, 'bypassed', false, 'escaped', false, ...
             'timeouts', 0, 'fixTimeS', NaN, 'meanDistDeg', NaN, ...
             'spreadLDeg', NaN, 'spreadRDeg', NaN);

drawCross();
tFirst = Screen('Flip', window);

if isempty(ET)
    WaitSecs('UntilTime', tFirst + rig.et.minWaitS);
    res.fixTimeS = rig.et.minWaitS;
    return;
end

escKey = KbName('ESCAPE');
spaceKey = KbName('space');
tOn = tFirst;
ET.sendMessage(sprintf('FIX_ON %s', label), tOn);
g = ET.buffer.peekN('gaze', 1);
sinceTs = g.systemTimeStamp(end);

while true
    [down, ~, keyCode] = KbCheck;
    if down && keyCode(escKey)
        res.escaped = true;
        ET.sendMessage(sprintf('ESCAPE %s', label));
        return;
    end
    if down && keyCode(spaceKey)
        res.bypassed = true;
        res.fixTimeS = GetSecs - tFirst;
        ET.sendMessage(sprintf('FIX_BYPASS %s', label));
        KbReleaseWait;
        return;
    end

    elapsed = GetSecs - tOn;
    if elapsed >= rig.et.minWaitS
        [ok, st] = etCheckFixation(ET, rig, targetPx, sinceTs);
        if ~isnan(st.meanDistDeg)
            res.meanDistDeg = st.meanDistDeg;
            res.spreadLDeg  = st.spreadLDeg;
            res.spreadRDeg  = st.spreadRDeg;
        end
        if ok
            res.achieved = true;
            res.fixTimeS = GetSecs - tFirst;
            ET.sendMessage(sprintf('FIX_OK %s', label));
            return;
        end
    end

    if rig.et.maxFixTimeS > 0 && elapsed >= rig.et.maxFixTimeS
        res.timeouts = res.timeouts + 1;
        ET.sendMessage(sprintf('FIX_TIMEOUT %s', label));
        drawStereoText(window, 'Please look at the centre of the cross.', rig, bgColour);
        Screen('Flip', window);
        WaitSecs(2);
        drawCross();
        tOn = Screen('Flip', window);
        ET.sendMessage(sprintf('FIX_ON %s', label), tOn);
        g = ET.buffer.peekN('gaze', 1);
        sinceTs = g.systemTimeStamp(end);
    end
    WaitSecs(0.01);
end
end
