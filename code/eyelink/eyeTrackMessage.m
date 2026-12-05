function eyeTrackMessage(eyeTrack, fmt, varargin)
%EYETRACKMESSAGE  Write one timestamped message into the EDF.
%
%   eyeTrackMessage(eyeTrack, 'STIM_ONSET %s', name)
%
%   These are the markers an offline analysis segments on, so they are the only
%   link between the EDF's gaze stream and which picture was on screen.
%
%   Formatted here with sprintf and passed as a single complete string: the
%   Eyelink mex is unreliable about doing its own formatting, and this removes
%   any dependence on the toolbox version.
%
%   A no-op when eye tracking is disabled or failed to initialize.

if ~eyeTrack.enabled || ~eyeTrack.initialized
    return
end

if isempty(varargin)
    msg = fmt;
else
    msg = sprintf(fmt, varargin{:});
end

Eyelink('message', '%s', msg);
end
