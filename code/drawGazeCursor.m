function drawGazeCursor(window, src, trail, cur)
%DRAWGAZECURSOR  Draw the gaze marker (and its trail) on top of the stimulus.
%
%   drawGazeCursor(window, src, trail, cur)
%
%   Call after the stimulus is drawn and before the flip, so the marker always
%   sits on top. Needs alpha blending, which openViewerWindow enables.
%
%   src    from gazeSourceSample: .x .y .present .valid
%   trail  from gazeTrailPush, or [] for no trail
%   cur    appearance options, see runGazeCursor.m:
%           .style      'dot' | 'ring' | 'crosshair' | 'bullseye'
%           .sizePx     outer diameter in pixels
%           .color      [r g b] 0-1
%           .lostColor  [r g b] used while the signal is missing but held
%           .alpha      0-1 opacity of the marker
%           .lineWidth  pixels, for the ring / crosshair strokes
%           .visible    false draws nothing (the G key toggles this live)
%
%   DESIGN NOTE. The marker is drawn hollow by default ('ring'). A filled dot
%   sits exactly on the thing being looked at and hides it, which for a viewer
%   whose whole point is "show me what they are looking at" is the wrong
%   trade - you end up watching the cursor instead of the picture. A ring
%   leaves the fixated content visible through the middle.

if ~cur.visible || ~src.present
    return
end

x = src.x;
y = src.y;

if src.valid
    rgb = cur.color;
else
    rgb = cur.lostColor;   % held-over position: shown, but visibly different
end

%% Trail first, so the live marker draws over the top of it
if ~isempty(trail) && trail.n > 0
    [tx, ty, age] = gazeTrailPoints(trail);
    if ~isempty(tx)
        % Older points fade out and shrink. age is 0 (newest) to 1 (oldest).
        w      = (1 - age);
        alphas = cur.alpha * 0.55 * w;
        sizes  = max(2, cur.sizePx * 0.28 * w);

        colors = [repmat(rgb(:), 1, numel(tx)); alphas(:)'];
        Screen('DrawDots', window, [tx(:)'; ty(:)'], sizes(:)', colors, [], 2);
    end
end

%% The marker itself
r    = cur.sizePx / 2;
rect = [x - r, y - r, x + r, y + r];
col  = [rgb(:)' cur.alpha];

switch cur.style
    case 'dot'
        Screen('FillOval', window, col, rect);

    case 'ring'
        drawFrameOval(window, col, rect, cur.lineWidth);

    case 'bullseye'
        % Ring plus a small solid centre: easier to localise on busy images
        % than a bare ring, still leaves most of the fixated region visible.
        drawFrameOval(window, col, rect, cur.lineWidth);
        cr = max(2, r * 0.22);
        Screen('FillOval', window, col, [x - cr, y - cr, x + cr, y + cr]);

    case 'crosshair'
        % Gapped crosshair: the arms stop short of the centre, so the exact
        % fixated pixel is never covered.
        gap = r * 0.35;
        xy  = [ -r -gap  gap  r    0     0     0    0 ; ...
                 0   0    0   0   -r   -gap   gap   r ];
        Screen('DrawLines', window, xy, cur.lineWidth, col, [x y], 1);

    otherwise
        error('drawGazeCursor:style', 'Unknown cursor style ''%s''.', cur.style);
end
end

% -------------------------------------------------------------------------
function drawFrameOval(window, col, rect, penWidth)
%DRAWFRAMEOVAL  FrameOval, but survives drivers that cap the pen width.
%
%   Some OpenGL implementations silently clamp FrameOval's pen width and a few
%   error outright on anything above 1. Falling back to nested single-pixel
%   ovals keeps the cursor the same weight on every machine. It draws only
%   inside the ring, so nothing underneath the stimulus is touched.

penWidth = max(1, round(penWidth));

try
    Screen('FrameOval', window, col, rect, penWidth, penWidth);
catch
    for k = 0:(penWidth - 1)
        r = rect + [k k -k -k];
        if r(3) - r(1) < 2 || r(4) - r(2) < 2
            break
        end
        Screen('FrameOval', window, col, r, 1, 1);
    end
end
end
