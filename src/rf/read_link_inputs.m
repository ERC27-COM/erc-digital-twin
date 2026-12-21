function inputs = read_link_inputs(path)
%READ_LINK_INPUTS Read the link budget input file.
%   inputs = READ_LINK_INPUTS(path) reads the JSON file with the link budget
%   inputs and returns them as the struct that link_budget expects.
%
%   Input:
%     path    path of the JSON file, such as config/link_inputs.json (text).
%             The file must exist.
%   Output:
%     inputs  struct with a group for each part of the link (link, station,
%             rover, lora and the jobs), each holding inputs with the
%             fields value, unit, label and source, and why for an assumed
%             input. The unit of each value is given by the unit field of
%             its input.
%
%   The file is not checked here: link_budget rejects inputs that are
%   incomplete.

% path must be one text and an existing file, so that a typo in the name
% gives a clear error before anything is read.
arguments
    path (1,1) string {mustBeFile}
end

% Read the whole file as text and turn the JSON into a struct. Each JSON
% object becomes a struct, so inputs.link.ground_distance_m.value works.
inputs = jsondecode(fileread(path));
end
