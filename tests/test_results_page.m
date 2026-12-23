function tests = test_results_page
tests = functiontests(localfunctions);
end

function testPageStartsWithCalculatedNotTested(testCase)
page = results_page(link_budget(make_link_inputs()));

lines = splitlines(page);

verifyEqual(testCase, lines(1), "Calculated, not yet tested outdoors");
end

function testAnswerStatesYesAndListsNoInputByItsFileName(testCase)
% The long list of "group.name = value" is gone from the top; the table of
% assumed numbers further down holds every input with that name.
inputs = make_link_inputs();
page = results_page(link_budget(inputs));

answer = answer_section(page);

verifySubstring(testCase, answer, "**Yes: all required jobs work at 100 m along the ground.**");
for group = string(fieldnames(inputs))'
    for name = string(fieldnames(inputs.(group)))'
        verifyFalse(testCase, contains(answer, group + "." + name));
    end
end
end

function testAnswerStatesNoWithTheReason(testCase)
inputs = make_link_inputs();
inputs.rover.sensitivity_dbm.value = -50;
results = link_budget(inputs);

answer = answer_section(results_page(results));

verifySubstring(testCase, answer, "**No: at 100 m along the ground, these required jobs do not work: driving and stop.**");
verifySubstring(testCase, answer, results.driving.reason);
end

function testJobTableHasOneRowPerJobWithDirectionAndAnswer(testCase)
% The five jobs of spec #12, in its order. Driving and stop go from the
% station to the rover; the rest go from the rover to the station. At the
% base inputs the three required jobs get a yes and the photo and the
% video a no (hand calculations in test_link_budget). The photo is "not
% known yet" as a requirement and the video is "no, for comparison".
page = results_page(link_budget(make_link_inputs()));
lines = splitlines(page);

expected_starts = [
    "| Driving and stop | station to rover | yes | yes |"
    "| Status | rover to station | yes | yes |"
    "| Science numbers | rover to station | yes | yes |"
    "| Science photo | rover to station | not known yet | no |"
    "| Video | rover to station | no, for comparison | no |"];
positions = zeros(size(expected_starts));
for k = 1:numel(expected_starts)
    row = find(startsWith(lines, expected_starts(k)));
    verifyNumElements(testCase, row, 1, expected_starts(k));
    positions(k) = row;
end
verifyTrue(testCase, issorted(positions));
verifyTrue(testCase, startsWith(lines(positions(1) - 2), "| Job | Direction | Required | Works |"));
end

function testJobTableShowsTheMarginOfEachDirection(testCase)
% Next to each yes or no: the margin in the direction of the job. A rover
% transmit power of 15 dBm and a station sensitivity of -110 dBm give the
% rover's jobs a margin of 52.8 dB (hand calculation in test_link_budget,
% testStatusMarginUsesTheRoverTransmitterAndTheStationReceiver) while
% driving keeps 70.8 dB. The duty cycle after the margin is tested in
% testJobTableShowsTheDutyCycleOfEachJobOnItsOwn.
inputs = make_link_inputs();
inputs.rover.tx_power_dbm.value = 15;
inputs.station.sensitivity_dbm.value = -110;
lines = splitlines(results_page(link_budget(inputs)));

expected_starts = [
    "| Driving and stop | station to rover | yes | yes | 70.8 dB |"
    "| Status | rover to station | yes | yes | 52.8 dB |"
    "| Science numbers | rover to station | yes | yes | 52.8 dB |"
    "| Science photo | rover to station | not known yet | no | 52.8 dB |"
    "| Video | rover to station | no, for comparison | no | 52.8 dB |"];
for k = 1:numel(expected_starts)
    verifyNumElements(testCase, find(startsWith(lines, expected_starts(k))), 1, expected_starts(k));
end
end

function testJobTableShowsTheDutyCycleOfEachJobOnItsOwn(testCase)
% The duty cycle column gives the share of time that one job uses on its
% own; the totals of each end stay in the text below the table
% (testPageShowsTheTotalDutyCycleForEachEnd). Hand calculations at the base
% inputs, sending times from testSendingTimeMatchesTheLoraFormula in
% test_link_budget, shown to one decimal:
%   driving         2 * 0.041216 s = 8.2432%                -> 8.2%
%   status          0.2 * 0.097536 s = 1.95072%             -> 2.0%
%   science numbers 5 * 0.317696 s / 60 s = 2.64747%        -> 2.6%
%   science photo   500 * 0.317696 s / 60 s = 264.7467%     -> 264.7%
%   video           3125 per second * 0.317696 s = 99280%   -> 99280.0%
lines = splitlines(results_page(link_budget(make_link_inputs())));

expected_starts = [
    "| Driving and stop | station to rover | yes | yes | 70.8 dB | 8.2% |"
    "| Status | rover to station | yes | yes | 70.8 dB | 2.0% |"
    "| Science numbers | rover to station | yes | yes | 70.8 dB | 2.6% |"
    "| Science photo | rover to station | not known yet | no | 70.8 dB | 264.7% |"
    "| Video | rover to station | no, for comparison | no | 70.8 dB | 99280.0% |"];
for k = 1:numel(expected_starts)
    verifyNumElements(testCase, find(startsWith(lines, expected_starts(k))), 1, expected_starts(k));
end
end

function testJobTableGivesTheReasonForANoAndLeavesAYesEmpty(testCase)
% Status once a second and the science numbers use 12.4% together (hand
% calculation in test_link_budget, testStatusAndScienceNumbersFitAloneButNotTogether),
% so both rover jobs get a no with that reason, in the last column. Driving
% stays a yes and its reason cell is empty.
inputs = make_link_inputs();
inputs.status.messages_per_s.value = 1;
results = link_budget(inputs);
lines = splitlines(results_page(results));

for job = ["Status" "Science numbers"]
    row = lines(startsWith(lines, "| " + job + " |"));
    field = replace(lower(job), " ", "_");
    verifyTrue(testCase, endsWith(row, " | " + results.(field).reason + " |"), job);
    verifySubstring(testCase, row, "Duty cycle 12.40%");
end
driving_row = lines(startsWith(lines, "| Driving and stop |"));
verifyTrue(testCase, endsWith(driving_row, "| 8.2% |  |"));
end

function testTopAnswerIsOneBoldLineForAllRequiredJobs(testCase)
% After the first line comes the answer as one bold line, then the job
% table. It covers the three required jobs (driving, status, science
% numbers) and names the ones that fail. At the base inputs the photo and
% the video get a no and the answer is still a yes. A station sensitivity
% of -50 dBm breaks the margin of the rover's jobs only (hand calculation
% in test_link_budget, testRoverJobsGetNoForAWeakSignalFromTheRover).
yes_lines = splitlines(results_page(link_budget(make_link_inputs())));
inputs = make_link_inputs();
inputs.station.sensitivity_dbm.value = -50;
no_lines = splitlines(results_page(link_budget(inputs)));

verifyEqual(testCase, yes_lines(4), "");
verifyEqual(testCase, yes_lines(5), "**Yes: all required jobs work at 100 m along the ground.**");
verifyEqual(testCase, yes_lines(6), "");
verifyTrue(testCase, startsWith(yes_lines(7), "| Job |"));
verifyEqual(testCase, no_lines(5), ...
    "**No: at 100 m along the ground, these required jobs do not work: status, science numbers.**");
end

function testPageShowsTheTotalDutyCycleForEachEnd(testCase)
% The law limits each transmitter on its own, so the page gives one total
% for the station and one for the rover (hand calculations in
% test_link_budget, testDutyCycleTotalOfEachEnd): 8.2432% and 4.59819%,
% shown to one decimal. With one status message a second the rover uses
% 12.40107%, shown as 12.4%, over the 10% duty cycle limit, and the station total
% does not change.
base_answer = answer_section(results_page(link_budget(make_link_inputs())));
inputs = make_link_inputs();
inputs.status.messages_per_s.value = 1;
busy_answer = answer_section(results_page(link_budget(inputs)));

verifySubstring(testCase, base_answer, ...
    "Duty cycle of the required jobs sent from the station: 8.2%; from the rover: 4.6%; at most 10% is allowed for each end.");
verifySubstring(testCase, busy_answer, ...
    "Duty cycle of the required jobs sent from the station: 8.2%; from the rover: 12.4%; at most 10% is allowed for each end.");
end

function testAnswerNamesOnlyTheBiggestGuessesInPlainWords(testCase)
% The top names the biggest assumed numbers only: distance, required
% margin, driving message size and driving message rate (issue #17, and
% the comment on spec #12). It points to the table of assumed numbers for
% the rest. The values come from the inputs, so a changed input changes the
% sentence, and a rate of 1 reads "1 message per second".
inputs = make_link_inputs();
inputs.link.ground_distance_m.value = 150;
inputs.link.required_margin_db.value = 25;
inputs.driving.message_bytes.value = 12;
inputs.driving.messages_per_s.value = 1.5;
answer = answer_section(results_page(link_budget(inputs)));
inputs.driving.messages_per_s.value = 1;
slow_answer = answer_section(results_page(link_budget(inputs)));

verifySubstring(testCase, answer, ...
    "The answer depends most on these assumed numbers: the distance of 150 m, the required margin of 25 dB, the driving message size of 12 bytes and the driving message rate of 1.5 messages per second. The table of assumed numbers below lists all of them.");
verifySubstring(testCase, slow_answer, "the driving message rate of 1 message per second.");
verifyFalse(testCase, contains(answer, "frequency"));
verifyFalse(testCase, contains(answer, "cable"));
end

function testPageShowsEachLossOfTheRoverToStationDirectionOnItsOwnLine(testCase)
% The jobs the rover sends have their own table, in the order the signal
% travels. Rover transmit power 15 +/- 1 dBm (weak board 14 dBm), rover antenna
% gain 4 dBi and cable 2 dB, station antenna gain 7 dBi and cable 3 dB,
% station sensitivity -110 dBm. By hand, as in test_link_budget
% (path 100.005 m, ITU-R P.525-5, Lbf = 71.19 dB):
%   received = 14 + 4 - 2 - 71.19 + 7 - 3 = -51.19 dBm
%   margin = -51.19 - (-110) = 58.81 dB
% All shown to one decimal: 71.2, -51.2 and 58.8.
inputs = make_link_inputs();
inputs.rover.tx_power_dbm.value = 15;
inputs.rover.antenna_gain_dbi.value = 4;
inputs.rover.cable_loss_db.value = 2;
inputs.station.antenna_gain_dbi.value = 7;
inputs.station.cable_loss_db.value = 3;
inputs.station.sensitivity_dbm.value = -110;
lines = splitlines(results_page(link_budget(inputs)));

heading = find(lines == "## Jobs from the rover, rover to station");
verifyNumElements(testCase, heading, 1);
next_heading = find(startsWith(lines(heading + 1:end), "#"), 1) + heading;
section = lines(heading:next_heading - 1);
expected_rows = [
    "| Transmit power, rover (weak board) | 14.0 | dBm |"
    "| Antenna gain, rover | 4.0 | dBi |"
    "| Cable loss, rover | 2.0 | dB |"
    "| Free-space path loss | 71.2 | dB |"
    "| Antenna gain, station | 7.0 | dBi |"
    "| Cable loss, station | 3.0 | dB |"
    "| Received power | -51.2 | dBm |"
    "| Receiver sensitivity, station | -110.0 | dBm |"
    "| Margin | 58.8 | dB |"];
for row = expected_rows'
    verifyTrue(testCase, any(section == row), row);
end
end

function testLeftOutDoesNotListTheBuiltJobsAsMissing(testCase)
% The status, science, photo and video jobs, the total for each end and
% the check that one message fits between two driving messages are on the
% page now, so the "Left out" section must not promise them later, and its
% question covers all required jobs and not only driving.
page = results_page(link_budget(make_link_inputs()));
lines = splitlines(page);
left_out = join(lines(find(lines == "## Left out"):end), newline);

verifySubstring(testCase, left_out, "do the required jobs (driving and stop, status and science numbers) work");
for built = ["status, science, photo and video" "total for each end" ...
        "one message fits between two driving messages"]
    verifyFalse(testCase, contains(left_out, built), built);
end
end

function testEachDirectionShowsHowCloseItsEndIsToTheTeamPowerLimit(testCase)
% A strong station board set to 26 dBm would have 26 + 1 - 1 + 2 = 28 dBm
% EIRP, so it is lowered to the team power limit of 29.15 - 2 = 27.15 dBm
% EIRP and has no room left. A strong rover board set to 21 dBm has
% 21 + 1 - 1 + 0 = 21 dBm EIRP: 6.15 dB of room left. Two
% decimals, so that 29.15 and 27.15 are not rounded away.
inputs = make_link_inputs();
inputs.station.tx_power_dbm.value = 26;
lines = splitlines(results_page(link_budget(inputs)));

headings = ["## Driving commands, station to rover" "## Jobs from the rover, rover to station"];
radiated = ["27.15" "21.00"];
room = ["0.00" "6.15"];
for k = 1:2
    heading = find(lines == headings(k));
    next_heading = find(startsWith(lines(heading + 1:end), "#"), 1) + heading;
    section = lines(heading:next_heading - 1);
    rows = [
        "| Radiated power (EIRP), strong board | " + radiated(k) + " | dBm |"
        "| Legal power limit (EIRP) | 29.15 | dBm |"
        "| Team power limit (EIRP, 2 dB safety reserve) | 27.15 | dBm |"
        "| Room left (team power limit minus EIRP) | " + room(k) + " | dB |"];
    for row = rows'
        verifyTrue(testCase, any(section == row), row);
    end
end
end

function testBoardExactlyAtTheTeamPowerLimitShowsNoNegativeRoomLeft(testCase)
% Rover with 0 dBi, 0.2 dB cable and 1 dB tolerance at 26.35 dBm: the strong
% board has 26.35 + 1 - 0.2 = 27.15 dBm EIRP, exactly the team power limit.
% Floating point gives a tiny negative room left, which must not show as
% "-0.00".
inputs = make_link_inputs();
inputs.rover.tx_power_dbm.value = 26.35;
inputs.rover.cable_loss_db.value = 0.2;

page = results_page(link_budget(inputs));

verifySubstring(testCase, page, "| Room left (team power limit minus EIRP) | 0.00 | dB |");
verifyFalse(testCase, contains(page, "-0.00"));
end

function testPowerLimitRowsComeBelowTheMargin(testCase)
% The sum down to the margin uses a weak board, but the power limit rows use a
% strong board. So in both direction tables they stand below Margin, apart
% from the sum, and end the table.
lines = splitlines(results_page(link_budget(make_link_inputs())));

starts = [
    "| Margin |"
    "| Radiated power (EIRP), strong board |"
    "| Legal power limit (EIRP) |"
    "| Team power limit (EIRP, 2 dB safety reserve) |"
    "| Room left (team power limit minus EIRP) |"];
headings = ["## Driving commands, station to rover" "## Jobs from the rover, rover to station"];
for heading_text = headings
    heading = find(lines == heading_text);
    next_heading = find(startsWith(lines(heading + 1:end), "#"), 1) + heading;
    section = lines(heading:next_heading - 1);
    rows = section(startsWith(section, "|"));
    last_rows = rows(end - 4:end);
    for k = 1:numel(starts)
        verifyTrue(testCase, startsWith(last_rows(k), starts(k)), heading_text + " " + starts(k));
    end
end
end

function testPageSaysWhichPowerWasLowered(testCase)
% Below the answer, one sentence for each lowered end. The set power is
% lowered until the strong board has the team power limit of 27.15 dBm EIRP (1 dB
% tolerance, 1 dB cable): station (2 dBi) from 26 to 27.15 - 1 + 1 - 2 =
% 25.15 dBm, rover (0 dBi) from 30 to 27.15 - 1 + 1 - 0 = 27.15 dBm. With
% the base inputs nothing is lowered and there is no sentence.
base_page = results_page(link_budget(make_link_inputs()));
inputs = make_link_inputs();
inputs.station.tx_power_dbm.value = 26;
inputs.rover.tx_power_dbm.value = 30;
lines = splitlines(results_page(link_budget(inputs)));

verifyFalse(testCase, contains(base_page, "was lowered"));
why = ", so that a strong board stays within the team power limit of 27.15 dBm EIRP: the legal power limit of 29.15 dBm EIRP minus our 2 dB safety reserve.";
verifyEqual(testCase, lines(7), "The station's set power was lowered from 26 dBm to 25.15 dBm" + why);
verifyEqual(testCase, lines(9), "The rover's set power was lowered from 30 dBm to 27.15 dBm" + why);
end

function testPageNamesTheBoardOfEachEndFromTheInputs(testCase)
% The board sentence and the table of assumed numbers take the names from
% the inputs (issue #18).
inputs = make_link_inputs();
inputs.station.board.value = "Board A";
inputs.rover.board.value = "Board B";
page = results_page(link_budget(inputs));
lines = splitlines(page);

verifySubstring(testCase, answer_section(page), ...
    "Station: Board A, rover: Board B. Both are examples, not the final choice.");
verifyNumElements(testCase, find(startsWith(lines, "| station.board | Board A | (text) |")), 1);
verifyNumElements(testCase, find(startsWith(lines, "| rover.board | Board B | (text) |")), 1);
end

function testPageSaysRightAwayThatThe2027RulesAreNotOut(testCase)
lines = splitlines(results_page(link_budget(make_link_inputs())));

verifyEqual(testCase, lines(3), ...
    "**The legal power limit and the duty cycle limit come from the law and the ERC 2026 rules, and the 2027 rules are not out yet.**");
end

function testSafetyReservesAreListedWithSizePurposeAndEffect(testCase)
% The three reserves of issue #18, with sizes from the inputs, and then the
% sentence on the legal power limit and the duty cycle limit, which are not
% safety reserves.
inputs = make_link_inputs();
inputs.link.required_margin_db.value = 25;
inputs.link.eirp_reserve_db.value = 3;
inputs.station.tx_power_tolerance_db.value = 1.5;
lines = splitlines(results_page(link_budget(inputs)));

heading = find(lines == "## Safety reserves");
verifyNumElements(testCase, heading, 1);
next_heading = find(startsWith(lines(heading + 1:end), "#"), 1) + heading;
section = lines(heading:next_heading - 1);
starts = [
    "| Required margin | 25 dB |"
    "| Safety reserve under the legal power limit | 3 dB |"
    "| Transmit power tolerance | station 1.5 dB, rover 1 dB |"];
for start = starts'
    row = section(startsWith(section, start));
    verifyNumElements(testCase, row, 1, start);
    % After the size come two filled cells: what the reserve guards against
    % and what happens if it is lowered.
    % The third part is what follows the closing "|": nothing.
    parts = strip(split(extractAfter(row, start), "|"));
    verifyNumElements(testCase, parts, 3, start);
    verifyTrue(testCase, all(parts(1:2) ~= ""), start);
end
filled = section(section ~= "");
verifyEqual(testCase, filled(end), ...
    "The legal power limit (29.15 dBm EIRP) and the 10% duty cycle limit are not safety reserves and cannot be relaxed.");
end

function testSafetyReservesTakeTheLegalPowerLimitFromTheInputs(testCase)
% New competition rules may give a stricter legal power limit. The sentence
% under the safety reserves then shows that number, not the law's 500 mW.
inputs = make_link_inputs();
inputs.link.legal_power_limit_dbm.value = 25.5;

page = results_page(link_budget(inputs));

verifySubstring(testCase, page, "The legal power limit (25.5 dBm EIRP) and");
end

function testLeftOutNoLongerListsTheLegalPowerLimitOrTheSettingsCheck(testCase)
% Both are built now (issue #18).
lines = splitlines(results_page(link_budget(make_link_inputs())));
left_out = join(lines(find(lines == "## Left out"):end), newline);

verifyFalse(testCase, contains(left_out, "legal power limit"));
verifyFalse(testCase, contains(left_out, "different LoRa settings"));
end

function answer = answer_section(page)
% Text between the first line and the first heading.
lines = splitlines(page);
first_heading = find(startsWith(lines, "#"), 1);
answer = join(lines(2:first_heading - 1), newline);
end

function testPageShowsEachLossOnItsOwnLine(testCase)
inputs = make_link_inputs();
inputs.station.antenna_gain_dbi.value = 7;
inputs.station.cable_loss_db.value = 3;
inputs.rover.antenna_gain_dbi.value = 11;
inputs.rover.cable_loss_db.value = 5;
results = link_budget(inputs);

page = results_page(results);

verifySubstring(testCase, page, "| Transmit power, station (weak board) | 20.0 | dBm |");
verifySubstring(testCase, page, "| Antenna gain, station | 7.0 | dBi |");
verifySubstring(testCase, page, "| Cable loss, station | 3.0 | dB |");
verifySubstring(testCase, page, sprintf("| Free-space path loss | %.1f | dB |", results.station_to_rover.fspl_db));
verifySubstring(testCase, page, "| Antenna gain, rover | 11.0 | dBi |");
verifySubstring(testCase, page, "| Cable loss, rover | 5.0 | dB |");
verifySubstring(testCase, page, sprintf("| Received power | %.1f | dBm |", results.station_to_rover.received_power_dbm));
verifySubstring(testCase, page, "| Receiver sensitivity, rover | -122.0 | dBm |");
verifySubstring(testCase, page, sprintf("| Margin | %.1f | dB |", results.driving.margin_db));
end

function testInputsAreGroupedByLabelWithAssumedFirst(testCase)
inputs = make_link_inputs();
inputs.station.cable_loss_db.label = "measured";
page = results_page(link_budget(inputs));
lines = splitlines(page);

headings = ["### assumed" "### rule" "### datasheet" "### measured"];
positions = zeros(size(headings));
for k = 1:numel(headings)
    positions(k) = find(lines == headings(k));
end
verifyTrue(testCase, issorted(positions));

for group = string(fieldnames(inputs))'
    for name = string(fieldnames(inputs.(group)))'
        label = string(inputs.(group).(name).label);
        row = find(startsWith(lines, "| " + group + "." + name + " |"));
        verifyNumElements(testCase, row, 1);
        own = find(headings == "### " + label);
        upper = [positions(own + 1:end) numel(lines) + 1];
        verifyTrue(testCase, row > positions(own) && row < upper(1), group + "." + name);
    end
end
end

function testRuleNumbersHaveTheirOwnSectionAndAreNotGuesses(testCase)
% A number with the label "rule" gets its own "### rule" section, after the
% assumed ones, and is not named among the assumed numbers of the answer.
inputs = make_link_inputs();
inputs.link.duty_cycle_limit_ratio.label = "rule";
page = results_page(link_budget(inputs));
lines = splitlines(page);

assumed_heading = find(lines == "### assumed");
rule_heading = find(lines == "### rule");
row = find(startsWith(lines, "| link.duty_cycle_limit_ratio |"));
verifyNumElements(testCase, rule_heading, 1);
verifyNumElements(testCase, row, 1);
verifyTrue(testCase, assumed_heading < rule_heading && rule_heading < row);
verifyFalse(testCase, contains(answer_section(page), "link.duty_cycle_limit_ratio"));
end

function testEveryInputRowShowsUnitAndSource(testCase)
inputs = make_link_inputs();
inputs.station.cable_loss_db.unit = "dB (test unit)";
inputs.station.cable_loss_db.source = "Source for the cable test";
page = results_page(link_budget(inputs));
lines = splitlines(page);

for group = string(fieldnames(inputs))'
    for name = string(fieldnames(inputs.(group)))'
        in = inputs.(group).(name);
        row = lines(startsWith(lines, "| " + group + "." + name + " |"));
        verifySubstring(testCase, row, "| " + in.unit + " |", group + "." + name);
        verifySubstring(testCase, row, "| " + in.source + " |", group + "." + name);
    end
end
end

function testPageSaysWhatIsLeftOut(testCase)
page = results_page(link_budget(make_link_inputs()));
lines = splitlines(page);
start = find(lines == "## Left out");
verifyNumElements(testCase, start, 1);
left_out = join(lines(start:end), newline);

% Left out by the spec, and the parts that later tickets add.
topics = ["the hill" "short drops" "uneven ground" "other teams' radios" ...
    "radio software" "ground reflection" "extra loss" "margin plot"];
for topic = topics
    verifySubstring(testCase, left_out, topic);
end
end

function testAnswerShowsTheDutyCycleNextToYesOrNo(testCase)
% Base inputs: 10 bytes twice a second use 2 * 41.216 ms = 8.2432% of the
% time (hand calculation in test_link_budget), shown to one decimal as 8.2%.
% 16 bytes twice a second use 10.2912%, shown as 10.3%. The duty cycle limit is 10%.
yes_answer = answer_section(results_page(link_budget(make_link_inputs())));
inputs = make_link_inputs();
inputs.driving.message_bytes.value = 16;
no_answer = answer_section(results_page(link_budget(inputs)));

verifySubstring(testCase, yes_answer, "**Yes: all required jobs work");
verifySubstring(testCase, yes_answer, "sent from the station: 8.2%;");
verifySubstring(testCase, no_answer, "**No: at 100 m along the ground");
verifySubstring(testCase, no_answer, "sent from the station: 10.3%;");
end

function testAnswerShowsTheLargestDrivingMessageThatFits(testCase)
% 15 bytes at 2 messages per second and 50 bytes at 1 per second, by the
% hand calculations in test_link_budget (testLargestDrivingMessageThatFits).
base_answer = answer_section(results_page(link_budget(make_link_inputs())));
inputs = make_link_inputs();
inputs.driving.messages_per_s.value = 1;
slow_answer = answer_section(results_page(link_budget(inputs)));

verifySubstring(testCase, base_answer, "Largest driving message that still fits at 2 messages per second: 15 bytes.");
verifySubstring(testCase, slow_answer, "Largest driving message that still fits at 1 message per second: 50 bytes.");
end

function testAnswerSaysWhenNoDrivingMessageFits(testCase)
% At 100 messages per second not even an empty message fits the 10% duty cycle limit
% (hand calculation in test_link_budget, testNoDrivingMessageFitsGivesNaN).
inputs = make_link_inputs();
inputs.driving.messages_per_s.value = 100;

answer = answer_section(results_page(link_budget(inputs)));

verifySubstring(testCase, answer, "No driving message fits within the duty cycle limit.");
verifyFalse(testCase, contains(answer, "NaN"));
end

function testPageSaysWhySlowerSettingsAreLeftOut(testCase)
% Driving alone uses 14.4% at SF8 (hand calculation in test_link_budget,
% testSlowerSpreadingFactorBreaksTheDutyCycleLimit), over the 10% duty cycle limit.
page = results_page(link_budget(make_link_inputs()));
lines = splitlines(page);
left_out = join(lines(find(lines == "## Left out"):end), newline);

verifySubstring(testCase, left_out, ...
    "Slower LoRa settings are left out: at SF8, driving alone already breaks the 10% duty cycle limit.");
end

function testSlowerSettingSentenceDoesNotClaimABreakThatDoesNotHappen(testCase)
% At 1 message per second SF8 uses 72.192 ms = 7.2192% (hand calculation in
% test_link_budget, testSlowerSpreadingFactorBreaksTheDutyCycleLimit,
% halved), under the 10% duty cycle limit. The page must say what it would use, not
% that it breaks the duty cycle limit.
inputs = make_link_inputs();
inputs.driving.messages_per_s.value = 1;
page = results_page(link_budget(inputs));
lines = splitlines(page);
left_out = join(lines(find(lines == "## Left out"):end), newline);

verifySubstring(testCase, left_out, ...
    "Slower LoRa settings are left out: at SF8, driving alone would use 7.2% of the allowed 10%; they are not calculated here.");
verifyFalse(testCase, contains(left_out, "already breaks"));
end

function testSlowerSettingSentenceNamesASettingThatIsNotModelled(testCase)
% From SF10 the next step is SF11, which link_budget refuses (symbol time
% 16.384 ms, low data rate optimization; see test_link_budget). The page
% names SF11 and says why, and shows no percentage.
inputs = make_link_inputs();
inputs.station_lora.spreading_factor.value = 10;
inputs.rover_lora.spreading_factor.value = 10;
page = results_page(link_budget(inputs));
lines = splitlines(page);
left_out = join(lines(find(lines == "## Left out"):end), newline);

verifySubstring(testCase, left_out, ...
    "Slower LoRa settings are left out: SF11 needs low data rate optimization, which is not modelled.");
verifyFalse(testCase, contains(left_out, "NaN"));
end

function testNoAnswerStatesTheMarginReasonOnce(testCase)
% The weak rover receiver breaks the margin of driving only, so the reason
% sentence "Margin ... is below the required ..." stands once, in the
% driving row of the table, and nowhere else at the top.
inputs = make_link_inputs();
inputs.rover.sensitivity_dbm.value = -50;

answer = answer_section(results_page(link_budget(inputs)));

verifyNumElements(testCase, strfind(answer, "is below the required"), 1);
end
