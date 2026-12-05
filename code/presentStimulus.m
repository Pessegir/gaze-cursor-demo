function [state, action] = presentStimulus(win, stimIdx, stimList, state, cfg)
%PRESENTSTIMULUS  Show one image or video with the live gaze cursor on top.
%
%   [state, action] = presentStimulus(win, stimIdx, stimList, state, cfg)
%
%   One function for both media types on purpose. The gaze half - sampling,
%   smoothing, the trail, the cursor, the logging, the key handling - is
%   identical whether the thing underneath is a photo or a frame of video, and
%   splitting it into two files would mean fixing every cursor bug twice. Only
%   the few lines that produce "the texture to draw this frame" differ.
%
%   state carries everything that outlives one stimulus:
%       .src    gaze source      (gazeSourceInit)
%       .trail  trail buffer     (gazeTrailInit)
%       .log    frame record     (gazeLogInit)
%       .keys   keyboard state   (viewerKeysInit)
%       .cursor cursor appearance, with .visible toggled live by the G key
%       .showTrail, .showHud    live toggles
%
%   action is what ended the presentation:
%       'timeout'  the stimulus ran its course
%       'next' 'prev' 'quit' 'calibrate' 'drift'
%
%   'calibrate' and 'drift' are returned rather than handled here because both
%   take over the display: the caller has to tear this stimulus down, run the
%   routine, and come back. Handling them mid-loop would leave a half-drawn
%   frame and a movie still playing behind the calibration screen.

stim = stimList(stimIdx);

% 'key' (the default) means nothing on screen is on a clock: an image stays up
% until a key is pressed, and a video that reaches its end holds the last frame
% rather than jumping to the next stimulus. A video ending is a moment when you
% are often still watching where the gaze goes, and having the picture yanked
% away at exactly that point is the single most annoying thing this loop could
% do. In 'time' mode both advance on their own.
autoAdvance = strcmpi(cfg.advanceMode, 'time');

%% --- Open the stimulus ------------------------------------------------
movie      = [];
tex        = [];
frameTex   = [];
movieEnded = false;

switch stim.type
    case 'image'
        [tex, srcW, srcH] = loadImageTexture(win.ptr, stim.path, win.bgLevel);
        maxDur = Inf;
        if autoAdvance
            maxDur = cfg.slideshowSeconds;
        end

    case 'video'
        [movie, ~, ~, srcW, srcH] = Screen('OpenMovie', win.ptr, stim.path);

        % Some containers report 0 for width/height until the first frame is
        % decoded. Falling back to the screen size keeps the fit sane rather
        % than producing a degenerate rect.
        if srcW <= 0 || srcH <= 0
            srcW = win.width;
            srcH = win.height;
        end

        % No duration cap either way: the movie runs until it ends (or forever,
        % when looping), and what happens at that point is decided by
        % autoAdvance down in the frame loop.
        maxDur = Inf;

        % double(), not the logical straight from the options block: the Screen
        % mex type-checks its arguments and rejects a MATLAB logical here with
        % an "Incorrect argument type supplied" error rather than coercing it.
        Screen('PlayMovie', movie, 1, double(cfg.videoLoop), double(cfg.videoVolume));

    otherwise
        error('presentStimulus:type', 'Unknown stimulus type ''%s''.', stim.type);
end

if isempty(maxDur) || maxDur <= 0
    maxDur = Inf;                       % advance on a key press only
end

% The picture is fitted into an area that may be smaller than the screen, so it
% can be kept inside the calibrated region - see stimulusScale in
% runGazeCursor.m. At 1.0 this is just win.rect and nothing changes.
drawArea = win.rect;
scale = 1;
if isfield(cfg, 'stimulusScale') && ~isempty(cfg.stimulusScale)
    scale = min(max(cfg.stimulusScale, 0.1), 1);
end
if scale < 1
    drawArea = CenterRect([0, 0, ...
                           round((win.rect(3) - win.rect(1)) * scale), ...
                           round((win.rect(4) - win.rect(2)) * scale)], win.rect);
end

imgRect = fitRectToScreen(srcW, srcH, drawArea, cfg.fitMode);

%% --- Start recording --------------------------------------------------
eyeTrackStatus(state.eyeTrack, 'STIM %d/%d  %s', stimIdx, numel(stimList), stim.name);
eyeTrackStart(state.eyeTrack);

% The gaze source resolves which eye on its first sample, which is only
% meaningful once recording has started, so clear it at every stimulus onset.
% It also means a mid-session recalibration that switches eyes is picked up.
state.src.eyeIdx = [];

action = 'timeout';
frame  = 0;

Screen('FillRect', win.ptr, WhiteIndex(win.ptr) * win.bgLevel);
t0 = Screen('Flip', win.ptr);

% Written immediately after the flip that cleared to background, so the EDF
% timestamp lines up with the physical screen rather than with whenever MATLAB
% got round to it.
eyeTrackMessage(state.eyeTrack, 'STIM_ONSET %d %s %s', stimIdx, stim.type, stim.name);
eyeTrackMessage(state.eyeTrack, 'STIM_RECT %d %d %d %d', ...
                round(imgRect(1)), round(imgRect(2)), round(imgRect(3)), round(imgRect(4)));
eyeTrackMessage(state.eyeTrack, 'STIM_SOURCE_SIZE %d %d', srcW, srcH);

%% --- Frame loop -------------------------------------------------------
while true
    t   = GetSecs;
    now = t - t0;

    if now >= maxDur
        action = 'timeout';
        break
    end

    % --- the picture underneath ---------------------------------------
    if ~isempty(movie) && ~movieEnded
        % Non-blocking: returns 0 when no new frame is ready yet. That is the
        % point - we keep flipping at the display's refresh rate and redraw the
        % last decoded frame, so the CURSOR stays smooth at 60 Hz even when the
        % video underneath is 24 fps. Blocking here would peg the cursor to the
        % video's frame rate and make it look broken.
        newTex = Screen('GetMovieImage', win.ptr, movie, 0);

        if newTex > 0
            if ~isempty(frameTex) && frameTex > 0
                Screen('Close', frameTex);
            end
            frameTex = newTex;
        elseif newTex < 0
            % Movie finished. In slideshow mode that ends the stimulus; in key
            % mode we stop polling and keep drawing the final frame, with the
            % gaze cursor still live over it, until a key arrives.
            if autoAdvance
                action = 'timeout';
                break
            end
            movieEnded = true;
        end
        tex = frameTex;
    end

    Screen('FillRect', win.ptr, WhiteIndex(win.ptr) * win.bgLevel);
    if ~isempty(tex) && tex > 0
        Screen('DrawTexture', win.ptr, tex, [], imgRect);
    end

    % --- the gaze on top ----------------------------------------------
    state.src = gazeSourceSample(state.src, t);

    if state.showTrail && state.src.present
        state.trail = gazeTrailPush(state.trail, state.src.x, state.src.y);
    end

    trailToDraw = [];
    if state.showTrail
        trailToDraw = state.trail;
    end
    drawGazeCursor(win.ptr, state.src, trailToDraw, state.cursor);

    drawViewerOverlay(win, state, stimIdx, numel(stimList), stim, now, maxDur, cfg);

    Screen('Flip', win.ptr);
    frame = frame + 1;

    if cfg.logGaze
        state.log = gazeLogAppend(state.log, stimIdx, frame, now, ...
                                  state.src, imgRect, srcW, srcH);
    end

    % --- keys ----------------------------------------------------------
    [state.keys, key] = viewerKeysPoll(state.keys);

    switch key
        case ''
            % nothing
        case 'toggleCursor'
            state.cursor.visible = ~state.cursor.visible;
        case 'toggleTrail'
            state.showTrail = ~state.showTrail;
            if ~state.showTrail
                state.trail = gazeTrailInit(state.trail.cap);   % clear it
            end
        case 'toggleHud'
            state.showHud = ~state.showHud;
        case 'pause'
            % A movie that has already run out is not resumed - restarting
            % playback there would replay it from the beginning, which is not
            % what "unpause" means.
            if ~isempty(movie) && ~movieEnded
                Screen('PlayMovie', movie, 0);
                showMessage(win, 'Paused\n\nPress any key to continue');
                Screen('PlayMovie', movie, 1, double(cfg.videoLoop), double(cfg.videoVolume));
            else
                showMessage(win, 'Paused\n\nPress any key to continue');
            end
            state.keys.wasDown = true;
        otherwise
            action = key;               % next / prev / quit / calibrate / drift
            break
    end
end

%% --- Tear down --------------------------------------------------------
eyeTrackMessage(state.eyeTrack, 'STIM_OFFSET %d %s %s', stimIdx, stim.type, stim.name);
eyeTrackStop(state.eyeTrack);

if ~isempty(movie)
    Screen('PlayMovie', movie, 0);
    if ~isempty(frameTex) && frameTex > 0
        Screen('Close', frameTex);
    end
    Screen('CloseMovie', movie);
elseif ~isempty(tex) && tex > 0
    Screen('Close', tex);
end

% The trail is a property of the picture being looked at, not of the session -
% carrying it across a stimulus boundary would draw a line from the last
% fixation on the old image to the first on the new one, which never happened.
state.trail = gazeTrailInit(state.trail.cap);
end
