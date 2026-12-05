function eyeTrackCalibrate(eyeTrack)
%EYETRACKCALIBRATE  Run the EyeLink calibration / validation routine.
%
%   Hands control to the experimenter at the Host PC, then puts the tracker
%   back into offline mode and clears the Host display.
%
%   A no-op when eye tracking is disabled or failed to initialize, so call
%   sites never need their own guard.

if ~eyeTrack.enabled || ~eyeTrack.initialized
    return
end

fprintf('Starting eye tracking calibration...\n');

EyelinkDoTrackerSetup(eyeTrack.defaults);

Eyelink('SetOfflineMode');            % idle before recording
Eyelink('Command', 'clear_screen 0'); % clear the Host PC display

fprintf('Eye tracking calibration complete.\n');
end
