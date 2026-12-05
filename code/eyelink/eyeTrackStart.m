function eyeTrackStart(eyeTrack)
%EYETRACKSTART  Begin recording for one stimulus.
%
%   Recording is started and stopped per stimulus so the EDF has clean trial
%   boundaries that Data Viewer can segment on. It also has to happen before
%   any gaze can be read from the link: the live cursor is fed by link samples,
%   and the link is silent unless the tracker is recording.
%
%   A no-op when eye tracking is disabled or failed to initialize.

if ~eyeTrack.enabled || ~eyeTrack.initialized
    return
end

Eyelink('Command', 'set_idle_mode');
WaitSecs(0.05);            % let the tracker settle before recording
Eyelink('StartRecording');
WaitSecs(0.05);            % record a few samples before the first frame
end
