function keyCode = showMessage(win, txt, waitForKey)
%SHOWMESSAGE  Centred text on the viewer background.
%
%   keyCode = showMessage(win, txt, waitForKey)
%
%   Returns the KbName code of the key that dismissed it, or [] if waitForKey
%   was false. Used for instructions and the between-stimulus pauses.

if nargin < 3
    waitForKey = true;
end

Screen('FillRect', win.ptr, WhiteIndex(win.ptr) * win.bgLevel);
DrawFormattedText(win.ptr, txt, 'center', 'center', BlackIndex(win.ptr), 70, [], [], 1.4);
Screen('Flip', win.ptr);

keyCode = [];
if ~waitForKey
    return
end

KbReleaseWait(-1);          % so a key still held from the last screen is not read here
[~, kc] = KbStrokeWait(-1);
keyCode = find(kc, 1);
end
