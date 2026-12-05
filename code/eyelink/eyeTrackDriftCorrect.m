function eyeTrackDriftCorrect(eyeTrack, xCenter, yCenter)
%EYETRACKDRIFTCORRECT  Drift check / correction at the screen centre.
%
%   eyeTrackDriftCorrect(eyeTrack, xCenter, yCenter)
%
%   Worth running before the first stimulus and again whenever the cursor
%   starts to look systematically offset from what the participant is plainly
%   looking at. For this viewer the drift check is not just data hygiene - it
%   is the thing that keeps the on-screen cursor honest, and an operator can
%   see the offset directly rather than having to infer it afterwards.
%
%   The target is drawn on eyeTrack.defaults, so it sits on the same background
%   as the stimuli (see eyeTrackSetup) - correcting drift at a different
%   luminance than the task reintroduces the pupil-size artefact the correction
%   is meant to remove.
%
%   A failed or skipped drift correction is never fatal.

if ~eyeTrack.enabled || ~eyeTrack.initialized
    return
end

try
    % The trailing 1s apply the measured offset to subsequent samples, and let
    % the operator press ESC to fall through to the camera setup screen.
    EyelinkDoDriftCorrection(eyeTrack.defaults, round(xCenter), round(yCenter), 1, 1);

    Eyelink('SetOfflineMode');
    Eyelink('Command', 'clear_screen 0');
    fprintf('Drift correction done.\n');

catch ME
    fprintf('Drift correction skipped (%s). Continuing.\n', ME.message);
    try
        Eyelink('SetOfflineMode');
        Eyelink('Command', 'clear_screen 0');
    catch
    end
end
end
