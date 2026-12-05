function eyeTrackStop(eyeTrack)
%EYETRACKSTOP  End recording for one stimulus.
%
%   A no-op when eye tracking is disabled or failed to initialize.

if ~eyeTrack.enabled || ~eyeTrack.initialized
    return
end

WaitSecs(0.05);            % capture a little gaze past the offset
Eyelink('StopRecording');
end
