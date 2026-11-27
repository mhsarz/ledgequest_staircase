function xPix = deg2pix(xDeg, viewDistance, width, numPixels)
xPix =tan(xDeg*pi/180/2)*viewDistance*2*numPixels/width;