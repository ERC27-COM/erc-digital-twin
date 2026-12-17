function page = results_page(results)
%RESULTS_PAGE Text of the link budget results page.
%   page = RESULTS_PAGE(results) returns the Markdown text of RESULTS.md as
%   a string, written from the results of link_budget. It calculates
%   nothing and does not save: scripts/write_results.m saves it.
%
%   results is the struct returned by link_budget. Numbers on the page are
%   in the units named in the text (dB, dBm, dBi, m, Hz).

arguments
    results (1,1) struct
end

lines = "Calculated, not yet tested outdoors";
page = join(lines, newline) + newline;
end
