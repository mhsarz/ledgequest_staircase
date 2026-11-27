function xDeg = pix2deg(xPix, viewDistance, width, numPixels)

xDeg = atan(xPix*width/numPixels/viewDistance/2)*180*2/pi;
return
