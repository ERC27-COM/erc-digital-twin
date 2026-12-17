function tests = test_results_page
tests = functiontests(localfunctions);
end

function testPageStartsWithCalculatedNotTested(testCase)
page = results_page(link_budget(make_link_inputs()));

lines = splitlines(page);

verifyEqual(testCase, lines(1), "Calculated, not yet tested outdoors");
end

function testAnswerStatesYesAndNamesTheAssumedNumbers(testCase)
inputs = make_link_inputs();
page = results_page(link_budget(inputs));

answer = answer_section(page);

verifySubstring(testCase, answer, "Driving commands to the rover: yes");
for group = string(fieldnames(inputs))'
    for name = string(fieldnames(inputs.(group)))'
        if inputs.(group).(name).label == "assumed"
            verifySubstring(testCase, answer, group + "." + name);
        else
            verifyFalse(testCase, contains(answer, group + "." + name));
        end
    end
end
end

function testAnswerStatesNoWithTheReason(testCase)
inputs = make_link_inputs();
inputs.rover.sensitivity_dbm.value = -50;
results = link_budget(inputs);

answer = answer_section(results_page(results));

verifySubstring(testCase, answer, "Driving commands to the rover: no");
verifySubstring(testCase, answer, results.driving.reason);
end

function answer = answer_section(page)
% Text between the first line and the first heading.
lines = splitlines(page);
first_heading = find(startsWith(lines, "#"), 1);
answer = join(lines(2:first_heading - 1), newline);
end

function testAnswerSaysHeltecV3IsAnExample(testCase)
page = results_page(link_budget(make_link_inputs()));

answer = answer_section(page);

verifySubstring(testCase, answer, "The Heltec WiFi LoRa 32 V3 is an example board, not the final choice.");
end
