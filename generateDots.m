function lrxy = generateDots(numDots, screenXpix, screenYpix, depth, gloabDepth)

% matrix with the position of the dots that are shown to either eye
dotPosleft = [];
dotPosright = [];

% x and y coordinates in pixels for the dots.
dotPosleft(:,1) = round((rand(1,numDots).*2 - 1) .* screenXpix/2);
dotPosleft(:,2) = round((rand(1,numDots).*2 - 1) .* screenYpix/2);
% center the (x,y) coordinates at the top left
dotPosleft(:,1) = dotPosleft(:,1) + screenXpix/2; % left X pixel coordinate
dotPosleft(:,2) = dotPosleft(:,2) + screenYpix/2; % top Y pixel coordinate
% the length and width of each pixel will be 1
dotPosleft(:,3) = dotPosleft(:,1) + 1; % right X pixel coordinate
dotPosleft(:,4) = dotPosleft(:,2) + 1; % bottom Y pixel coordinate

% right eye and left eye get same image
dotPosright(:,:) = dotPosleft(:,:);

% apply a global offset to the entire screen (either crossed by 1 or uncrossed by 1)
dotPosleft(:,[1 3]) = dotPosleft(:,[1 3]) - gloabDepth/2;
dotPosright(:,[1 3]) = dotPosright(:,[1 3]) + gloabDepth/2;

%
dotPosleft(dotPosleft(:,2)<screenYpix/2,[1 3]) = dotPosleft(dotPosleft(:,2)<screenYpix/2,[1 3])+depth/4;
dotPosright(dotPosright(:,2)<screenYpix/2,[1 3]) = dotPosright(dotPosright(:,2)<screenYpix/2,[1 3])-depth/4;
%
dotPosleft(dotPosleft(:,2)>=screenYpix/2,[1 3]) = dotPosleft(dotPosleft(:,2)>=screenYpix/2,[1 3])-depth/4;
dotPosright(dotPosright(:,2)>=screenYpix/2,[1 3]) = dotPosright(dotPosright(:,2)>=screenYpix/2,[1 3])+depth/4;

lrxy{1} = dotPosleft(:, 1:2)';
lrxy{2} = dotPosright(:, 1:2)';

