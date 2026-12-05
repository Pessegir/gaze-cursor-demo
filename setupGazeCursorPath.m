function projectRoot = setupGazeCursorPath()
%SETUPGAZECURSORPATH  Put this demo's code folders on the MATLAB path.
%
%   projectRoot = setupGazeCursorPath() adds code/ and code/eyelink/ to the
%   path and returns the absolute path of this project's root.
%
%   Named differently from exp_2_eyeTracking's setupPath on purpose. That tree
%   removes sibling experiment folders from the path when it starts, precisely
%   because two trees sharing a filename means whichever was added last wins.
%   A unique name here means the two projects can never shadow each other.

projectRoot = fileparts(mfilename('fullpath'));

candidates = { projectRoot, ...
               fullfile(projectRoot, 'code'), ...
               fullfile(projectRoot, 'code', 'eyelink') };

addpath(candidates{cellfun(@isfolder, candidates)});
end
