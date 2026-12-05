function [keys, action] = viewerKeysPoll(keys)
%VIEWERKEYSPOLL  One non-blocking keyboard check. Call once per frame.
%
%   [keys, action] = viewerKeysPoll(keys)
%
%   action is '' when nothing was pressed, otherwise one of:
%     'next' 'prev' 'quit' 'calibrate' 'drift'
%     'toggleCursor' 'toggleTrail' 'toggleHud' 'pause'
%
%   Edge-triggered: a key that is still held from the previous frame reports
%   nothing, so one press is one action however long it is held.

action = '';

[isDown, ~, keyCode] = KbCheck(-1);

if ~isDown
    keys.wasDown = false;
    return
end

if keys.wasDown
    return          % still holding the key that already fired
end
keys.wasDown = true;

if any(keyCode(keys.next))
    action = 'next';
elseif keyCode(keys.prev)
    action = 'prev';
elseif keyCode(keys.quit)
    action = 'quit';
elseif keyCode(keys.calib)
    action = 'calibrate';
elseif keyCode(keys.drift)
    action = 'drift';
elseif keyCode(keys.cursor)
    action = 'toggleCursor';
elseif keyCode(keys.trail)
    action = 'toggleTrail';
elseif keyCode(keys.hud)
    action = 'toggleHud';
elseif keyCode(keys.pause)
    action = 'pause';
else
    keys.wasDown = false;   % an unmapped key: do not swallow the next press
end
end
