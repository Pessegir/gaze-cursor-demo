function drawViewerOverlay(win, state, stimIdx, nStim, stim, tNow, maxDur, cfg)
%DRAWVIEWEROVERLAY  Operator information drawn over the stimulus.
%
%   Two separate things, deliberately toggled separately:
%
%   The HUD (H key, off by default) is for you: which stimulus, elapsed time,
%   sample counts. It is off by default because it is drawn on the SAME screen
%   the participant is looking at, and a text block in the corner is a stimulus
%   in its own right - it attracts fixations and it would land in your data.
%   Turn it on while setting up, off before the participant sits down.
%
%   The signal warning (always on unless disabled in cfg) is different: it only
%   appears when tracking has actually been lost, which is a moment when the
%   session is already not collecting usable data, and knowing about it while
%   it is happening is worth far more than a clean screen.

white = WhiteIndex(win.ptr);

%% Signal warning
if cfg.showSignalWarning && strcmp(state.src.mode, 'eyelink') && ~state.src.present
    msg = 'NO EYE SIGNAL';
    Screen('TextSize', win.ptr, 30);
    bounds = Screen('TextBounds', win.ptr, msg);
    x = win.xCenter - bounds(3) / 2;
    y = 24;

    Screen('FillRect', win.ptr, [0.75 0 0 0.85], ...
           [x - 18, y - 8, x + bounds(3) + 18, y + bounds(4) + 10]);
    Screen('DrawText', win.ptr, msg, x, y, white);
end

%% HUD
if ~state.showHud
    return
end

if isinf(maxDur)
    timeStr = sprintf('%5.1f s', tNow);
else
    timeStr = sprintf('%5.1f / %.1f s', tNow, maxDur);
end

total = state.src.nSamples + state.src.nMissing;
if total > 0
    trackPct = 100 * state.src.nSamples / total;
else
    trackPct = NaN;
end

lines = { sprintf('%d/%d   %s   [%s]', stimIdx, nStim, stim.name, stim.type), ...
          sprintf('%s   source: %s   tracked: %.0f%%', timeStr, state.src.mode, trackPct), ...
          sprintf('gaze: %6.0f, %6.0f', state.src.x, state.src.y), ...
          'SPACE next  <- prev  ESC quit  C calib  D drift  G cursor  T trail  H hud' };

Screen('TextSize', win.ptr, 18);

% Measure LINE BY LINE. Screen('TextBounds') does not interpret newlines - hand
% it a multi-line string and it reports the height of about one line, which
% sizes the plate to cover the top of the block and leaves the rest of the text
% sitting unreadable on the bare image.
vSpacing = 1.25;
padding  = 10;
originX  = 20;
originY  = 26;

textW = 0;
for k = 1:numel(lines)
    b = Screen('TextBounds', win.ptr, lines{k});
    textW = max(textW, b(3) - b(1));
end

% Line pitch from a glyph with both an ascender and a descender, which is what
% DrawFormattedText itself uses to step between lines.
ref    = Screen('TextBounds', win.ptr, 'Ag');
lineH  = (ref(4) - ref(2)) * vSpacing;
textH  = numel(lines) * lineH;

% A translucent plate behind the text, so it stays readable over a bright
% photo without being opaque enough to hide much of one.
Screen('FillRect', win.ptr, [0 0 0 0.55], ...
       [originX - padding, originY - padding, ...
        originX + textW + padding, originY + textH + padding]);

DrawFormattedText(win.ptr, strjoin(lines, '\n'), originX, originY, white, [], [], [], vSpacing);

Screen('TextSize', win.ptr, 28);   % restore the size showMessage expects
end
