function stim = loadStimulusList(folder, opts)
%LOADSTIMULUSLIST  Everything presentable sitting in the stimuli folder.
%
%   stim = loadStimulusList(folder, opts)
%
%   Returns a struct array with .path, .name, .type ('image' or 'video').
%   This is the whole "just paste files in a folder" contract: no manifest, no
%   naming scheme, no code to edit. Drop files in, they get shown, in sorted
%   name order - so a 01_, 02_, 03_ prefix is all you need to fix the order.
%
%   opts fields (all optional):
%       .shuffle       true randomises the order
%       .includeVideo  false skips video files entirely
%       .recursive     true also searches subfolders
%
%   Subfolders are ignored unless .recursive, so you can keep a "not this run"
%   folder inside stimuli/ without renaming anything.

if nargin < 2
    opts = struct();
end
shuffle      = getOpt(opts, 'shuffle',      false);
includeVideo = getOpt(opts, 'includeVideo', true);
recursive    = getOpt(opts, 'recursive',    false);

imageExt = {'.png', '.jpg', '.jpeg', '.bmp', '.tif', '.tiff', '.gif'};
videoExt = {'.mp4', '.mov', '.avi', '.mkv', '.m4v', '.webm', '.mpg', '.mpeg', '.wmv'};

if ~isfolder(folder)
    error('loadStimulusList:noFolder', ...
          ['Stimulus folder not found:\n  %s\n' ...
           'Create it and paste your images/videos in.'], folder);
end

if recursive
    files = dir(fullfile(folder, '**', '*'));
else
    files = dir(fullfile(folder, '*'));
end
files = files(~[files.isdir]);

stim = struct('path', {}, 'name', {}, 'type', {});

for k = 1:numel(files)
    [~, base, ext] = fileparts(files(k).name);
    ext = lower(ext);

    % Skip the folder's own README and anything hidden or macOS-junk. Without
    % this, pasting files in from a Mac reliably adds ._name resource forks that
    % imread chokes on halfway through a session.
    if startsWith(files(k).name, '.') || strcmpi(files(k).name, 'README.md')
        continue
    end

    if any(strcmp(ext, imageExt))
        type = 'image';
    elseif any(strcmp(ext, videoExt))
        if ~includeVideo
            continue
        end
        type = 'video';
    else
        continue
    end

    stim(end+1) = struct('path', fullfile(files(k).folder, files(k).name), ...
                         'name', base, ...
                         'type', type); %#ok<AGROW>
end

if isempty(stim)
    error('loadStimulusList:empty', ...
          ['No images or videos found in:\n  %s\n\n' ...
           'Paste some in and run again. Recognised:\n' ...
           '  images  %s\n  videos  %s'], ...
          folder, strjoin(imageExt, ' '), strjoin(videoExt, ' '));
end

% Sorted by filename, so numeric prefixes control the order
[~, order] = sort(lower({stim.name}));
stim = stim(order);

if shuffle
    stim = stim(randperm(numel(stim)));
end

fprintf('Found %d stimuli (%d image, %d video) in %s\n', ...
        numel(stim), sum(strcmp({stim.type}, 'image')), ...
        sum(strcmp({stim.type}, 'video')), folder);
end

% -------------------------------------------------------------------------
function v = getOpt(opts, name, default)
if isfield(opts, name) && ~isempty(opts.(name))
    v = opts.(name);
else
    v = default;
end
end
