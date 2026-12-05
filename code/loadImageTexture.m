function [tex, srcW, srcH] = loadImageTexture(window, imgPath, bgLevel)
%LOADIMAGETEXTURE  Read an image file and turn it into a PTB texture.
%
%   [tex, srcW, srcH] = loadImageTexture(window, imgPath, bgLevel)
%
%   Normalises whatever imread hands back - indexed, greyscale, 16-bit, RGBA -
%   into plain uint8 RGB, because Screen('MakeTexture') interprets a double
%   matrix as 0-255 rather than 0-1 and will silently blow out an image that
%   arrived as doubles in 0-1 (ind2rgb output, for one). Doing the conversion
%   here means the caller never has to think about the source format.
%
%   Transparency is composited onto bgLevel rather than passed through as an
%   alpha channel, so a PNG with a transparent background looks the same as it
%   would on any other viewer instead of picking up whatever was behind it.

if nargin < 3 || isempty(bgLevel)
    bgLevel = 0.5;
end

[img, map, alpha] = imread(imgPath);

if ~isempty(map)
    img = ind2rgb(img, map);        % double, 0-1
end

img = toUint8(img);

if size(img, 3) == 1
    img = repmat(img, 1, 1, 3);
elseif size(img, 3) == 4
    alpha = img(:,:,4);             % some readers pack alpha into the 4th plane
    img   = img(:,:,1:3);
end

if ~isempty(alpha)
    a  = double(toUint8(alpha)) / 255;
    bg = bgLevel * 255;
    img = uint8(double(img) .* a + bg .* (1 - a));
end

srcH = size(img, 1);
srcW = size(img, 2);

tex = Screen('MakeTexture', window, img);
end

% -------------------------------------------------------------------------
function out = toUint8(in)
if isa(in, 'uint8')
    out = in;
elseif isa(in, 'uint16')
    out = uint8(double(in) / 257);
elseif isfloat(in)
    out = uint8(min(max(in, 0), 1) * 255);
elseif islogical(in)
    out = uint8(in) * 255;
else
    out = uint8(in);
end
end
