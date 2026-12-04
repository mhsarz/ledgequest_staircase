function XY = getCalibration(offsetsFile)
% GETCALIBRATION  Per-eye offsets (pixels) used as the drawing centre for
% each eye: XY{1} = left eye [x y], XY{2} = right eye [x y].
%
% offsetsFile: .mat file holding 'coords' (coords(1) = right eye,
% coords(2) = left eye, fields xoff/yoff). Defaults to the old rig's file.
% alignEyes.m makes this file for a new rig.

if nargin < 1 || isempty(offsetsFile)
    offsetsFile = 'C:\projects\monitorOffsets.mat';
end
if ~exist(offsetsFile, 'file')
    error(['getCalibration: offsets file not found: %s\n' ...
           'Run alignEyes to make one for this rig.'], offsetsFile);
end
S = load(offsetsFile);
coords = S.coords;

XR = coords(1).xoff;
XL = coords(2).xoff;
YR = coords(1).yoff;
YL = coords(2).yoff;

YL = -YL;
YR = -YR;

XL0 = XL-(XR+XL)/2 ;
XR0 = XR-(XR+XL)/2 ;
XL = XL0;
XR = XR0;
%
YL0 = YL-(YR+YL)/2 ;
YR0 = YR-(YR+YL)/2 ;
YL = YL0;
YR = YR0;

XY{1} = [XL, YL];
XY{2} = [XR, YR];
