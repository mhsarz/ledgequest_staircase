function [ok, st] = etCheckFixation(ET, rig, targetPx, sinceTs)
% ETCHECKFIXATION  Test the most recent rig.et.windowMs of gaze against the
% same three rules as the flicker experiment:
%   1. every sample in the window is valid for both eyes;
%   2. no sample of either eye is further than maxSpread from that eye's mean;
%   3. the mean of the left/right gaze midpoint is within maxMean of the target.
%
% targetPx : [x y] target in screen pixels (midpoint of the two eyes' crosses)
% sinceTs  : Tobii system timestamp of cross onset; only samples after it count
%
% st (pixels and degrees) describes the last window tested, valid or not.

st = struct('n', 0, 'meanDistPx', NaN, 'spreadLPx', NaN, 'spreadRPx', NaN, ...
            'meanDistDeg', NaN, 'spreadLDeg', NaN, 'spreadRDeg', NaN, 'reason', '');
ok = false;

nNeed = ceil(rig.et.freq * rig.et.windowMs / 1000);
g = ET.buffer.peekN('gaze', nNeed);
ts = g.systemTimeStamp;
st.n = numel(ts);
if st.n < max(nNeed, 2)
    st.reason = 'not enough samples'; return;
end
if any(ts <= sinceTs)
    st.reason = 'window starts before cross onset'; return;
end

vL = logical(g.left.gazePoint.valid);
vR = logical(g.right.gazePoint.valid);
if ~all(vL & vR)
    st.reason = 'invalid samples'; return;
end

scale = [rig.screenX; rig.screenY];
pL = double(g.left.gazePoint.onDisplayArea)  .* scale;
pR = double(g.right.gazePoint.onDisplayArea) .* scale;
if rig.et.mirrorGazeX
    pL(1,:) = rig.screenX - pL(1,:);
    pR(1,:) = rig.screenX - pR(1,:);
end

mid = (pL + pR) / 2;
st.meanDistPx = norm(mean(mid, 2) - targetPx(:));
st.spreadLPx  = max(sqrt(sum((pL - mean(pL, 2)).^2, 1)));
st.spreadRPx  = max(sqrt(sum((pR - mean(pR, 2)).^2, 1)));

toDeg = @(p) pix2deg(p, rig.viewDistanceCm, rig.screenWidthCm, rig.screenX);
st.meanDistDeg = toDeg(st.meanDistPx);
st.spreadLDeg  = toDeg(st.spreadLPx);
st.spreadRDeg  = toDeg(st.spreadRPx);

okDist   = st.meanDistPx < rig.et.maxMeanPx;
okSpread = st.spreadLPx < rig.et.maxSpreadPx && st.spreadRPx < rig.et.maxSpreadPx;
ok = okDist && okSpread;
if ~okDist,   st.reason = 'too far from cross'; end
if ~okSpread, st.reason = 'gaze not steady';    end
end
