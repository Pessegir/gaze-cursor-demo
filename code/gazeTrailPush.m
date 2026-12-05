function trail = gazeTrailPush(trail, x, y)
%GAZETRAILPUSH  Add one position to the trail. Call once per drawn frame.

if isempty(trail) || trail.cap == 0 || isnan(x) || isnan(y)
    return
end

trail.idx        = mod(trail.idx, trail.cap) + 1;
trail.x(trail.idx) = x;
trail.y(trail.idx) = y;
trail.n          = min(trail.n + 1, trail.cap);
end
