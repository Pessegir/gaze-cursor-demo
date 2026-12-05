function eyeTrackStatus(eyeTrack, fmt, varargin)
%EYETRACKSTATUS  Put a line on the EyeLink Host operator display.
%
%   eyeTrackStatus(eyeTrack, 'STIM %d/%d  %s', i, n, name)
%
%   Writes record_status_message, the line at the bottom of the operator
%   display while recording, so whoever is watching the Host laptop knows which
%   stimulus is up. Call BEFORE eyeTrackStart so the line is already there.
%
%   A command, not a message: it does not appear in the EDF.
%
%   The string is formatted here with sprintf and handed over complete, because
%   the Eyelink mex is unreliable about doing its own formatting. The Host
%   truncates around 80 characters.

if ~eyeTrack.enabled || ~eyeTrack.initialized
    return
end

if isempty(varargin)
    msg = fmt;
else
    msg = sprintf(fmt, varargin{:});
end
if numel(msg) > 78
    msg = msg(1:78);
end

Eyelink('command', sprintf('record_status_message "%s"', msg));
end
