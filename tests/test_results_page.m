function tests = test_results_page
tests = functiontests(localfunctions);
end

function testPageStartsWithCalculatedNotTested(testCase)
page = results_page(link_budget(make_link_inputs()));

lines = splitlines(page);

verifyEqual(testCase, lines(1), "Calculated, not yet tested outdoors");
end
