function keys = viewerKeysInit()
%VIEWERKEYSINIT  Key codes and debounce state for the presentation loop.
%
%   keys = viewerKeysInit()
%
%   Resolved once, up front, rather than calling KbName inside the loop: KbName
%   does a string lookup and the loop runs every refresh.

KbName('UnifyKeyNames');

keys.next     = [KbName('space'), KbName('RightArrow')];
keys.prev     = KbName('LeftArrow');
keys.quit     = KbName('ESCAPE');
keys.calib    = KbName('c');
keys.drift    = KbName('d');
keys.cursor   = KbName('g');   % show/hide the gaze marker
keys.trail    = KbName('t');   % show/hide the trail
keys.hud      = KbName('h');   % show/hide the operator overlay
keys.pause    = KbName('p');

% Debounce. Without it a key held for three refreshes fires three times and you
% skip three pictures. Set true initially so a key still down from the
% instruction screen is not read as the first command.
keys.wasDown = true;
end
