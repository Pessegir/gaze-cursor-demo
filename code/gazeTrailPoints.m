function [x, y, age] = gazeTrailPoints(trail)
%GAZETRAILPOINTS  Unwrap the ring buffer, newest first.
%
%   [x, y, age] = gazeTrailPoints(trail)
%
%   age runs 0 (the newest point) to 1 (the oldest still held), which is what
%   drawGazeCursor multiplies its alpha and size by to make the tail fade.

x = []; y = []; age = [];

if isempty(trail) || trail.n == 0
    return
end

% Walk backwards from the most recent slot, wrapping around
order = mod(trail.idx - (0:trail.n-1) - 1, trail.cap) + 1;

x = trail.x(order);
y = trail.y(order);

keep = ~isnan(x) & ~isnan(y);
x = x(keep);
y = y(keep);

if isempty(x)
    age = [];
elseif isscalar(x)
    age = 0;
else
    age = (0:numel(x)-1) / (numel(x) - 1);
end
end
