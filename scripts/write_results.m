% WRITE_RESULTS Write RESULTS.md from config/link_inputs.json.
%   Run this script after changing a number in the input file. It reads
%   the inputs, calculates the link budget and saves the page at the root
%   of the repository. tests/test_results_file.m fails if the saved page
%   does not match the calculation.

% Find the root of the repository: this file is in scripts/, so go up one
% folder from it. That way the script works from any current folder.
root = fileparts(fileparts(mfilename("fullpath")));
% Read the input numbers, calculate the link budget from them and write
% the results page as text. Nothing is saved yet.
inputs = read_link_inputs(fullfile(root, "config", "link_inputs.json"));
page = results_page(link_budget(inputs));

% Open RESULTS.md for writing as UTF-8 text, replacing the old page. The
% cleanup object closes the file when it is deleted. In a script that
% happens when the workspace is cleared, not when the script ends, so the
% file stays open until then.
fid = fopen(fullfile(root, "RESULTS.md"), "w", "n", "UTF-8");
cleanup = onCleanup(@() fclose(fid));
% Save the page. char turns the string into characters for fwrite.
fwrite(fid, char(page), "char");
