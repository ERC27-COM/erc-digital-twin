function tests = test_results_file
tests = functiontests(localfunctions);
end

function testResultsPageInRepoMatchesTheCalculation(testCase)
% RESULTS.md must be exactly what scripts/write_results.m writes from
% config/link_inputs.json. The plot is not compared.
root = fileparts(fileparts(mfilename("fullpath")));
inputs = read_link_inputs(fullfile(root, "config", "link_inputs.json"));
expected = results_page(link_budget(inputs));

actual = string(fileread(fullfile(root, "RESULTS.md")));

verifyEqual(testCase, actual, expected);
end

function testReadmeLinksToTheResultsPage(testCase)
root = fileparts(fileparts(mfilename("fullpath")));

readme = string(fileread(fullfile(root, "README.md")));

verifySubstring(testCase, readme, "](RESULTS.md)");
end
