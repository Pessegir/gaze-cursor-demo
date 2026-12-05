function src = gazeSourceInit(eyeTrack, window, opts)
%GAZESOURCEINIT  Prepare the thing that answers "where is the participant looking?"
%
%   src = gazeSourceInit(eyeTrack, window, opts)
%
%   Returns a state struct to hand to gazeSourceSample every frame. Two modes:
%
%     'eyelink'  real gaze, pulled off the link one sample at a time
%     'mouse'    the mouse pointer stands in for the eye
%
%   The mouse mode is not a toy. It means the whole presentation side of this
%   viewer - image loading, fitting, video playback, the cursor drawing, the
%   logging - can be developed and debugged on any laptop, and it means a
%   session is not lost if the tracker dies mid-run. Everything downstream sees
%   the same fields either way, so no call site has to know which is active.
%
%   opts fields (all optional, see runGazeCursor.m for the documented defaults):
%       .smoothAlpha  0-1, exponential smoothing weight on the NEW sample.
%                     1 = raw. Lower = smoother but laggier.
%       .holdMs       how long to keep showing the last good position after
%                     the signal drops out, before the cursor is marked lost.
%       .preferEye    'auto' | 'left' | 'right'
%
%   NOTE ON EYE SELECTION: Eyelink('EyeAvailable') is only meaningful once the
%   tracker is recording, so it is resolved lazily on the first sample rather
%   than here. Calling it before StartRecording returns -1 and you would silently
%   index the wrong column of gx/gy for the whole session.

if nargin < 3
    opts = struct();
end

src = struct();
src.window      = window;
src.smoothAlpha = getOpt(opts, 'smoothAlpha', 0.35);
src.holdSecs    = getOpt(opts, 'holdMs',      120) / 1000;
src.preferEye   = getOpt(opts, 'preferEye',   'auto');

% Live state, updated by gazeSourceSample
src.eyeIdx      = [];      % 1-based column of gx/gy; [] until resolved
src.missing     = -32768;  % EyeLink's MISSING_DATA, overwritten from el below
src.rawX        = NaN;
src.rawY        = NaN;
src.x           = NaN;     % smoothed, this is what gets drawn
src.y           = NaN;
src.valid       = false;   % a good sample arrived on THIS call
src.present     = false;   % we have a position worth drawing (valid, or held)
src.lastGoodT   = -Inf;
src.nSamples    = 0;
src.nMissing    = 0;

if eyeTrack.enabled && eyeTrack.initialized
    src.mode = 'eyelink';
    if isfield(eyeTrack, 'defaults') && isfield(eyeTrack.defaults, 'MISSING_DATA')
        src.missing = eyeTrack.defaults.MISSING_DATA;
    end
    fprintf('Gaze source: EyeLink (live).\n');
else
    src.mode = 'mouse';
    fprintf('Gaze source: MOUSE (no live tracker - move the mouse to stand in for the eye).\n');
end
end

% -------------------------------------------------------------------------
function v = getOpt(opts, name, default)
if isfield(opts, name) && ~isempty(opts.(name))
    v = opts.(name);
else
    v = default;
end
end
