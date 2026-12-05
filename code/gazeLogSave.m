function files = gazeLogSave(log, stimList, destDir, sessionId, meta)
%GAZELOGSAVE  Write the per-frame record to CSV and MAT.
%
%   files = gazeLogSave(log, stimList, destDir, sessionId, meta)
%
%   The CSV is the one to open first - it carries the stimulus name on every
%   row, so it needs nothing else to be readable. The MAT keeps the same table
%   plus meta (screen geometry, options, tracker settings), which is what you
%   need to reproduce or reinterpret the coordinates later.
%
%   Trailing preallocated rows are trimmed here, so neither file ever contains
%   the zero-padding.

if nargin < 5
    meta = struct();
end

if ~isfolder(destDir)
    mkdir(destDir);
end

n = log.n;
if n == 0
    warning('gazeLogSave:empty', 'No gaze frames recorded - nothing written.');
    files = {};
    return
end

idx = (1:n)';

names = cell(n, 1);
types = cell(n, 1);
for k = 1:n
    s = stimList(log.stim(idx(k)));
    names{k} = s.name;
    types{k} = s.type;
end

T = table(log.stim(idx), names, types, log.frame(idx), log.t(idx), ...
          log.rawX(idx), log.rawY(idx), log.x(idx), log.y(idx), log.valid(idx), ...
          log.u(idx), log.v(idx), log.px(idx), log.py(idx), ...
    'VariableNames', {'stimIndex','stimName','stimType','frame','tSec', ...
                      'gazeXraw','gazeYraw','gazeXsmooth','gazeYsmooth','valid', ...
                      'imgU','imgV','imgPxX','imgPxY'});

csvPath = fullfile(destDir, sprintf('%s_gaze.csv', sessionId));
matPath = fullfile(destDir, sprintf('%s_gaze.mat', sessionId));

writetable(T, csvPath);

gaze = T;
stimuli = stimList;
save(matPath, 'gaze', 'stimuli', 'meta', '-v7.3');

fprintf('Gaze log: %s\n', csvPath);
fprintf('Gaze log: %s\n', matPath);

files = {csvPath, matPath};
end
