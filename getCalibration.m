function XY = getCalibration(X, Y)

load('C:\projects\monitorOffsets.mat')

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

if nargin ~=0
XR = X + XR;
YR = Y + YR ;
XL = X + XL ;
YL = Y + YL ;
end
