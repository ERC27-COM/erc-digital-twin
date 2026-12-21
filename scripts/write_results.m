% WRITE_RESULTS Write RESULTS.md from config/link_inputs.json.
%   Run this script after changing a number in the input file. It reads
%   the inputs, calculates the link budget and saves the page at the root
%   of the repository. tests/test_results_file.m fails if the saved page
%   does not match the calculation.

% Go up one folder from scripts/, so that the script works from any current
% folder.
root = fileparts(fileparts(mfilename("fullpath")));
inputs = read_link_inputs(fullfile(root, "config", "link_inputs.json"));
page = results_page(link_budget(inputs));

fid = fopen(fullfile(root, "RESULTS.md"), "w", "n", "UTF-8");
cleanup = onCleanup(@() fclose(fid));
fwrite(fid, char(page), "char");
