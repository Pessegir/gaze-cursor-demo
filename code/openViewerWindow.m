function win = openViewerWindow(bgLevel, debugWindow, skipSyncTests)
%OPENVIEWERWINDOW  Open the presentation window and return everything about it.
%
%   win = openViewerWindow(bgLevel, debugWindow, skipSyncTests)
%
%   Returns a struct rather than pushing variables into the base workspace the
%   way ScreenSettings does in the parent experiment. Same information, but it
%   travels explicitly through arguments, so a function can be read without
%   knowing what the caller happened to have lying around.
%
%   Fields: .ptr .rect .width .height .xCenter .yCenter .ifi .bgLevel
%
%   debugWindow = true opens a small windowed display instead of fullscreen,
%   which is how you develop this without being locked out of your own desktop.
%   Gaze coordinates from the tracker are in SCREEN pixels, so in a debug window
%   the cursor is offset by wherever the window happens to sit - fine for
%   checking layout and video playback, useless for judging accuracy. Test the
%   accuracy fullscreen.

if nargin < 1 || isempty(bgLevel),      bgLevel = 0.5;       end
if nargin < 2 || isempty(debugWindow),  debugWindow = false; end
if nargin < 3 || isempty(skipSyncTests),skipSyncTests = 0;   end

PsychDefaultSetup(2);
KbName('UnifyKeyNames');

Screen('Preference', 'SkipSyncTests', skipSyncTests);

screens      = Screen('Screens');
screenNumber = max(screens);      % the secondary display when there is one

grey = WhiteIndex(screenNumber) * bgLevel;

if debugWindow
    [ptr, rect] = PsychImaging('OpenWindow', screenNumber, grey, ...
        [100 100 1060 700], [], [], [], [], [], kPsychGUIWindow);
else
    [ptr, rect] = PsychImaging('OpenWindow', screenNumber, grey);
end

% Required for the gaze cursor: it is drawn with alpha so the stimulus shows
% through the ring and the trail can fade.
Screen('BlendFunction', ptr, GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);

Screen('TextSize',  ptr, 28);
Screen('TextFont',  ptr, 'Helvetica');
Screen('TextStyle', ptr, 0);

[w, h]           = Screen('WindowSize', ptr);
[xCenter, yCenter] = RectCenter(rect);

win = struct('ptr',      ptr, ...
             'rect',     rect, ...
             'width',    w, ...
             'height',   h, ...
             'xCenter',  xCenter, ...
             'yCenter',  yCenter, ...
             'ifi',      Screen('GetFlipInterval', ptr), ...
             'bgLevel',  bgLevel, ...
             'debug',    debugWindow);

% Priority(2) on Linux/macOS asks the OS to stop pre-empting us mid-frame. It
% matters here because the cursor is redrawn every refresh and a dropped frame
% shows up as a visible stutter in the trail.
try
    Priority(MaxPriority(ptr));
catch
    % Not permitted on some systems; presentation still works, just less smooth.
end

fprintf('Window open: %d x %d, %.2f Hz\n', w, h, 1 / win.ifi);
end
