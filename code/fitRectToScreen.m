function rect = fitRectToScreen(srcW, srcH, screenRect, mode)
%FITRECTTOSCREEN  Destination rect for a srcW x srcH image on this screen.
%
%   rect = fitRectToScreen(srcW, srcH, screenRect, mode)
%
%     'fit'      scale to fit entirely on screen, keeping aspect. Letterboxes.
%                THE DEFAULT, and the right choice for a gaze study: every
%                pixel of the stimulus is visible, so gaze can never land on a
%                part of the image that was cropped away.
%     'fill'     scale to cover the whole screen, keeping aspect. Crops.
%     'native'   1:1 pixels, centred. Shrunk to fit if larger than the screen,
%                never enlarged - so small images stay sharp rather than being
%                blown up into mush.
%     'stretch'  fill the screen, ignoring aspect. Distorts. Included because
%                it is occasionally what you want for a full-bleed background,
%                but it is a poor default for anything you will measure.
%
%   Returns [left top right bottom], centred on the screen.

if nargin < 4 || isempty(mode)
    mode = 'fit';
end

scrW = screenRect(3) - screenRect(1);
scrH = screenRect(4) - screenRect(2);

switch lower(mode)
    case 'fit'
        s = min(scrW / srcW, scrH / srcH);
    case 'fill'
        s = max(scrW / srcW, scrH / srcH);
    case 'native'
        s = min([1, scrW / srcW, scrH / srcH]);
    case 'stretch'
        rect = CenterRect([0 0 scrW scrH], screenRect);
        return
    otherwise
        error('fitRectToScreen:mode', ...
              'fitMode must be fit, fill, native or stretch - got ''%s''.', mode);
end

rect = CenterRect([0 0 round(srcW * s) round(srcH * s)], screenRect);
end
