function src = gazeSourceSample(src, t)
%GAZESOURCESAMPLE  Read the newest gaze position. Call once per frame.
%
%   src = gazeSourceSample(src, t)
%
%   t is the current time in seconds (GetSecs). Updates, in src:
%       .rawX .rawY   the sample exactly as the tracker reported it
%       .x .y         exponentially smoothed - draw THESE
%       .valid        a good sample arrived on this call
%       .present      there is a position worth drawing (valid, or recently
%                     valid and still inside the hold window)
%
%   WHY SMOOTHING. Raw 1000 Hz gaze has tremor and microsaccades in it, and a
%   cursor drawn straight from it shimmers in a way that reads as "the tracker
%   is broken" even when it is perfect. The exponential filter is one line, has
%   no buffer to warm up, and its lag is predictable. It is display polish only:
%   .rawX/.rawY are logged untouched, and the EDF is untouched entirely, so
%   nothing about the smoothing can reach an analysis.
%
%   WHY HOLD-THEN-DROP. Blinks take 100-400 ms and produce missing samples the
%   whole way through. Hiding the cursor on the first missing sample makes it
%   flicker several times a minute; leaving it up forever means a cursor frozen
%   in place when tracking is genuinely lost. So: keep drawing the last good
%   position for holdSecs, then admit it is gone and let the caller show that.
%
%   Note we take only the NEWEST sample per frame and let the rest go by. At
%   1000 Hz against a 60 Hz display that discards about 94% of samples - which
%   is right for drawing a cursor, and irrelevant for the record, because the
%   EDF on the Host has every one of them.

src.valid = false;

switch src.mode

    case 'eyelink'
        % Resolve which eye once, on the first call after recording starts.
        % Before StartRecording this returns -1 and would leave us indexing the
        % wrong column of gx/gy for the whole session, so it is deliberately not
        % done in gazeSourceInit.
        if isempty(src.eyeIdx)
            src.eyeIdx = resolveEye(src.preferEye);
        end

        if ~isempty(src.eyeIdx) && Eyelink('NewFloatSampleAvailable') > 0
            evt = Eyelink('NewestFloatSample');

            gx = evt.gx(src.eyeIdx);
            gy = evt.gy(src.eyeIdx);
            pa = evt.pa(src.eyeIdx);

            % All three checks are needed. During a blink the tracker keeps
            % producing samples; it reports MISSING_DATA for position, and pupil
            % area goes to 0. Either one alone lets blink frames through on some
            % tracker/firmware combinations.
            if gx ~= src.missing && gy ~= src.missing && pa > 0
                src.rawX  = gx;
                src.rawY  = gy;
                src.valid = true;
            end
        end

    case 'mouse'
        [mx, my] = GetMouse(src.window);
        src.rawX  = mx;
        src.rawY  = my;
        src.valid = true;

    otherwise
        error('gazeSourceSample:mode', 'Unknown gaze source mode ''%s''.', src.mode);
end

if src.valid
    src.nSamples  = src.nSamples + 1;
    src.lastGoodT = t;

    a = src.smoothAlpha;
    if isnan(src.x) || a >= 1
        src.x = src.rawX;               % first sample, or smoothing off
        src.y = src.rawY;
    else
        src.x = a * src.rawX + (1 - a) * src.x;
        src.y = a * src.rawY + (1 - a) * src.y;
    end

    src.present = true;
else
    src.nMissing = src.nMissing + 1;
    src.present  = ~isnan(src.x) && (t - src.lastGoodT) <= src.holdSecs;
end
end

% -------------------------------------------------------------------------
function idx = resolveEye(preferEye)
%RESOLVEEYE  1-based column of evt.gx/gy to read, or [] if nothing is tracked.
%
%   Eyelink('EyeAvailable') returns 0 = left, 1 = right, 2 = binocular,
%   -1 = not available yet. evt.gx is [left right], so the column is code+1.

idx = [];

try
    eyeUsed = Eyelink('EyeAvailable');
catch
    return
end

switch preferEye
    case 'left'
        if eyeUsed == 0 || eyeUsed == 2
            idx = 1;
            return
        end
    case 'right'
        if eyeUsed == 1 || eyeUsed == 2
            idx = 2;
            return
        end
end

% 'auto', or the preferred eye is not being tracked: take what there is, and
% for a binocular recording take the left, which is the EyeLink convention.
switch eyeUsed
    case 0,  idx = 1;
    case 1,  idx = 2;
    case 2,  idx = 1;
    otherwise
        idx = [];   % -1: not recording yet. Try again next frame.
end
end
