function eyeTrack = eyeTrackSetup(eyeTrack, window, screenXpixels, screenYpixels, sessionId, bgLevel)
%EYETRACKSETUP  Configure the EyeLink and open an EDF file.
%
%   eyeTrack = eyeTrackSetup(eyeTrack, window, screenXpixels, screenYpixels, ...
%                            sessionId, bgLevel)
%
%   Call AFTER the Psychtoolbox window is open and AFTER eyeTrackConnect.
%
%   Two things here matter more for this viewer than they did in the parent
%   experiment:
%
%   1. link_sample_data must include GAZE. The live cursor is drawn from
%      samples pulled off the *link* every frame, not from the EDF, so if GAZE
%      is missing from the link filter the file still looks perfect and the
%      cursor never moves. This is the single most common way this demo fails.
%
%   2. Calibration covers the FULL screen (proportion 1.0). The parent
%      experiment calibrated over the central half because its stimuli lived on
%      a small hexagon; here a photo fills the display and gaze can legitimately
%      land in a corner, so the calibrated area has to match.
%
%   bgLevel is the background the window was opened with. The calibration
%   screen is forced to the same level: pupil size follows luminance, and the
%   apparent pupil centre shifts relative to the corneal reflection as the pupil
%   dilates, so calibrating at one brightness and recording at another puts a
%   systematic offset into every gaze coordinate - which for this demo means a
%   cursor that sits visibly off what the participant is looking at.
%
%   Adapted from exp_2_eyeTracking/code/shared/eyeTrackSetup.m.

eyeTrack.initialized = false;

if ~eyeTrack.enabled
    return
end

if ~isfield(eyeTrack, 'connected') || ~eyeTrack.connected
    fprintf('Eye tracker not connected - call eyeTrackConnect before opening the window.\n');
    eyeTrack.enabled = false;
    return
end

fprintf('Configuring the eye tracker...\n');

try
    if nargin < 6 || isempty(bgLevel)
        bgLevel = 0.5;
    end

    defaults = EyelinkInitDefaults(window);
    defaults.backgroundcolour          = bgLevel * WhiteIndex(window);
    defaults.calibrationtargetcolour   = BlackIndex(window);
    defaults.msgfontcolour             = BlackIndex(window);
    EyelinkUpdateDefaults(defaults);
    eyeTrack.defaults = defaults;
    eyeTrack.bgLevel  = bgLevel;

    % Head-support configuration
    if eyeTrack.mode == 1
        Eyelink('command', 'elcl_select_configuration = RTABLER'); % remote / head sticker
    else
        Eyelink('command', 'elcl_select_configuration = MTABLER'); % chin rest
    end

    Eyelink('command', ['calibration_type = ' eyeTrack.calibration]);

    % Sampling rate. Requested rather than left to whatever the Host PC was last
    % set to; an EyeLink 1000 refuses 1000 Hz in configurations that cannot reach
    % it (binocular commonly caps at 500), so fall back rather than assume.
    requested = eyeTrack.sampleRate;
    if isempty(requested)
        requested = 1000;
    end
    eyeTrack.sampleRateRequested = requested;
    eyeTrack.sampleRate = NaN;

    for rate = unique([requested, 500], 'stable')
        if Eyelink('command', 'sample_rate = %d', rate) == 0
            eyeTrack.sampleRate = rate;
            break
        end
        fprintf('Tracker refused sample_rate = %d Hz.\n', rate);
    end

    % Confirm against the tracker - a command can be accepted and still not
    % change the rate.
    try
        [readOk, reply] = Eyelink('ReadFromTracker', 'sample_rate');
        reported = str2double(reply);
        if readOk == 0 && ~isnan(reported)
            eyeTrack.sampleRate = reported;
        end
    catch
        % ReadFromTracker is missing in some toolbox versions.
    end

    if isnan(eyeTrack.sampleRate)
        fprintf('WARNING: could not set or read the sampling rate.\n');
    else
        fprintf('Sampling at %g Hz.\n', eyeTrack.sampleRate);
    end

    % Maps gaze to screen coordinates. A command, not a message: it configures
    % the tracker and does not appear in the EDF. The matching DISPLAY_COORDS
    % message goes in after Openfile, below.
    Eyelink('command', 'screen_pixel_coords = %ld %ld %ld %ld', 0, 0, screenXpixels-1, screenYpixels-1);

    % What lands in the EDF, and - critically for the live cursor - on the link.
    Eyelink('command', 'file_event_filter = LEFT,RIGHT,FIXATION,SACCADE,BLINK,MESSAGE,BUTTON,INPUT');
    Eyelink('command', 'file_sample_data = LEFT,RIGHT,GAZE,HREF,AREA,HTARGET,GAZERES,STATUS,INPUT');
    Eyelink('command', 'link_event_filter = LEFT,RIGHT,FIXATION,SACCADE,BLINK,MESSAGE,BUTTON,INPUT');
    Eyelink('command', 'link_sample_data = LEFT,RIGHT,GAZE,GAZERES,AREA,HTARGET,STATUS,INPUT');

    % How far out the calibration targets are spread, as a proportion of the
    % screen. THIS IS THE SETTING THAT DECIDES WHETHER CALIBRATION IS PLEASANT
    % OR IMPOSSIBLE.
    %
    % This was 1.0 1.0 - targets pushed right to the physical edge of the
    % display - on the reasoning that a full-screen photo lets gaze reach the
    % corners, so the corners ought to be calibrated. That reasoning is fine and
    % the setting was still wrong: at the screen edge the eye is rotated far
    % enough off-axis that the eyelid starts to occlude the pupil and the
    % corneal reflection slides toward the edge of the cornea, so the tracker
    % often simply cannot accept the point. A calibration you cannot complete is
    % worth nothing, however well it would have covered the corners.
    %
    % EyeLink's own default is about 0.88 x 0.83, which is already inside the
    % edge. Pulling further in makes each target easier to hold and the whole
    % procedure quicker; the cost is that gaze beyond the calibrated area is
    % extrapolated rather than measured, so it drifts off out there. Keep the
    % viewed content inside this area and that cost never arrives - see
    % stimulusScale in runGazeCursor.m.
    prop = 0.70;
    if isfield(eyeTrack, 'calibrationProportion') && ~isempty(eyeTrack.calibrationProportion)
        prop = eyeTrack.calibrationProportion;
    end
    prop = min(max(prop, 0.2), 1.0);

    if isscalar(prop)
        prop = [prop prop];
    end

    Eyelink('command', 'calibration_area_proportion %.4f %.4f', prop(1), prop(2));
    Eyelink('command', 'validation_area_proportion %.4f %.4f', prop(1), prop(2));
    eyeTrack.calibrationProportion = prop;
    fprintf('Calibration spread: %.0f%% x %.0f%% of the screen.\n', 100*prop(1), 100*prop(2));

    % EDF filenames are limited to 8 characters before the extension
    stem = [eyeTrack.filePrefix sessionId];
    stem = regexprep(stem, '[^A-Za-z0-9_]', '');
    if numel(stem) > 8
        stem = stem(1:8);
    end
    if isempty(stem)
        stem = 'GAZE';
    end
    eyeTrack.edfFile = [stem '.edf'];
    fprintf('Creating EDF file: %s\n', eyeTrack.edfFile);

    Eyelink('Openfile', eyeTrack.edfFile);

    % Everything below is a MESSAGE, so it must stay AFTER Openfile - messages
    % sent before the EDF exists are discarded by the tracker.
    Eyelink('command', 'add_file_preamble_text', 'Gaze cursor viewer (free viewing)');
    Eyelink('message', '%s', sprintf('SESSION %s', sessionId));
    Eyelink('message', '%s', sprintf('EXPERIMENT_START %s', datestr(now)));
    Eyelink('message', '%s', sprintf('DISPLAY_COORDS %d %d %d %d', 0, 0, screenXpixels-1, screenYpixels-1));

    if ~isnan(eyeTrack.sampleRate)
        Eyelink('message', '%s', sprintf('SAMPLE_RATE %g', eyeTrack.sampleRate));
    end

    modeName = 'MTABLER (chin rest, head stabilised)';
    if eyeTrack.mode == 1
        modeName = 'RTABLER (remote, head target sticker)';
    end
    Eyelink('message', '%s', sprintf('TRACKING_MODE %d %s', eyeTrack.mode, modeName));
    Eyelink('message', '%s', sprintf('BACKGROUND_LEVEL %.4f', bgLevel));

    eyeTrack.initialized = true;
    fprintf('Eye tracking configuration successful.\n');

catch ME
    fprintf('\n*** EYE TRACKING CONFIGURATION FAILED ***\n');
    fprintf('Error: %s\n', ME.message);
    fprintf('Continuing with the MOUSE as the gaze source.\n');
    fprintf('*********************************************\n\n');

    eyeTrack.enabled     = false;
    eyeTrack.initialized = false;
end
end
