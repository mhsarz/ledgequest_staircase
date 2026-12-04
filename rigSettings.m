function rig = rigSettings(rigName)
% RIGSETTINGS  Display and eye-tracking settings for each stereoscope rig.
%
%   rig = rigSettings('flicker')  % 2 x 3840x2160 monitors, cold mirrors, Tobii Fusion
%   rig = rigSettings('old')      % original 1920x1200 rig, no eye tracker
%
% The stimulus is defined in degrees, using the values the original rig
% produced (4 px dots, 8000 dots, 120 px cross at 1920 px / 52 cm / 47 cm),
% so both rigs show the same stimulus in visual angle.

if nargin < 1, rigName = 'flicker'; end

switch lower(rigName)
    case 'flicker'
        rig.screenX       = 3840;   % pixels per eye (one monitor)
        rig.screenY       = 2160;
        rig.screenWidthCm = 69.9;   % visible width of one monitor (Screen('DisplaySize') = 699 mm)
        rig.viewDistanceCm = 62;    % chin rest -> mirror -> monitor
        rig.offsetsFile   = 'C:\projects\monitorOffsets_flicker.mat';  % made by alignEyes.m
        rig.hasEyeTracker = true;
    case 'old'
        rig.screenX       = 1920;
        rig.screenY       = 1200;
        rig.screenWidthCm = 52;
        rig.viewDistanceCm = 47;
        rig.offsetsFile   = 'C:\projects\monitorOffsets.mat';
        rig.hasEyeTracker = false;
    otherwise
        error('rigSettings: unknown rig "%s" (use ''flicker'' or ''old'')', rigName);
end
rig.name = lower(rigName);

%% Stimulus in visual angle (taken from the original rig: 1920 px, 52 cm, 47 cm)
ref = struct('x', 1920, 'y', 1200, 'w', 52, 'd', 47);
refPixDeg = pix2deg(1, ref.d, ref.w, ref.x);                 % degrees per pixel on the old rig
refFieldDeg = [pix2deg(ref.x, ref.d, ref.w, ref.x), ...
               pix2deg(ref.y, ref.d, ref.w, ref.x)];         % field size in degrees
dotSizeDeg      = 4 * refPixDeg;                             % 4 px dots
dotDensity      = 8000 / prod(refFieldDeg);                  % dots per deg^2
crossLengthDeg  = 120 * refPixDeg;                           % fixation cross length
crossWidthDeg   = 5 * refPixDeg;                             % fixation cross line width
textSizeDeg     = 20 * refPixDeg;                            % instruction text size

px = @(deg) deg2pix(deg, rig.viewDistanceCm, rig.screenWidthCm, rig.screenX);
fieldDeg = [pix2deg(rig.screenX, rig.viewDistanceCm, rig.screenWidthCm, rig.screenX), ...
            pix2deg(rig.screenY, rig.viewDistanceCm, rig.screenWidthCm, rig.screenX)];

rig.dotSize         = round(px(dotSizeDeg));
rig.numDots         = round(dotDensity * prod(fieldDeg));
rig.fixationLength  = round(px(crossLengthDeg));
rig.fixationWidth   = max(1, round(px(crossWidthDeg)));
rig.textSize        = round(px(textSizeDeg));
rig.arcsecPerPixel  = pix2deg(1, rig.viewDistanceCm, rig.screenWidthCm, rig.screenX) * 3600;

%% Eye tracking (same rules as the flicker experiment)
rig.et.trackerModel   = 'Tobii Pro Fusion';
rig.et.freq           = 120;     % Hz
rig.et.windowMs       = 150;     % fixation must hold for this long ...
rig.et.minWaitS       = 1.0;     % ... after the cross has been up at least this long (old fixed 1 s)
rig.et.maxMeanDeg     = 2.5;     % allowed distance of the gaze average from the cross (DIAMETER, as in the flicker config)
rig.et.maxSpreadDeg   = 1.0;     % allowed scatter of each eye around its own average (DIAMETER)
rig.et.maxFixTimeS    = 10;      % after this, show a reminder and start the fixation again
rig.et.mirrorGazeX    = true;    % gaze comes back mirrored (tracker calibrated through window-mirror); check with gazeCheck.m
rig.et.maxMeanPx      = px(rig.et.maxMeanDeg) / 2;   % radius in pixels
rig.et.maxSpreadPx    = px(rig.et.maxSpreadDeg) / 2;
