function makeSampleStimuli(destFolder)
%MAKESAMPLESTIMULI  Generate a few synthetic images to test the viewer with.
%
%   makeSampleStimuli()             writes into ../stimuli
%   makeSampleStimuli(destFolder)   writes somewhere else
%
%   These are throwaway test patterns, not stimuli - delete them and paste your
%   own pictures in whenever you like. They exist so there is something to run
%   the viewer against before you have a stimulus set, and each one checks a
%   different thing:
%
%     01_accuracy_grid   numbered targets. Look at a number and see whether the
%                        ring lands inside it. This is the one that tells you
%                        whether calibration actually took.
%     02_corner_targets  targets at the edges and corners, where calibration is
%                        weakest. If the centre reads true and these do not, the
%                        calibrated area is smaller than the picture.
%     03_wide_panorama   very wide, so it letterboxes top and bottom.
%     04_tall_portrait   very tall, so it letterboxes left and right.
%     05_scene           scattered objects with nothing to read, for just
%                        looking around and watching the trail.

if nargin < 1 || isempty(destFolder)
    destFolder = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'stimuli');
end
if ~isfolder(destFolder)
    mkdir(destFolder);
end

fprintf('Writing sample stimuli to %s\n', destFolder);

writeAccuracyGrid(fullfile(destFolder, '01_accuracy_grid.png'), 1920, 1080);
writeCornerTargets(fullfile(destFolder, '02_corner_targets.png'), 1920, 1080);
writePanorama(     fullfile(destFolder, '03_wide_panorama.png'), 2560,  720);
writePortrait(     fullfile(destFolder, '04_tall_portrait.png'),  720, 1280);
writeScene(        fullfile(destFolder, '05_scene.png'),         1600, 1000);

fprintf('Done. Run runGazeCursor.m to view them.\n');
end

% =========================================================================
function fig = newCanvas(W, H, bg)
%NEWCANVAS  An invisible figure that renders to exactly W x H pixels.
%
%   Pixel size is pinned through PaperPosition at 96 DPI rather than left to
%   exportgraphics, whose output size depends on the axes' size in points and
%   is fiddly to make land on an exact number.

fig = figure('Visible', 'off', 'Units', 'pixels', ...
             'Position', [100 100 W H], 'Color', bg, ...
             'PaperUnits', 'inches', 'PaperPosition', [0 0 W/96 H/96]);
ax = axes(fig, 'Units', 'normalized', 'Position', [0 0 1 1]);
hold(ax, 'on');
axis(ax, [0 W 0 H]);
set(ax, 'YDir', 'reverse', 'Color', bg, 'XTick', [], 'YTick', []);
axis(ax, 'off');
end

function saveCanvas(fig, path)
print(fig, path, '-dpng', '-r96');
close(fig);

[~, stem, ext] = fileparts(path);
info = imfinfo(path);
fprintf('  %-26s %4d x %4d\n', [stem ext], info.Width, info.Height);
end

function drawTarget(x, y, r, col, label)
%DRAWTARGET  A ring with a centre dot and crosshair arms, optionally labelled.
th = linspace(0, 2*pi, 200);
plot(x + r*cos(th), y + r*sin(th), '-', 'Color', col, 'LineWidth', 3);
plot([x-r*1.6 x-r*0.45], [y y], '-', 'Color', col, 'LineWidth', 2);
plot([x+r*0.45 x+r*1.6], [y y], '-', 'Color', col, 'LineWidth', 2);
plot([x x], [y-r*1.6 y-r*0.45], '-', 'Color', col, 'LineWidth', 2);
plot([x x], [y+r*0.45 y+r*1.6], '-', 'Color', col, 'LineWidth', 2);
plot(x, y, '.', 'Color', col, 'MarkerSize', 14);
if nargin >= 5 && ~isempty(label)
    text(x, y - r*2.4, label, 'Color', col, 'FontSize', 22, 'FontWeight', 'bold', ...
         'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle');
end
end

% =========================================================================
function writeAccuracyGrid(path, W, H)
fig = newCanvas(W, H, [0.12 0.12 0.14]);

cols = 5; rows = 3;
mx = W * 0.12; my = H * 0.20;
xs = linspace(mx, W - mx, cols);
ys = linspace(my, H - my * 0.7, rows);

n = 0;
for r = 1:rows
    for c = 1:cols
        n = n + 1;
        drawTarget(xs(c), ys(r), 26, [0.95 0.95 0.95], sprintf('%d', n));
    end
end

text(W/2, H*0.07, 'Look at each number in turn', ...
     'Color', [0.65 0.85 1], 'FontSize', 34, 'FontWeight', 'bold', ...
     'HorizontalAlignment', 'center');
text(W/2, H*0.115, 'the ring should land inside the target you are looking at', ...
     'Color', [0.55 0.6 0.7], 'FontSize', 22, 'HorizontalAlignment', 'center');

saveCanvas(fig, path);
end

% =========================================================================
function writeCornerTargets(path, W, H)
fig = newCanvas(W, H, [0.12 0.12 0.14]);

m = 90;
pts = [m m; W/2 m; W-m m; m H/2; W/2 H/2; W-m H/2; m H-m; W/2 H-m; W-m H-m];
names = {'TL','T','TR','L','C','R','BL','B','BR'};

for k = 1:size(pts, 1)
    isEdge = ~strcmp(names{k}, 'C');
    col = [0.95 0.95 0.95];
    if isEdge
        col = [1 0.75 0.3];     % the periphery, where calibration degrades first
    end
    drawTarget(pts(k,1), pts(k,2), 34, col, names{k});
end

text(W/2, H*0.30, 'Edge and corner accuracy', ...
     'Color', [0.65 0.85 1], 'FontSize', 32, 'FontWeight', 'bold', ...
     'HorizontalAlignment', 'center');
text(W/2, H*0.345, 'centre fine but edges off? lower calibrationProportion and recalibrate', ...
     'Color', [0.55 0.6 0.7], 'FontSize', 20, 'HorizontalAlignment', 'center');

saveCanvas(fig, path);
end

% =========================================================================
function writePanorama(path, W, H)
% A synthetic skyline: a few distinct things to look along, and extreme enough
% in aspect ratio that the letterboxing is obvious.
[~, Y] = meshgrid(linspace(0, 1, W), linspace(0, 1, H));
sky = cat(3, 0.15 + 0.45*Y, 0.25 + 0.45*Y, 0.55 + 0.35*Y);
img = uint8(255 * sky);

fig = newCanvas(W, H, [0 0 0]);
image([0 W], [0 H], img);

rng(7);
for k = 1:22
    bw = 40 + rand*90;
    bx = (k-1) * (W/22) + rand*30;
    bh = 120 + rand*300;
    shade = 0.10 + rand*0.12;
    rectangle('Position', [bx, H-bh, bw, bh], ...
              'FaceColor', [shade shade shade+0.04], 'EdgeColor', 'none');
    for wy = (H-bh+25):45:(H-30)
        for wx = (bx+12):32:(bx+bw-18)
            if rand > 0.45
                rectangle('Position', [wx, wy, 12, 18], ...
                          'FaceColor', [1 0.85 0.45], 'EdgeColor', 'none');
            end
        end
    end
end
plot(W*0.14, H*0.24, '.', 'Color', [1 0.95 0.75], 'MarkerSize', 90);

saveCanvas(fig, path);
end

% =========================================================================
function writePortrait(path, W, H)
[~, Y] = meshgrid(linspace(0, 1, W), linspace(0, 1, H));
img = uint8(255 * cat(3, 0.20 + 0.30*Y, 0.16 + 0.34*Y, 0.24 + 0.30*Y));

fig = newCanvas(W, H, [0 0 0]);
image([0 W], [0 H], img);

% A stack of bands, so gaze has a clear vertical sequence to walk down
cols = [0.92 0.35 0.35; 0.95 0.65 0.25; 0.95 0.90 0.35;
        0.40 0.85 0.45; 0.35 0.70 0.95; 0.65 0.45 0.92];
bandH = H / (size(cols,1) + 2);
for k = 1:size(cols,1)
    y = bandH * (k + 0.5);
    rectangle('Position', [W*0.15, y, W*0.70, bandH*0.62], ...
              'FaceColor', cols(k,:), 'EdgeColor', 'none', 'Curvature', 0.25);
    drawTarget(W*0.5, y + bandH*0.31, 18, [0.1 0.1 0.1], '');
end

saveCanvas(fig, path);
end

% =========================================================================
function writeScene(path, W, H)
% Nothing to read, just objects scattered around - the one to free-view while
% watching the trail.
fig = newCanvas(W, H, [0.97 0.96 0.93]);

rng(42);
palette = [0.91 0.30 0.32; 0.24 0.60 0.86; 0.95 0.72 0.20;
           0.30 0.72 0.48; 0.62 0.38 0.82; 0.20 0.72 0.72];

for k = 1:26
    c = palette(randi(size(palette,1)), :);
    x = 90 + rand*(W-180);
    y = 90 + rand*(H-180);
    s = 40 + rand*110;
    switch randi(3)
        case 1
            rectangle('Position', [x-s/2, y-s/2, s, s], 'Curvature', 1, ...
                      'FaceColor', c, 'EdgeColor', 'none');
        case 2
            rectangle('Position', [x-s/2, y-s/2, s, s*0.7], 'Curvature', 0.2, ...
                      'FaceColor', c, 'EdgeColor', 'none');
        case 3
            patch([x-s/2 x+s/2 x], [y+s/2 y+s/2 y-s/2], c, 'EdgeColor', 'none');
    end
end

saveCanvas(fig, path);
end
