% Linux/Wayland workarounds, applied only on Linux. Running them on Windows
% changes how Psychtoolbox manages the framebuffer, which is worth avoiding.
if IsLinux
    setenv('WAYLAND_DISPLAY');
    Screen('Preference', 'ConserveVRAM', 2^19);
end

%%%% Gaze cursor viewer %%%%
%
% Shows every image and video in stimuli/ full-screen, one after another, and
% draws the participant's gaze on top of them in real time - the eye behaves
% like a mouse cursor.
%
% To use it: paste files into stimuli/ and run this script. Nothing else.
%
% Without an EyeLink attached it runs the whole thing off the MOUSE instead, so
% the presentation side can be checked on any machine. See README.md.
%
% Keys during presentation:
%   SPACE / RIGHT   next stimulus          ESC   quit
%   LEFT            previous stimulus      P     pause
%   C               recalibrate            D     drift correct
%   G               show/hide the cursor   T     show/hide the trail
%   H               show/hide the operator HUD

cur_path = fileparts(mfilename('fullpath'));
addpath(cur_path);
projectRoot = setupGazeCursorPath();

%% =======================================================================
%  OPTIONS - everything you might change is in this one block.
%  The defaults are meant to just work; see README.md for the reasoning.
%  =======================================================================

% --- Pacing ------------------------------------------------------------
% NOTHING ADVANCES ON ITS OWN. Every picture stays up until you press a key,
% and a video holds its last frame when it finishes rather than jumping on.
% You are never racing a timer, and you can sit on an interesting picture for
% as long as the gaze cursor is showing you something worth watching.
%
% Set 'time' for a hands-off slideshow instead.
advanceMode      = 'key';   % 'key' = wait for a key press | 'time' = auto-advance
slideshowSeconds = 8;       % only used when advanceMode = 'time'

% --- Eye tracker -------------------------------------------------------
% TRUE and no tracker present just falls back to the mouse with a warning, so
% this is safe to leave on. FALSE skips the connection and calibration screens
% entirely - handy when you are only arranging pictures.
useEyeTracker = true;

eyeMode         = 0;        % 1 = remote (head sticker), 0 = chin rest
sampleRate      = 1000;     % requested; falls back to 500 Hz if refused
edfPrefix       = 'GZ';     % EDF name is <prefix><session>, max 8 chars total

% How far out the calibration targets are spread, as a proportion of the screen.
% THE FIRST THING TO TURN DOWN IF CALIBRATION WILL NOT COMPLETE.
%
% At 1.0 the targets sit at the physical edge of the display, where the eye is
% rotated far enough off-axis that the eyelid starts to cover the pupil and the
% corneal reflection slides off the cornea - so the tracker often cannot accept
% the point at all. EyeLink's own default is ~0.88. 0.70 is comfortable on most
% setups; go to 0.6 or 0.55 if edge targets are still a fight.
%
% The trade: gaze outside this area is extrapolated rather than measured, so the
% cursor drifts off out there. stimulusScale below is how you avoid paying it.
calibrationProportion = 0.70;

calibrationType = 'HV9';    % 'HV9' = 9-point (3x3, includes the corners)
                            % 'HV5' = 5-point (centre + 4 edge midpoints)
                            %
                            % HV9 fits better off-centre and is the default. If
                            % calibration is still hard after lowering
                            % calibrationProportion, HV5 is the next step: its
                            % five points avoid the diagonal corners entirely,
                            % which are the hardest positions to hold.

calibrateAtStart    = true; % calibrate/validate before the first stimulus
driftCorrectAtStart = true; % drift check straight after calibration
preferEye = 'auto';         % 'auto' | 'left' | 'right'

% --- Stimuli -----------------------------------------------------------
stimulusFolder = fullfile(projectRoot, 'stimuli');   % paste your files here
shuffleOrder   = false;     % true randomises presentation order
includeVideo   = true;      % false shows images only
recursiveScan  = false;     % true also searches subfolders of stimuli/

fitMode = 'fit';            % 'fit'     letterbox, whole image visible  <- default
                            % 'fill'    cover the screen, crops the image
                            % 'native'  1:1 pixels, centred, shrunk if too big
                            % 'stretch' fill and distort

% How much of the screen the picture is allowed to occupy. 1.0 = all of it.
%
% This is the partner of calibrationProportion above. Calibrating over the
% central 70% but drawing pictures across 100% means the outer band of every
% image sits outside the calibrated area, where gaze is extrapolated - so the
% cursor is accurate in the middle of a photo and visibly wrong at its edges.
%
% Set this to roughly calibrationProportion and the whole picture sits inside
% the calibrated region, so the cursor is honest everywhere on it. The cost is
% a smaller picture with background around it.
%
% 1.0 is left as the default because a full-screen image looks better and, for
% just watching where someone looks, edge accuracy usually does not matter. Set
% it to match if you want the cursor trustworthy right into the corners.
stimulusScale = 1.0;

videoLoop   = false;        % true replays a video until you press a key
videoVolume = 1.0;          % 0 to mute

% --- Gaze cursor -------------------------------------------------------
cursorStyle  = 'bullseye';  % 'ring' | 'bullseye' | 'dot' | 'crosshair'
                            % Hollow: a filled dot covers the very thing being
                            % looked at, which defeats the point.
cursorSizePx = 46;          % outer diameter
cursorColor     = [0.05 0.95 0.45];   % green, visible over most photographs
cursorLostColor = [0.95 0.35 0.10];   % orange while a blink is being ridden out
cursorAlpha     = 0.9;
cursorLineWidth = 4;
showCursorAtStart = true;   % G toggles it live

trailLength = 45;           % points in the fading tail; ~0.75 s at 60 Hz. 0 = off
showTrailAtStart = true;    % T toggles it live

smoothAlpha = 0.35;         % 0-1 weight on each new sample. 1 = raw, jittery.
                            % Lower is smoother but laggier. Display only.
holdMs = 120;               % ride out a blink this long before hiding the cursor

% --- Overlays ----------------------------------------------------------
showHudAtStart    = false;  % corner readout: which picture, tracking %, keys.
                            % H toggles it live.
showSignalWarning = true;   % red "NO EYE SIGNAL" banner while tracking is lost

% --- Recording ---------------------------------------------------------
logGaze   = true;           % per-frame CSV + MAT, including gaze in image pixels.
                            % Cheap, and fun to plot afterwards.
dataFolder = fullfile(projectRoot, 'data');
sessionId  = '';            % '' asks at the prompt

% --- Display -----------------------------------------------------------
bgLevel     = 0.5;          % background grey, 0-1. Calibration matches it.
debugWindow = false;        % true opens a small window instead of fullscreen.
                            % Gaze is in SCREEN pixels, so in a window the cursor
                            % is offset by wherever the window sits - fine for
                            % checking layout, useless for judging accuracy.
skipSyncTests = 1;          % 1 skips PTB's sync tests. Right for a viewer -
                            % nothing here is measured against the clock, and on
                            % Windows the tests fail often enough on perfectly
                            % good hardware to be more trouble than they solve.

%% =======================================================================
%  SESSION
%  =======================================================================

if isempty(sessionId)
    sessionId = input('Session / participant ID: ', 's');
end
sessionId = regexprep(strtrim(sessionId), '[^A-Za-z0-9_-]', '_');
if isempty(sessionId)
    sessionId = datestr(now, 'yyyymmdd_HHMMSS');
end

destDir = fullfile(dataFolder, sessionId);

scanOpts = struct('shuffle', shuffleOrder, 'includeVideo', includeVideo, ...
                  'recursive', recursiveScan);
stimList = loadStimulusList(stimulusFolder, scanOpts);

%% --- Tracker connection, BEFORE the window opens ----------------------
eyeTrack             = struct();
eyeTrack.enabled     = useEyeTracker;
eyeTrack.mode        = eyeMode;
eyeTrack.calibration = calibrationType;
eyeTrack.calibrationProportion = calibrationProportion;
eyeTrack.sampleRate  = sampleRate;
eyeTrack.filePrefix  = edfPrefix;

eyeTrack = eyeTrackConnect(eyeTrack);

%% --- Window ------------------------------------------------------------
win  = [];
gaveUp = false;

try
    win = openViewerWindow(bgLevel, debugWindow, skipSyncTests);

    HideCursor(win.ptr);
    if ~debugWindow
        ListenChar(2);      % keep keypresses out of the MATLAB command window
    end

    eyeTrack = eyeTrackSetup(eyeTrack, win.ptr, win.width, win.height, sessionId, bgLevel);

    %% --- Calibration ---------------------------------------------------
    if eyeTrack.enabled && eyeTrack.initialized
        showMessage(win, ['Eye tracker ready.' newline newline ...
                          'Press any key to start calibration.']);
        if calibrateAtStart
            eyeTrackCalibrate(eyeTrack);
        end
        if driftCorrectAtStart
            eyeTrackDriftCorrect(eyeTrack, win.xCenter, win.yCenter);
        end
    end

    %% --- Session state --------------------------------------------------
    state = struct();
    state.eyeTrack = eyeTrack;
    state.src      = gazeSourceInit(eyeTrack, win.ptr, ...
                        struct('smoothAlpha', smoothAlpha, 'holdMs', holdMs, ...
                               'preferEye', preferEye));
    state.trail     = gazeTrailInit(trailLength);
    state.log       = gazeLogInit();
    state.keys      = viewerKeysInit();
    state.showTrail = showTrailAtStart && trailLength > 0;
    state.showHud   = showHudAtStart;
    state.cursor    = struct('style',     cursorStyle, ...
                             'sizePx',    cursorSizePx, ...
                             'color',     cursorColor, ...
                             'lostColor', cursorLostColor, ...
                             'alpha',     cursorAlpha, ...
                             'lineWidth', cursorLineWidth, ...
                             'visible',   showCursorAtStart);

    cfg = struct('fitMode',           fitMode, ...
                 'stimulusScale',     stimulusScale, ...
                 'advanceMode',       advanceMode, ...
                 'slideshowSeconds',  slideshowSeconds, ...
                 'videoLoop',         videoLoop, ...
                 'videoVolume',       videoVolume, ...
                 'logGaze',           logGaze, ...
                 'showSignalWarning', showSignalWarning);

    showMessage(win, ['Look wherever you like.' newline newline ...
                      'SPACE for the next picture, ESC to finish.' newline newline ...
                      'Press any key to begin.']);

    %% --- Presentation loop ----------------------------------------------
    % An index walked by hand rather than a for loop, because the operator can
    % step backwards, and a calibration in the middle has to re-show the
    % stimulus it interrupted rather than skipping past it.
    k = 1;
    while k >= 1 && k <= numel(stimList)

        [state, action] = presentStimulus(win, k, stimList, state, cfg);

        switch action
            case {'timeout', 'next'}
                k = k + 1;
            case 'prev'
                k = max(1, k - 1);
            case 'quit'
                fprintf('Session ended by the operator at stimulus %d.\n', k);
                break
            case 'calibrate'
                eyeTrackCalibrate(state.eyeTrack);
                eyeTrackDriftCorrect(state.eyeTrack, win.xCenter, win.yCenter);
                % k unchanged: re-show the stimulus that was interrupted
            case 'drift'
                eyeTrackDriftCorrect(state.eyeTrack, win.xCenter, win.yCenter);
            otherwise
                k = k + 1;
        end
    end

    if k > numel(stimList)
        showMessage(win, ['Finished.' newline newline 'Press any key to close.']);
    end

catch ME
    gaveUp = true;
    fprintf(2, '\n*** The viewer stopped with an error ***\n%s\n', getReport(ME));
end

%% --- Cleanup: always runs ---------------------------------------------
% Ordered so the things that could lose data happen first. The gaze log is
% written before the EDF is pulled off the Host, because an EDF transfer is the
% step most likely to hang, and there is no reason for that to cost the log too.
try
    if logGaze && exist('state', 'var') && isfield(state, 'log')
        meta = struct('sessionId',   sessionId, ...
                      'when',        datestr(now), ...
                      'screenSize',  [win.width win.height], ...
                      'ifi',         win.ifi, ...
                      'fitMode',     fitMode, ...
                      'smoothAlpha', smoothAlpha, ...
                      'holdMs',      holdMs, ...
                      'gazeSource',  state.src.mode, ...
                      'eyeTrack',    state.eyeTrack);
        gazeLogSave(state.log, stimList, destDir, sessionId, meta);
    end
catch ME
    fprintf(2, 'Warning: could not save the gaze log: %s\n', ME.message);
end

try
    if exist('state', 'var') && isfield(state, 'eyeTrack')
        eyeTrackCleanup(state.eyeTrack, destDir);
    else
        eyeTrackCleanup(eyeTrack, destDir);
    end
catch ME
    fprintf(2, 'Warning: eye tracker cleanup failed: %s\n', ME.message);
end

ListenChar(0);
ShowCursor;
Priority(0);
sca;

if ~gaveUp
    fprintf('\nDone. Session "%s" saved under %s\n', sessionId, destDir);
end
