function ET = etInit(rig)
% ETINIT  Connect to the Tobii through Titta and start recording gaze.
% Calibration is NOT done here: calibrate in Tobii Pro Eye Tracker Manager
% (through window-mirror) before the session; the tracker keeps it.

if ~exist('Titta', 'class') && ~exist('Titta', 'file')
    error(['etInit: Titta not found on the MATLAB path. ' ...
           'addpath(genpath(''C:\\toolboxes\\Titta'')); savepath']);
end

settings = Titta.getDefaults(rig.et.trackerModel);
settings.freq = rig.et.freq;
ET = Titta(settings);
ET.init();
ET.buffer.start('gaze');

% wait (max 2 s) until samples are actually arriving
t0 = GetSecs;
while GetSecs - t0 < 2
    g = ET.buffer.peekN('gaze', 1);
    if ~isempty(g.systemTimeStamp), break; end
    WaitSecs(0.05);
end
if isempty(g.systemTimeStamp)
    error('etInit: connected to the eye tracker but no gaze samples arrived.');
end
fprintf('Eye tracker started (%s, %d Hz).\n', rig.et.trackerModel, rig.et.freq);
end
