function log = gazeLogInit(capacity)
%GAZELOGINIT  Preallocated per-frame record of what was drawn.
%
%   log = gazeLogInit(capacity)
%
%   This is a record of the CURSOR, one row per presented frame, not a
%   substitute for the EDF. The EDF on the Host has every sample at the full
%   rate; this has the ~60 Hz subset that was actually used to draw, plus the
%   thing the EDF cannot know - where the gaze fell inside the picture. That
%   mapping is the useful part: gaze in source-image pixels stays comparable
%   across screens, resolutions and fit modes.
%
%   Preallocated and doubled on demand rather than grown row by row, because
%   this is appended to inside the presentation loop.

if nargin < 1 || isempty(capacity)
    capacity = 20000;      % ~5.5 min at 60 Hz before the first reallocation
end

z = zeros(capacity, 1);

log.n     = 0;
log.cap   = capacity;
log.stim  = z;      % index into the stimulus list
log.frame = z;      % frame number within this stimulus
log.t     = z;      % seconds since stimulus onset
log.rawX  = z;      % gaze as the tracker reported it, screen pixels
log.rawY  = z;
log.x     = z;      % smoothed, i.e. where the cursor was actually drawn
log.y     = z;
log.valid = z;      % 1 = a fresh good sample, 0 = held or missing
log.u     = z;      % 0-1 across the displayed image (NaN outside)
log.v     = z;
log.px    = z;      % gaze in SOURCE image pixels - the screen-independent one
log.py    = z;
end
