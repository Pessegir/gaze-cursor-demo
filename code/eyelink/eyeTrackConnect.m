function eyeTrack = eyeTrackConnect(eyeTrack)
%EYETRACKCONNECT  Open the EyeLink connection, BEFORE the stimulus window.
%
%   eyeTrack = eyeTrackConnect(eyeTrack)
%
%   Must be called before the Psychtoolbox window opens. When no tracker is
%   reachable EyelinkInit puts up EyelinkDummyModeDlg, a normal dialog asking
%   whether to continue in dummy mode; called after a fullscreen window exists
%   that dialog is buried underneath it and is very hard to reach.
%
%   Expects:
%       .enabled    false skips the connection entirely
%
%   Adds:
%       .connected  true if EyelinkInit succeeded (real or dummy)
%       .dummy      true if the tracker fell back to dummy mode
%
%   On failure .enabled is set false and every other eyeTrack* helper becomes a
%   no-op. The viewer then falls back to the mouse as its gaze source, so a
%   missing tracker never stops you testing the presentation itself.
%
%   Adapted from exp_2_eyeTracking/code/shared/eyeTrackConnect.m.

eyeTrack.connected   = false;
eyeTrack.dummy       = false;
eyeTrack.initialized = false;

if ~eyeTrack.enabled
    fprintf('Eye tracking disabled - the mouse will drive the gaze cursor.\n');
    return
end

fprintf('Connecting to the eye tracker (before the stimulus window opens)...\n');

try
    [result, dummy] = EyelinkInit();
    if result ~= 1
        error('eyeTrackConnect:init', 'EyelinkInit returned failure code %d', result);
    end

    eyeTrack.connected = true;
    eyeTrack.dummy     = logical(dummy);

    [eyeTrack.version, eyeTrack.versionString] = Eyelink('GetTrackerVersion');
    fprintf('Connected to %s (version %d)\n', eyeTrack.versionString, eyeTrack.version);

    if eyeTrack.dummy
        fprintf('\n*** EYE TRACKER IS IN DUMMY MODE - there is no real gaze signal. ***\n');
        fprintf('The viewer will drive the cursor from the mouse instead.\n\n');
        eyeTrack.enabled = false;   % dummy mode has nothing to draw a cursor from
    end

catch ME
    fprintf('\n*** EYE TRACKER CONNECTION FAILED ***\n');
    fprintf('Error: %s\n', ME.message);

    if contains(ME.message, 'MEX-file') || contains(ME.message, 'module could not be found')
        fprintf('This looks like an EyeLink SDK installation issue.\n');
        fprintf('  1. Install the SR Research EyeLink Developers Kit\n');
        fprintf('  2. Make sure the EyeLink Toolbox is on the MATLAB path\n');
    else
        fprintf('This may be a hardware connection issue.\n');
        fprintf('Ensure the EyeLink tracker is connected and powered on.\n');
    end

    fprintf('Continuing with the MOUSE as the gaze source.\n');
    fprintf('*************************************\n\n');

    eyeTrack.enabled   = false;
    eyeTrack.connected = false;
end
end
