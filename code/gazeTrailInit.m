function trail = gazeTrailInit(nPoints)
%GAZETRAILINIT  Ring buffer holding the last N drawn gaze positions.
%
%   trail = gazeTrailInit(nPoints)
%
%   The trail is what turns a cursor into something you can actually read over
%   someone's shoulder: a bare dot tells you where the eye is now, the fading
%   tail behind it tells you how it got there, so saccades and fixation
%   clusters are visible live rather than only in an offline scanpath plot.
%
%   A ring buffer rather than a growing array because this is written to on
%   every single frame - reallocating inside the presentation loop is exactly
%   the kind of thing that costs a dropped frame.
%
%   Pass 0 or [] to disable the trail; gazeTrailPush then does nothing.

if nargin < 1 || isempty(nPoints)
    nPoints = 0;
end

trail.cap  = max(0, round(nPoints));
trail.x    = nan(1, trail.cap);
trail.y    = nan(1, trail.cap);
trail.idx  = 0;    % index of the most recently written slot
trail.n    = 0;    % how many slots are filled
end
