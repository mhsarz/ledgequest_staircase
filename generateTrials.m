function par = generateTrials(par)


x = combinations_h(par.depthArcsec(:), par.globalDepth(:));
x0 = repmat(x, [par.repeatperblock, 1]);
nx = size(x0, 1);

seq = [];

for i = 1:par.numBlocks
    x = x0(randperm(nx), :);
    buf = [ones(nx, 1)*i, x];
    seq = [seq; buf];
end

par.numTrials = size(seq, 1);

dots =[];
for i = 1:par.numTrials
    disparity = deg2pix(seq(i, 2)/60/60, par.viewDistance, par.screenWidth, par.screenX);
    globalDisparity = deg2pix(seq(i, 3)/60/60, par.viewDistance, par.screenWidth, par.screenX);
    dots{i} = generateDots(par.numDots, par.screenX, par.screenY, disparity, globalDisparity);
    par.disparity(i) = disparity;
end

par.trialsSeq = seq;
par.dots = dots;

