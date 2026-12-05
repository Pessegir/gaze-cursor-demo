function log = gazeLogAppend(log, stimIdx, frame, t, src, imgRect, srcW, srcH)
%GAZELOGAPPEND  Add one frame to the record.
%
%   log = gazeLogAppend(log, stimIdx, frame, t, src, imgRect, srcW, srcH)
%
%   imgRect is where the stimulus was drawn on screen and srcW/srcH its native
%   size, which together turn screen gaze into image gaze. u/v/px/py come out
%   NaN when gaze was off the picture (in the letterbox, or off screen), which
%   is honest: there was nothing there to look at.

if log.n >= log.cap
    log = grow(log);
end

i = log.n + 1;

rectW = imgRect(3) - imgRect(1);
rectH = imgRect(4) - imgRect(2);

u = (src.x - imgRect(1)) / rectW;
v = (src.y - imgRect(2)) / rectH;

if ~src.present || isnan(u) || u < 0 || u > 1 || v < 0 || v > 1
    u = NaN; v = NaN;
    px = NaN; py = NaN;
else
    px = u * srcW;
    py = v * srcH;
end

log.stim(i)  = stimIdx;
log.frame(i) = frame;
log.t(i)     = t;
log.rawX(i)  = src.rawX;
log.rawY(i)  = src.rawY;
log.x(i)     = src.x;
log.y(i)     = src.y;
log.valid(i) = double(src.valid);
log.u(i)     = u;
log.v(i)     = v;
log.px(i)    = px;
log.py(i)    = py;

log.n = i;
end

% -------------------------------------------------------------------------
function log = grow(log)
%GROW  Double the capacity. Doubling, not a fixed increment, so the number of
%      reallocations over a long session stays logarithmic.

newCap = log.cap * 2;
pad    = zeros(newCap - log.cap, 1);

for f = {'stim','frame','t','rawX','rawY','x','y','valid','u','v','px','py'}
    log.(f{1}) = [log.(f{1}); pad];
end

log.cap = newCap;
end
