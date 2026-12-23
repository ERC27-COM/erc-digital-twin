function tests = test_link_budget
tests = functiontests(localfunctions);
end

function testMarginAtReferenceDistance(testCase)
% Independent hand calculation for driving commands, station to rover,
% 100 m along the ground, antennas 2 m and 1 m high.
%   Path between antennas: sqrt(100^2 + (2-1)^2) = 100.005 m.
%   ITU-R P.525-5 eq. (6) (see docs/references.md):
%     Lbf = 32.4 + 20*log10(f_MHz) + 20*log10(d_km)
%   Transmit power 21 - 1 dBm (weak board).
%   Received power = 20 dBm + 2 dBi - 1 dB - Lbf + 0 dBi - 1 dB.
%   Margin = received power - (-122 dBm).
% AbsTol 0.06 dB covers the rounded 32.4 constant (exact: about 32.45)
% and the rounding of 100.005 m.
expected_margin_db = hand_received_dbm(32.4) - (-122);

results = link_budget(make_link_inputs());

verifyEqual(testCase, results.driving.margin_db, expected_margin_db, "AbsTol", 0.06);
end

function testPathLossUsesRealPathIncludingHeights(testCase)
% Station antenna 101 m above the rover antenna at 100 m along the ground
% gives a path of sqrt(100^2 + 100^2) = 141.42 m, which is sqrt(2) times
% the 100 m of a flat path. Free-space path loss goes with 20*log10(d), so
% the loss rises by 20*log10(sqrt(2)) = 3.01 dB, independent of fspl_db.
% The flat case has equal heights, so its path is exactly 100 m. 20*log10(sqrt(2))
% is 3.0103 dB, so AbsTol 0.01 dB covers the rounding to 3.01.
flat = make_link_inputs();
flat.station.antenna_height_m.value = 1;
tall = flat;
tall.station.antenna_height_m.value = 101;

flat_results = link_budget(flat);
tall_results = link_budget(tall);

verifyEqual(testCase, tall_results.station_to_rover.fspl_db - flat_results.station_to_rover.fspl_db, ...
    3.01, "AbsTol", 0.01);
end

function testTransmitPowerUsesTheWeakBoard(testCase)
% Datasheet says 21 +/- 1 dBm, so a weak board sends 21 - 1 = 20 dBm. With a
% tolerance of 3 dB it is 21 - 3 = 18 dBm. Every dB less transmit power is
% one dB less margin, so the margin falls by 2 dB between the two cases.
base = make_link_inputs();
wide = base;
wide.station.tx_power_tolerance_db.value = 3;

base_results = link_budget(base);
wide_results = link_budget(wide);

verifyEqual(testCase, base_results.station_to_rover.weak_board_tx_power_dbm, 20, "AbsTol", 1e-9);
verifyEqual(testCase, wide_results.station_to_rover.weak_board_tx_power_dbm, 18, "AbsTol", 1e-9);
verifyEqual(testCase, base_results.driving.margin_db - wide_results.driving.margin_db, ...
    2, "AbsTol", 1e-9);
end

function testCablesAndGainsHaveOneLineEachEnd(testCase)
% Each end has its own numbers. Changing them from the base case
% (station gain 2 dBi, cable 1 dB; rover gain 0 dBi, cable 1 dB) to
%   station gain 7 dBi (+5), station cable 3 dB (-2),
%   rover gain 11 dBi (+11), rover cable 5 dB (-4)
% changes the margin by 5 - 2 + 11 - 4 = 10 dB.
base = make_link_inputs();
changed = base;
changed.station.antenna_gain_dbi.value = 7;
changed.station.cable_loss_db.value = 3;
changed.rover.antenna_gain_dbi.value = 11;
changed.rover.cable_loss_db.value = 5;

base_results = link_budget(base);
changed_results = link_budget(changed);

verifyEqual(testCase, changed_results.station_to_rover.station_antenna_gain_dbi, 7);
verifyEqual(testCase, changed_results.station_to_rover.station_cable_loss_db, 3);
verifyEqual(testCase, changed_results.station_to_rover.rover_antenna_gain_dbi, 11);
verifyEqual(testCase, changed_results.station_to_rover.rover_cable_loss_db, 5);
verifyEqual(testCase, changed_results.driving.margin_db - base_results.driving.margin_db, ...
    10, "AbsTol", 1e-9);
end

function testYesJustAboveMarginLimit(testCase)
inputs = inputs_with_margin(20.5);

results = link_budget(inputs);

verifyTrue(testCase, results.driving.ok);
end

function inputs = inputs_with_margin(target_margin_db)
% Base inputs with the receiver sensitivity set so that the hand
% calculated margin is target_margin_db. Hand calculation as in
% testMarginAtReferenceDistance, but with the constant 32.45 (exact value
% about 32.4478), so the error is below 0.01 dB, much less than the 0.5 dB
% the tests keep from the required margin of 20 dB.
received_dbm = hand_received_dbm(32.45);
inputs = make_link_inputs();
inputs.rover.sensitivity_dbm.value = received_dbm - target_margin_db;
end

function testNoJustBelowMarginLimitGivesReason(testCase)
inputs = inputs_with_margin(19.5);

results = link_budget(inputs);

verifyFalse(testCase, results.driving.ok);
numbers = str2double(regexp(results.driving.reason, "[\d.]+(?= dB)", "match"));
verifyEqual(testCase, numbers, [19.5 20], "AbsTol", 0.02);
end

function testInputMissingValueUnitLabelOrSourceIsRejected(testCase)
% Every input, with each of the four required fields removed or empty,
% must be rejected with an error that names the input.
base = make_link_inputs();
required_fields = ["value" "unit" "label" "source"];
groups = string(fieldnames(base))';
for group = groups
    for name = string(fieldnames(base.(group)))'
        for field = required_fields
            removed = base;
            removed.(group).(name) = rmfield(removed.(group).(name), field);
            emptied = base;
            emptied.(group).(name).(field) = [];
            for broken = {removed, emptied}
                [error_id, message] = capture_error(@() link_budget(broken{1}));
                verifyEqual(testCase, error_id, "link_budget:invalidInput", ...
                    group + "." + name + " without " + field);
                verifySubstring(testCase, message, group + "." + name);
                verifySubstring(testCase, message, field);
            end
        end
    end
end
end

function testAssumedInputWithoutWhyIsRejected(testCase)
% Each assumed input needs one sentence on why. Datasheet inputs do not.
base = make_link_inputs();
for group = string(fieldnames(base))'
    for name = string(fieldnames(base.(group)))'
        if base.(group).(name).label ~= "assumed"
            continue
        end
        without_why = base;
        without_why.(group).(name) = rmfield(without_why.(group).(name), "why");
        blank_why = base;
        blank_why.(group).(name).why = "";
        for broken = {without_why, blank_why}
            [error_id, message] = capture_error(@() link_budget(broken{1}));
            verifyEqual(testCase, error_id, "link_budget:invalidInput", ...
                group + "." + name);
            verifySubstring(testCase, message, group + "." + name);
            verifySubstring(testCase, message, "why");
        end
    end
end
end

function testMissingInputIsRejectedByName(testCase)
base = make_link_inputs();
for group = string(fieldnames(base))'
    for name = string(fieldnames(base.(group)))'
        missing = base;
        missing.(group) = rmfield(missing.(group), name);
        [error_id, message] = capture_error(@() link_budget(missing));
        verifyEqual(testCase, error_id, "link_budget:invalidInput", group + "." + name);
        verifySubstring(testCase, message, group + "." + name);
    end
end
end

function testUnknownNumberLabelIsRejected(testCase)
% The number labels are assumed, datasheet, calculated and measured.
inputs = make_link_inputs();
inputs.station.cable_loss_db.label = "guess";

verifyError(testCase, @() link_budget(inputs), "link_budget:invalidInput");
end

function testRuleLabelIsAcceptedWithoutWhy(testCase)
% "rule" is the label of a number from a law or from the competition
% rules. Like a datasheet number, it needs a source but no why.
inputs = make_link_inputs();
inputs.link.duty_cycle_limit_ratio.label = "rule";
inputs.link.duty_cycle_limit_ratio.why = "";

results = link_budget(inputs);

verifyTrue(testCase, results.driving.ok);
end

function testBlankTextIsRejected(testCase)
% A unit or source made of spaces, or an empty string, explains nothing.
for field = ["unit" "source"]
    for blank = ["" "   "]
        inputs = make_link_inputs();
        inputs.station.cable_loss_db.(field) = blank;

        verifyError(testCase, @() link_budget(inputs), "link_budget:invalidInput");
    end
end
end

function testNonNumericValueIsRejected(testCase)
for bad = {"100", NaN, Inf, [1 2], 1 + 1i}
    inputs = make_link_inputs();
    inputs.link.ground_distance_m.value = bad{1};

    verifyError(testCase, @() link_budget(inputs), "link_budget:invalidInput");
end
end

function testResultsKeepTheInputsTheyWereCalculatedFrom(testCase)
% The page is written from the results alone, so the results carry the
% inputs, with their units, labels and sources.
inputs = make_link_inputs();

results = link_budget(inputs);

verifyEqual(testCase, results.inputs, inputs);
end

function testReceivedPowerLine(testCase)
% Same hand calculation as testMarginAtReferenceDistance, without the
% sensitivity: 20 dBm + 2 dBi - 1 dB - Lbf + 0 dBi - 1 dB.
expected_dbm = hand_received_dbm(32.4);

results = link_budget(make_link_inputs());

verifyEqual(testCase, results.station_to_rover.received_power_dbm, expected_dbm, "AbsTol", 0.06);
end

function testAssumedInputWithBlankWhyIsRejected(testCase)
% A why of spaces, or the null that jsondecode turns into [], explains
% nothing, so it counts as missing.
for blank = {"   ", []}
    inputs = make_link_inputs();
    inputs.station.cable_loss_db.why = blank{1};

    verifyError(testCase, @() link_budget(inputs), "link_budget:invalidInput");
end
end

function testReasonShowsDifferentNumbersForANearMiss(testCase)
% A margin 0.04 dB under the required margin must not read "20.0 dB is below 20.0 dB".
base = make_link_inputs();
margin_db = link_budget(base).driving.margin_db;
near_miss = base;
near_miss.link.required_margin_db.value = margin_db + 0.04;

results = link_budget(near_miss);

numbers = regexp(results.driving.reason, "[\d.]+(?= dB)", "match");
verifyNumElements(testCase, numbers, 2);
verifyNotEqual(testCase, numbers(1), numbers(2));
end

function testSendingTimeMatchesTheLoraFormula(testCase)
% Semtech SX1261/2 datasheet Rev 1.2, section 6.1.4 (see docs/references.md),
% hand calculated for SF7, 125 kHz, coding rate 4/5 (CR = 1), 8 preamble
% symbols, explicit header, CRC on:
%   symbol time = 2^7 / 125000 Hz = 1.024 ms
%   Nsymbol = 8 + 4.25 + 8 + ceil((8*PL + 16 - 4*7 + 8 + 20) / (4*7)) * 5
%           = 20.25 + 5 * ceil((8*PL + 16) / 28)
%   10 bytes:  ceil( 96/28)= 4 -> 40.25 symbols -> 41.216 ms
%   50 bytes:  ceil(416/28)=15 -> 95.25 symbols -> 97.536 ms
%  200 bytes:  ceil(1616/28)=58 -> 310.25 symbols -> 317.696 ms
% The formula is exact, so AbsTol 1e-6 s only covers the rounding of the
% hand values to 1 microsecond. That is far inside the 1% the ticket allows.
message_bytes = [10 50 200];
expected_s = [0.041216 0.097536 0.317696];

for k = 1:numel(message_bytes)
    inputs = make_link_inputs();
    inputs.driving.message_bytes.value = message_bytes(k);

    results = link_budget(inputs);

    verifyEqual(testCase, results.driving.sending_time_s, expected_s(k), "AbsTol", 1e-6, ...
        sprintf("%d bytes", message_bytes(k)));
end
end

function testSendingTimeFollowsCodingRateBandwidthAndPreamble(testCase)
% Datasheet Rev 1.2 section 6.1.4, 10 bytes, SF7 (see
% testSendingTimeMatchesTheLoraFormula). Base: ceil(96/28)=4, Nsymbol 40.25.
%   coding rate 4/8 (CR = 4): 4 * (4+4) = 32 -> 8 + 4.25 + 8 + 32 = 52.25
%       symbols * 1.024 ms = 53.504 ms
%   bandwidth 250 kHz: symbol time 128/250000 Hz = 0.512 ms,
%       40.25 symbols -> 20.608 ms
%   preamble 12 symbols: 12 + 4.25 + 8 + 20 = 44.25 symbols -> 45.312 ms
% AbsTol 1e-6 s only covers the rounding of the hand values.
cases = {"coding_rate_index", 4, 0.053504
         "bandwidth_hz", 250000, 0.020608
         "preamble_symbols", 12, 0.045312};

for k = 1:size(cases, 1)
    inputs = make_link_inputs();
    inputs.station_lora.(cases{k, 1}).value = cases{k, 2};
    inputs.rover_lora.(cases{k, 1}).value = cases{k, 2};

    results = link_budget(inputs);

    verifyEqual(testCase, results.driving.sending_time_s, cases{k, 3}, "AbsTol", 1e-6, ...
        cases{k, 1});
end
end

function testDutyCycleIsSendingTimeTimesMessageRate(testCase)
% Duty cycle is the share of time spent sending (see GLOSSARY.md). One
% 10-byte message takes 41.216 ms (hand calculation in
% testSendingTimeMatchesTheLoraFormula), so
%   2 messages per second: 2 * 0.041216 s = 0.082432 of every second
%   0.5 messages per second: 0.5 * 0.041216 s = 0.020608
% AbsTol 1e-6 only covers the rounding of the hand values.
rates_per_s = [2 0.5];
expected_ratio = [0.082432 0.020608];

for k = 1:numel(rates_per_s)
    inputs = make_link_inputs();
    inputs.driving.messages_per_s.value = rates_per_s(k);

    results = link_budget(inputs);

    verifyEqual(testCase, results.driving.duty_cycle_ratio, expected_ratio(k), "AbsTol", 1e-6, ...
        sprintf("%g messages per second", rates_per_s(k)));
end
end

function testDrivingFitsJustUnderAndJustOverTheDutyCycleLimit(testCase)
% The duty cycle limit is 10% (see docs/references.md). Hand calculations as in
% testSendingTimeMatchesTheLoraFormula, Nsymbol = 20.25 + 5*ceil((8*PL + 16)/28):
%   15 bytes: ceil(136/28)=5 -> 45.25 symbols -> 46.336 ms, 2 per s: 9.2672%  -> yes
%   16 bytes: ceil(144/28)=6 -> 50.25 symbols -> 51.456 ms, 2 per s: 10.2912% -> no
%   10 bytes: 41.216 ms; 2.42 per s: 9.9743% -> yes; 2.43 per s: 10.0155% -> no
% The margin is 70 dB, so only the duty cycle can turn the answer to no.
under_cases = [15 2; 10 2.42]; % message bytes, messages per second: just under
over_cases = [16 2; 10 2.43];  % just over

for row = under_cases'
    inputs = make_link_inputs();
    inputs.driving.message_bytes.value = row(1);
    inputs.driving.messages_per_s.value = row(2);

    verifyTrue(testCase, link_budget(inputs).driving.ok, ...
        sprintf("%d bytes, %g per s", row(1), row(2)));
end
for row = over_cases'
    inputs = make_link_inputs();
    inputs.driving.message_bytes.value = row(1);
    inputs.driving.messages_per_s.value = row(2);

    verifyFalse(testCase, link_budget(inputs).driving.ok, ...
        sprintf("%d bytes, %g per s", row(1), row(2)));
end
end

function testNoForDutyCycleGivesReasonWithBothNumbers(testCase)
% 16 bytes twice a second use 10.2912% (hand calculation in
% testDrivingFitsJustUnderAndJustOverTheDutyCycleLimit) of the allowed
% 10%. The reason shows both percentages, rounded to two decimals, so
% AbsTol 0.005 covers the rounding. The margin is fine, so the reason
% does not mention it.
inputs = make_link_inputs();
inputs.driving.message_bytes.value = 16;

results = link_budget(inputs);

verifyFalse(testCase, results.driving.ok);
numbers = str2double(regexp(results.driving.reason, "[\d.]+(?=%)", "match"));
verifyEqual(testCase, numbers, [10.2912 10], "AbsTol", 0.005);
verifyFalse(testCase, contains(results.driving.reason, "Margin"));
end

function testYesHasAnEmptyReason(testCase)
% The help text promises "" for a yes. A missing string would make
% fprintf and string comparisons fail for any caller.
results = link_budget(make_link_inputs());

verifyTrue(testCase, results.driving.ok);
verifyEqual(testCase, results.driving.reason, "");
end

function testNoForMarginAndDutyCycleGivesBothReasons(testCase)
% A weak signal (sensitivity -50 dBm leaves a margin of about -1 dB) and
% a busy channel (16 bytes twice a second, 10.2912%) are two reasons.
% Both are named.
inputs = make_link_inputs();
inputs.driving.message_bytes.value = 16;
inputs.rover.sensitivity_dbm.value = -50;

results = link_budget(inputs);

verifySubstring(testCase, results.driving.reason, "Margin");
verifySubstring(testCase, results.driving.reason, "Duty cycle");
end

function testLargestDrivingMessageThatFits(testCase)
% Hand calculations with Nsymbol = 20.25 + 5*ceil((8*PL + 16)/28) and a
% symbol time of 1.024 ms, against the 10% duty cycle limit:
%   2 per s: 15 bytes 46.336 ms -> 9.2672%; 16 bytes 51.456 ms -> 10.2912%.
%            The largest message that fits is 15 bytes.
%   1 per s: 50 bytes 97.536 ms -> 9.7536%;
%            51 bytes: ceil(424/28)=16 -> 100.25 symbols -> 102.656 ms -> 10.2656%.
%            The largest message that fits is 50 bytes.
rates_per_s = [2 1];
expected_bytes = [15 50];

for k = 1:numel(rates_per_s)
    inputs = make_link_inputs();
    inputs.driving.messages_per_s.value = rates_per_s(k);

    results = link_budget(inputs);

    verifyEqual(testCase, results.driving.max_message_bytes, expected_bytes(k), ...
        sprintf("%g messages per second", rates_per_s(k)));
end
end

function testLargestDrivingMessageIsCappedAtTheChipLimit(testCase)
% The SX1262 takes payloads of 0 to 255 bytes (datasheet Rev 1.2, Table
% 13-68, see docs/references.md). At one message per 100 s even a
% 255-byte message uses far less than 10%: ceil(2056/28)=74 -> 390.25
% symbols -> 399.616 ms, 0.4% of the time. So the answer is 255, not more.
inputs = make_link_inputs();
inputs.driving.messages_per_s.value = 0.01;

results = link_budget(inputs);

verifyEqual(testCase, results.driving.max_message_bytes, 255);
end

function testNoDrivingMessageFitsGivesNaN(testCase)
% At 100 messages per second even an empty message does not fit: its
% payload part is ceil(16/28)=1 -> 20.25 + 5 = 25.25 symbols -> 25.856 ms,
% and 100 * 25.856 ms = 258.56% of the time. NaN says "none", where 0
% would read as "an empty message fits".
inputs = make_link_inputs();
inputs.driving.messages_per_s.value = 100;

results = link_budget(inputs);

verifyTrue(testCase, isnan(results.driving.max_message_bytes));
end

function testSettingNeedingLowDataRateOptimizationIsRejected(testCase)
% At SF11 and 125 kHz the symbol time is 2^11 / 125000 Hz = 16.384 ms,
% above the 16.38 ms from which the datasheet (Rev 1.2, section 6.1.1.4)
% recommends low data rate optimization. link_budget does not model it,
% so it must refuse instead of giving a wrong sending time.
inputs = make_link_inputs();
inputs.station_lora.spreading_factor.value = 11;
inputs.rover_lora.spreading_factor.value = 11;

verifyError(testCase, @() link_budget(inputs), "link_budget:unsupportedSetting");
end

function testSpreadingFactorBelowSevenIsRejected(testCase)
% The datasheet (Rev 1.2, section 6.1.4) gives a different equation for SF5
% and SF6 (6.25 instead of 4.25, and no "+ 8" in the ceil). link_budget
% only has the equation for SF7 and up, so it must refuse SF6.
inputs = make_link_inputs();
inputs.station_lora.spreading_factor.value = 6;
inputs.rover_lora.spreading_factor.value = 6;

verifyError(testCase, @() link_budget(inputs), "link_budget:unsupportedSetting");
end

function testDutyCycleAtTheNextSpreadingFactor(testCase)
% From SF7 the next step is SF8: 14.4384% (hand calculation in
% testSlowerSpreadingFactorBreaksTheDutyCycleLimit). From SF10 the next
% step is SF11, which link_budget does not model (symbol time 16.384 ms,
% see testSettingNeedingLowDataRateOptimizationIsRejected), so NaN.
base = make_link_inputs();
sf10 = make_link_inputs();
sf10.station_lora.spreading_factor.value = 10;
sf10.rover_lora.spreading_factor.value = 10;

verifyEqual(testCase, link_budget(base).driving.duty_cycle_ratio_at_next_sf, 0.144384, "AbsTol", 1e-6);
verifyTrue(testCase, isnan(link_budget(sf10).driving.duty_cycle_ratio_at_next_sf));
end

function testSlowerSpreadingFactorBreaksTheDutyCycleLimit(testCase)
% The results page says that at SF8 driving alone already breaks the 10%
% duty cycle limit. Hand calculation, datasheet Rev 1.2 section 6.1.4, 10 bytes:
%   symbol time = 2^8 / 125000 Hz = 2.048 ms
%   Nsymbol = 8 + 4.25 + 8 + ceil((80 + 16 - 32 + 8 + 20)/32) * 5
%           = 20.25 + 3*5 = 35.25 symbols -> 72.192 ms
%   2 per s: 0.144384 of every second, over the 0.1 allowed.
inputs = make_link_inputs();
inputs.station_lora.spreading_factor.value = 8;
inputs.rover_lora.spreading_factor.value = 8;

results = link_budget(inputs);

verifyEqual(testCase, results.driving.duty_cycle_ratio, 0.144384, "AbsTol", 1e-6);
verifyFalse(testCase, results.driving.ok);
end

function testStatusMarginUsesTheRoverTransmitterAndTheStationReceiver(testCase)
% Jobs sent by the rover go the other way: the rover transmits and the
% station receives. Antenna gain and cable loss count the same in both
% directions, but the transmit power and the sensitivity belong to the
% end that sends and the end that receives. Rover transmit power
% 15 +/- 1 dBm (weak board 14 dBm) and station sensitivity -110 dBm, with
% the ITU-R P.525-5 loss of hand_received_dbm (path 100.005 m, constant
% 32.4):
%   Lbf = 32.4 + 20*log10(869.525) + 20*log10(0.100005) = 71.19 dB
%   received = 14 dBm + 0 dBi - 1 dB - Lbf + 2 dBi - 1 dB = -57.19 dBm
%   margin = -57.19 - (-110) = 52.81 dB
% The driving margin (station transmits, rover receives) keeps its 70.8 dB.
% AbsTol 0.06 dB covers the rounded 32.4 constant, as in
% testMarginAtReferenceDistance.
inputs = make_link_inputs();
inputs.rover.tx_power_dbm.value = 15;
inputs.station.sensitivity_dbm.value = -110;
Lbf_db = 32.4 + 20*log10(869.525) + 20*log10(0.100005);
expected_margin_db = 14 + 0 - 1 - Lbf_db + 2 - 1 - (-110);

results = link_budget(inputs);

verifyEqual(testCase, results.status.margin_db, expected_margin_db, "AbsTol", 0.06);
lines = results.rover_to_station;
verifyEqual(testCase, lines.weak_board_tx_power_dbm, 14,"AbsTol", 1e-9);
verifyEqual(testCase, lines.fspl_db, Lbf_db, "AbsTol", 0.06);
verifyEqual(testCase, lines.received_power_dbm, expected_margin_db + (-110), "AbsTol", 0.06);
verifyEqual(testCase, [lines.rover_antenna_gain_dbi lines.rover_cable_loss_db ...
    lines.station_antenna_gain_dbi lines.station_cable_loss_db], [0 1 2 1]);
verifyEqual(testCase, results.driving.margin_db, hand_received_dbm(32.4) - (-122), "AbsTol", 0.06);
end

function testStatusSendingTimeAndDutyCycle(testCase)
% A 50-byte status message every 5 s (0.2 per second) takes 97.536 ms to
% send (hand calculation in testSendingTimeMatchesTheLoraFormula), so
%   duty cycle = 0.2 * 0.097536 s = 0.0195072 of every second.
% A rate of 1 per second gives 0.097536. AbsTol 1e-6 only covers the
% rounding of the hand values.
rates_per_s = [0.2 1];
expected_ratio = [0.0195072 0.097536];

for k = 1:numel(rates_per_s)
    inputs = make_link_inputs();
    inputs.status.messages_per_s.value = rates_per_s(k);

    results = link_budget(inputs);

    verifyEqual(testCase, results.status.sending_time_s, 0.097536, "AbsTol", 1e-6);
    verifyEqual(testCase, results.status.duty_cycle_ratio, expected_ratio(k), "AbsTol", 1e-6, ...
        sprintf("%g messages per second", rates_per_s(k)));
end
end

function testScienceNumbersDutyCycle(testCase)
% 1000 bytes in 200-byte pieces are 5 pieces. One piece takes 317.696 ms
% to send (hand calculation in testSendingTimeMatchesTheLoraFormula), and
% all of them are sent within 60 s, so
%   duty cycle = 5 * 0.317696 s / 60 s = 1.58848 / 60 = 0.0264747.
% Within 30 s it is twice as much, 0.0529493. AbsTol 1e-6 only covers the
% rounding of the hand values.
within_s = [60 30];
expected_ratio = [0.0264747 0.0529493];

for k = 1:numel(within_s)
    inputs = make_link_inputs();
    inputs.science_numbers.within_s.value = within_s(k);

    results = link_budget(inputs);

    verifyEqual(testCase, results.science_numbers.piece_count, 5);
    verifyEqual(testCase, results.science_numbers.piece_sending_time_s, 0.317696, "AbsTol", 1e-6);
    verifyEqual(testCase, results.science_numbers.duty_cycle_ratio, expected_ratio(k), ...
        "AbsTol", 1e-6, sprintf("within %g s", within_s(k)));
end
end

function testScienceNumbersLastPieceCountsAtFullSize(testCase)
% 1100 bytes in 200-byte pieces are 5.5 pieces, so 6 pieces, and the help
% text of link_budget counts the half-full one at the full 200 bytes (a
% cautious choice: it never gives a duty cycle that is too low). 6 pieces
% of 0.317696 s (hand calculation in testSendingTimeMatchesTheLoraFormula)
% within 60 s: 6 * 0.317696 / 60 = 0.0317696.
% AbsTol 1e-6 only covers the rounding of the hand values.
inputs = make_link_inputs();
inputs.science_numbers.total_bytes.value = 1100;

results = link_budget(inputs);

verifyEqual(testCase, results.science_numbers.piece_count, 6);
verifyEqual(testCase, results.science_numbers.duty_cycle_ratio, 0.0317696, "AbsTol", 1e-6);
end

function testDutyCycleTotalOfEachEnd(testCase)
% The law counts the duty cycle per transmitter (see docs/references.md),
% so the required jobs are added up for each end. The station sends only
% the driving messages: 0.082432 (hand calculation in
% testDutyCycleIsSendingTimeTimesMessageRate). The rover sends the status
% (0.0195072, testStatusSendingTimeAndDutyCycle) and the science numbers
% (0.0264747, testScienceNumbersDutyCycle): 0.0459819, which is the 4.6%
% of the spec's rough values. AbsTol 1e-6 only covers the rounding of the
% hand values.
results = link_budget(make_link_inputs());

verifyEqual(testCase, results.station_duty_cycle_ratio, 0.082432, "AbsTol", 1e-6);
verifyEqual(testCase, results.rover_duty_cycle_ratio, 0.0459819, "AbsTol", 1e-6);
end

function testStatusAndScienceNumbersFitAloneButNotTogether(testCase)
% Both jobs are sent by the rover, so they share its 10% duty cycle limit. Status once
% a second uses 1 * 0.097536 = 9.7536% (hand calculation in
% testStatusSendingTimeAndDutyCycle), under 10% alone. The science numbers
% use 2.64747% (testScienceNumbersDutyCycle), also under 10% alone. Together
% they use 9.7536 + 2.64747 = 12.40107%, over the duty cycle limit, so both get a no
% and the reason gives that total. At the base rate of one status message
% every 5 s the total is 4.59819% and both get a yes with an empty reason.
base_results = link_budget(make_link_inputs());
inputs = make_link_inputs();
inputs.status.messages_per_s.value = 1;

results = link_budget(inputs);

verifyLessThan(testCase, results.status.duty_cycle_ratio, 0.1);
verifyLessThan(testCase, results.science_numbers.duty_cycle_ratio, 0.1);
verifyTrue(testCase, base_results.status.ok);
verifyTrue(testCase, base_results.science_numbers.ok);
verifyEqual(testCase, base_results.status.reason, "");
for job = ["status" "science_numbers"]
    verifyFalse(testCase, results.(job).ok, job);
    numbers = str2double(regexp(results.(job).reason, "[\d.]+(?=%)", "match"));
    verifyEqual(testCase, numbers, [12.40107 10], "AbsTol", 0.005, job);
end
end

function testRoverMessageMustFitBetweenTwoDrivingMessages(testCase)
% A LoRa radio cannot listen while it sends, so a message from the rover
% must fit in the time between the end of one driving message and the
% start of the next. At 3 driving messages per second they start 1/3 s
% apart, and one takes 0.041216 s (hand calculation in
% testSendingTimeMatchesTheLoraFormula), so the gap is
%   1/3 - 0.041216 = 0.292117 s.
% A 200-byte science piece takes 0.317696 s, which does not fit: a no. A
% 50-byte status message takes 0.097536 s, which does fit: a yes. At the
% base 2 per second the gap is 0.5 - 0.041216 = 0.458784 s, so the same
% piece fits. AbsTol 1e-6 only covers the rounding of the hand values.
base_results = link_budget(make_link_inputs());
inputs = make_link_inputs();
inputs.driving.messages_per_s.value = 3;

results = link_budget(inputs);

verifyEqual(testCase, base_results.driving.gap_s, 0.458784, "AbsTol", 1e-6);
verifyEqual(testCase, results.driving.gap_s, 0.292117, "AbsTol", 1e-6);
verifyTrue(testCase, base_results.science_numbers.ok);
verifyTrue(testCase, results.status.ok);
verifyFalse(testCase, results.science_numbers.ok);
times_ms = str2double(regexp(results.science_numbers.reason, "[\d.]+(?= ms)", "match"));
verifyEqual(testCase, times_ms, [317.70 292.12], "AbsTol", 0.005);
end

function testRoverJobsGetNoForAWeakSignalFromTheRover(testCase)
% A station sensitivity of -50 dBm leaves a margin of about -1 dB for the
% jobs the rover sends (received power -51.2 dBm, hand calculation in
% testStatusMarginUsesTheRoverTransmitterAndTheStationReceiver). Both
% rover jobs get a no with a margin reason, while driving, which the rover
% receives with its own sensitivity, stays a yes.
inputs = make_link_inputs();
inputs.station.sensitivity_dbm.value = -50;

results = link_budget(inputs);

verifyTrue(testCase, results.driving.ok);
for job = ["status" "science_numbers"]
    verifyFalse(testCase, results.(job).ok, job);
    verifySubstring(testCase, results.(job).reason, "Margin");
    verifyFalse(testCase, contains(results.(job).reason, "Duty cycle"));
end
end

function testPhotoGetsItsOwnNoAndDoesNotChangeTheRequiredJobs(testCase)
% The photo is checked as if it were added to the required jobs of the
% rover. 100000 bytes in 200-byte pieces are 500 pieces of 0.317696 s
% (hand calculation in testSendingTimeMatchesTheLoraFormula) within 60 s:
%   500 * 0.317696 / 60 = 158.848 / 60 = 2.647467 of every second.
% With the required jobs of the rover (0.0459819, testDutyCycleTotalOfEachEnd)
% that is 2.693449, 269.34% of the time, far over the 10% duty cycle limit, so the
% photo gets a no (the reason is in
% testPhotoReasonSaysHowLongItTakesNextToTheRequiredJobs). The required
% jobs keep their yes and the rover's required total stays 0.0459819,
% because the photo is never added to them. AbsTol 1e-6 covers the
% rounding of the hand values.
results = link_budget(make_link_inputs());

verifyEqual(testCase, results.science_photo.piece_count, 500);
verifyEqual(testCase, results.science_photo.duty_cycle_ratio, 2.647467, "AbsTol", 1e-6);
verifyFalse(testCase, results.science_photo.ok);
verifyTrue(testCase, results.status.ok);
verifyTrue(testCase, results.science_numbers.ok);
verifyEqual(testCase, results.rover_duty_cycle_ratio, 0.0459819, "AbsTol", 1e-6);
verifyEqual(testCase, results.science_photo.end_duty_cycle_ratio, 2.693449, "AbsTol", 1e-6);
verifyEqual(testCase, results.status.end_duty_cycle_ratio, 0.0459819, "AbsTol", 1e-6);
verifyEqual(testCase, results.driving.end_duty_cycle_ratio, 0.082432, "AbsTol", 1e-6);
for job = ["science_numbers" "science_photo" "video"]
    verifyEqual(testCase, results.(job).margin_db, results.status.margin_db, job);
end
end

function testSmallPhotoGetsAYes(testCase)
% A 400-byte photo is 2 pieces of 0.317696 s (hand calculation in
% testSendingTimeMatchesTheLoraFormula) within 60 s: 2 * 0.317696 / 60 =
% 0.0105899. With the required jobs of the rover (0.0459819) that is
% 0.0565718, 5.66% of the time, under the 10% duty cycle limit, and the margin is
% fine, so the photo gets a yes with an empty reason.
% AbsTol 1e-6 only covers the rounding of the hand values.
inputs = make_link_inputs();
inputs.science_photo.total_bytes.value = 400;

results = link_budget(inputs);

verifyEqual(testCase, results.science_photo.duty_cycle_ratio, 0.0105899, "AbsTol", 1e-6);
verifyTrue(testCase, results.science_photo.ok);
verifyEqual(testCase, results.science_photo.reason, "");
end

function testVideoGetsItsOwnNoAndDoesNotChangeTheRequiredJobs(testCase)
% 5 Mbit/s is 5e6 / 8 = 625000 bytes per second, which is 625000 / 200 =
% 3125 pieces of 200 bytes per second. Each takes 0.317696 s (hand
% calculation in testSendingTimeMatchesTheLoraFormula), so the radio would
% have to send for 3125 * 0.317696 = 992.8 s of every second: a duty cycle
% of 99280%. With the required jobs of the rover (0.0459819) it is
% 992.846. The video gets a no, and the required jobs keep their yes and
% their total (the reason is in
% testVideoReasonSaysLoraIsFarTooSlowAndAnotherRadioIsNeeded). AbsTol 1e-6
% covers the rounding of the hand values.
results = link_budget(make_link_inputs());

verifyEqual(testCase, results.video.duty_cycle_ratio, 992.8, "AbsTol", 1e-6);
verifyEqual(testCase, results.video.end_duty_cycle_ratio, 992.8459819, "AbsTol", 1e-6);
verifyEqual(testCase, results.science_numbers.end_duty_cycle_ratio, 0.0459819, "AbsTol", 1e-6);
verifyFalse(testCase, results.video.ok);
verifyTrue(testCase, results.status.ok);
verifyTrue(testCase, results.science_numbers.ok);
verifyEqual(testCase, results.rover_duty_cycle_ratio, 0.0459819, "AbsTol", 1e-6);
end

function testRequiredOkIsAYesOnlyWhenEveryRequiredJobIsAYes(testCase)
% Required jobs are driving, status and science numbers. At the base inputs
% all three are a yes (and photo and video are a no, which must not
% matter). One no among them, whichever it is, makes the whole answer a no.
% Each case breaks exactly one job:
%   driving: 16 bytes twice a second use 10.29% of the time
%       (testNoForDutyCycleGivesReasonWithBothNumbers); the rover jobs are
%       sent by the rover and keep their yes.
%   status and science numbers: a station sensitivity of -50 dBm leaves a
%       margin of about -1 dB for the rover's jobs only.
%   science numbers only: a 255-byte piece takes 0.399616 s (ceil(2056/28)
%       = 74 -> 390.25 symbols * 1.024 ms) but at 2.4 driving messages a
%       second the gap is 1/2.4 - 0.041216 = 0.375451 s, so it does not
%       fit; driving uses 2.4 * 0.041216 = 9.89% and stays a yes, and the
%       status message (0.097536 s) still fits.
base = link_budget(make_link_inputs());
verifyTrue(testCase, base.required_ok);
verifyFalse(testCase, base.science_photo.ok);
verifyFalse(testCase, base.video.ok);

driving = make_link_inputs();
driving.driving.message_bytes.value = 16;
rover_signal = make_link_inputs();
rover_signal.station.sensitivity_dbm.value = -50;
science = make_link_inputs();
science.science_numbers.piece_bytes.value = 255;
science.driving.messages_per_s.value = 2.4;
cases = {driving, [false true true]
         rover_signal, [true false false]
         science, [true true false]};

for k = 1:size(cases, 1)
    results = link_budget(cases{k, 1});
    verifyEqual(testCase, [results.driving.ok results.status.ok results.science_numbers.ok], ...
        cases{k, 2}, sprintf("case %d", k));
    verifyFalse(testCase, results.required_ok, sprintf("case %d", k));
end
end

function testPhotoAndVideoGetNoForAWeakSignalAndForAMessageThatDoesNotFitTheGap(testCase)
% The photo and the video are checked with the same three conditions as the
% required jobs, so each condition can be the reason for their no. At the base
% inputs only the duty cycle is: the reason names neither the margin nor
% the gap. A station sensitivity of -50 dBm leaves a margin of about -1 dB
% (testRoverJobsGetNoForAWeakSignalFromTheRover). At 3 driving messages a
% second the gap is 0.292117 s (testRoverMessageMustFitBetweenTwoDrivingMessages),
% shorter than the 0.317696 s of a 200-byte piece.
base = link_budget(make_link_inputs());
weak = make_link_inputs();
weak.station.sensitivity_dbm.value = -50;
busy = make_link_inputs();
busy.driving.messages_per_s.value = 3;

weak_results = link_budget(weak);
busy_results = link_budget(busy);

for job = ["science_photo" "video"]
    verifyFalse(testCase, contains(base.(job).reason, "Margin"), job);
    verifyFalse(testCase, contains(base.(job).reason, "fit between"), job);
    verifySubstring(testCase, weak_results.(job).reason, "Margin");
    verifySubstring(testCase, busy_results.(job).reason, "fit between two driving messages");
end
end

function testStatusGetsNoWhenItsMessageDoesNotFitTheGap(testCase)
% A 255-byte status message takes 0.399616 s (ceil(2056/28) = 74 -> 390.25
% symbols * 1.024 ms). At 2.4 driving messages a second the gap is
% 1/2.4 - 0.041216 = 0.375451 s, so it does not fit and the status gets a
% no. The status goes out every 10 s (0.1 per second), so the rover uses
% 0.1 * 0.399616 + 0.0264747 = 6.64% (science numbers: testScienceNumbersDutyCycle),
% under the duty cycle limit, and only the gap decides. The 200-byte science piece
% (0.317696 s) still fits and gets a yes, and so does driving
% (2.4 * 0.041216 = 9.89%).
inputs = make_link_inputs();
inputs.status.message_bytes.value = 255;
inputs.status.messages_per_s.value = 0.1;
inputs.driving.messages_per_s.value = 2.4;

results = link_budget(inputs);

verifyFalse(testCase, results.status.ok);
verifySubstring(testCase, results.status.reason, "fit between two driving messages");
verifyTrue(testCase, results.science_numbers.ok);
verifyTrue(testCase, results.driving.ok);
end

function testRoverJobWithEveryLimitBrokenGivesOneSentenceForEach(testCase)
% The help text promises one sentence for each condition that is broken. Break
% all three for the science numbers at once: a station sensitivity of
% -50 dBm (margin about -1 dB), one status message a second (the rover
% uses 9.7536% + 2.64747% = 12.40%, testStatusAndScienceNumbersFitAloneButNotTogether)
% and 3 driving messages a second (gap 0.292117 s against the 0.317696 s
% of a piece, testRoverMessageMustFitBetweenTwoDrivingMessages).
inputs = make_link_inputs();
inputs.station.sensitivity_dbm.value = -50;
inputs.status.messages_per_s.value = 1;
inputs.driving.messages_per_s.value = 3;

results = link_budget(inputs);

reason = results.science_numbers.reason;
verifyFalse(testCase, results.science_numbers.ok);
verifyNumElements(testCase, strfind(reason, "fit between two driving messages"), 1);
verifyNumElements(testCase, strfind(reason, "Margin"), 1);
verifyNumElements(testCase, strfind(reason, "Duty cycle"), 1);
end

function testPhotoYesDoesNotTurnARequiredNoIntoAYes(testCase)
% 16-byte driving messages twice a second use 10.2912% of the station's
% time (testNoForDutyCycleGivesReasonWithBothNumbers), so driving is a
% no and the required answer is a no. A 400-byte photo gets a yes on its
% own (testSmallPhotoGetsAYes), and that yes must not change the answer
% for the required jobs.
inputs = make_link_inputs();
inputs.driving.message_bytes.value = 16;
inputs.science_photo.total_bytes.value = 400;

results = link_budget(inputs);

verifyTrue(testCase, results.science_photo.ok);
verifyFalse(testCase, results.driving.ok);
verifyFalse(testCase, results.required_ok);
end

function testPhotoReasonSaysHowLongItTakesNextToTheRequiredJobs(testCase)
% The reason of the photo is a sentence a reader can use, not a percentage.
% 500 pieces of 0.317696 s are 158.848 s of sending. The required jobs of
% the rover use 0.0459819 of the time (testDutyCycleTotalOfEachEnd), so of
% the 0.10 that the law allows, 0.0540181 is left for the photo:
%   158.848 s / 0.0540181 = 2940.6 s = 49.0 minutes.
% The photo should reach the station within 60 s (the input within_s).
results = link_budget(make_link_inputs());

verifyFalse(testCase, results.science_photo.ok);
verifyEqual(testCase, results.science_photo.reason, ...
    "The photo should reach the station within 60 s, but next to the required jobs of the rover it takes about 49 minutes.");
end

function testVideoReasonSaysLoraIsFarTooSlowAndAnotherRadioIsNeeded(testCase)
% The video alone would use 3125 pieces * 0.317696 s = 992.8 s of every
% second (testVideoGetsItsOwnNoAndDoesNotChangeTheRequiredJobs), 99280% of
% the time against the 10% the law allows. That is not a matter of
% shaving a few percent, so the reason says it in words.
results = link_budget(make_link_inputs());

verifyFalse(testCase, results.video.ok);
verifyEqual(testCase, results.video.reason, ...
    "LoRa is far too slow for video, so the video needs another radio.");
end

function testSlowVideoThatFitsAloneIsNotCalledFarTooSlow(testCase)
% 350 bit/s is 350 / 1600 = 0.21875 pieces of 200 bytes per second, each
% 0.317696 s: 0.21875 * 0.317696 = 0.069496 of the time, 6.95%, under the
% 10% duty cycle limit on its own. With the required jobs of the rover (0.0459819)
% it is 0.115478, 11.55%, over the duty cycle limit. LoRa is not far too slow for
% that, so the reason gives the percentage.
inputs = make_link_inputs();
inputs.video.bits_per_s.value = 350;

results = link_budget(inputs);

verifyFalse(testCase, results.video.ok);
verifyEqual(testCase, results.video.reason, ...
    "Duty cycle 11.55% for the required jobs of the rover and the video together is above the allowed 10.00%.");
end

function testPhotoReasonSaysWhenTheRequiredJobsUseTheWholeLimit(testCase)
% One status message a second and the science numbers use 12.40% together
% (testStatusAndScienceNumbersFitAloneButNotTogether), more than the 10%
% allowed, so no time is left for the photo and no number of minutes
% exists. The reason says that instead.
inputs = make_link_inputs();
inputs.status.messages_per_s.value = 1;

results = link_budget(inputs);

verifyFalse(testCase, results.science_photo.ok);
verifyEqual(testCase, results.science_photo.reason, ...
    "The required jobs of the rover already use all of the allowed 10% of the time, so the photo cannot be sent next to them.");
end

function testShortPhotoTimeIsGivenInSecondsNotInMinutes(testCase)
% A 400-byte photo is 2 pieces of 0.317696 s = 0.635392 s of sending. Within
% 3 s that would be 21.18% of the time, over the duty cycle limit. Next to the
% required jobs (0.0459819) 0.0540181 is left, so it takes
% 0.635392 / 0.0540181 = 11.76 s. "About 0 minutes" would be wrong, so the
% reason gives seconds: 12.
inputs = make_link_inputs();
inputs.science_photo.total_bytes.value = 400;
inputs.science_photo.within_s.value = 3;

results = link_budget(inputs);

verifyFalse(testCase, results.science_photo.ok);
verifyEqual(testCase, results.science_photo.reason, ...
    "The photo should reach the station within 3 s, but next to the required jobs of the rover it takes about 12 seconds.");
end

function testRoverToStationLinesAreNamedForTheDirection(testCase)
% The lines of a direction belong to the whole direction, not to one job
% (issue #18, first steps). Rover to station with the base inputs: 21 - 1 =
% 20 dBm, rover gain 0 dBi and cable 1 dB, station gain 2 dBi and cable 1 dB.
results = link_budget(make_link_inputs());

lines = results.rover_to_station;

verifyEqual(testCase, [lines.weak_board_tx_power_dbm lines.rover_antenna_gain_dbi lines.rover_cable_loss_db ...
    lines.station_antenna_gain_dbi lines.station_cable_loss_db], [20 0 1 2 1]);
verifyFalse(testCase, isfield(results.status, "weak_board_tx_power_dbm"));
end

function testStationToRoverLinesAreNamedForTheDirection(testCase)
% As testRoverToStationLinesAreNamedForTheDirection, the other way: station
% 21 - 1 = 20 dBm, gain 2 dBi and cable 1 dB, rover gain 0 dBi and cable 1 dB.
results = link_budget(make_link_inputs());

lines = results.station_to_rover;

verifyEqual(testCase, [lines.weak_board_tx_power_dbm lines.station_antenna_gain_dbi lines.station_cable_loss_db ...
    lines.rover_antenna_gain_dbi lines.rover_cable_loss_db], [20 2 1 0 1]);
verifyFalse(testCase, isfield(results.driving, "weak_board_tx_power_dbm"));
end

function testBoardJustOverTheTeamPowerLimitIsLowered(testCase)
% The team power limit is the legal 29.15 dBm EIRP minus the 2 dB safety
% reserve = 27.15 dBm (issue #18). Station with 1 dB cable loss, 2 dBi gain
% and a tolerance of 1 dB: at a set power of 25.16 dBm the strong board has
% 25.16 + 1 - 1 + 2 = 27.16 dBm EIRP, just over. The power is lowered so
% that the strong board has 27.15 dBm EIRP; the weak board, used for the
% margin, then has 27.15 - 2*1 = 25.15 dBm EIRP, so it sends
% 25.15 + 1 - 2 = 24.15 dBm.
% In this and the other team power limit tests, AbsTol 1e-9 only covers floating
% point rounding: the hand values are exact sums.
inputs = make_link_inputs();
inputs.station.tx_power_dbm.value = 25.16;

lines = link_budget(inputs).station_to_rover;

verifyTrue(testCase, lines.power_lowered);
verifyEqual(testCase, lines.weak_board_tx_power_dbm, 24.15,"AbsTol", 1e-9);
end

function testEachEndIsCheckedOnItsOwn(testCase)
% Only the rover is over the team power limit: 30 + 1 - 1 + 0 = 30 dBm EIRP.
% Its weak board is set to 27.15 - 2*1 = 25.15 dBm EIRP, so 25.15 + 1 - 0 =
% 26.15 dBm at the board. The station (21 dBm, 23 dBm EIRP) keeps its
% 20 dBm.
inputs = make_link_inputs();
inputs.rover.tx_power_dbm.value = 30;

results = link_budget(inputs);

verifyTrue(testCase, results.rover_to_station.power_lowered);
verifyEqual(testCase, results.rover_to_station.weak_board_tx_power_dbm, 26.15,"AbsTol", 1e-9);
verifyFalse(testCase, results.station_to_rover.power_lowered);
verifyEqual(testCase, results.station_to_rover.weak_board_tx_power_dbm, 20, "AbsTol", 1e-9);
end

function testBoardJustUnderTheTeamPowerLimitIsNotLowered(testCase)
% As testBoardJustOverTheTeamPowerLimitIsLowered with 25.14 dBm: the strong
% board has 25.14 + 1 - 1 + 2 = 27.14 dBm EIRP, under the 27.15 of the team
% power limit, so only the weak board is taken: 24.14 dBm.
inputs = make_link_inputs();
inputs.station.tx_power_dbm.value = 25.14;

lines = link_budget(inputs).station_to_rover;

verifyFalse(testCase, lines.power_lowered);
verifyEqual(testCase, lines.weak_board_tx_power_dbm, 24.14,"AbsTol", 1e-9);
end

function testSetPowerOfAnEndThatIsNotLoweredIsTheInput(testCase)
% The station's strong board has 21 + 1 - 1 + 2 = 23 dBm EIRP and the
% rover's 21 + 1 - 1 + 0 = 21 dBm, both under the team power limit of
% 27.15 dBm, so both keep the set power of the input file, 21 dBm. AbsTol
% 1e-9 only covers floating point rounding.
results = link_budget(make_link_inputs());

verifyEqual(testCase, results.station_to_rover.set_power_dbm, 21, "AbsTol", 1e-9);
verifyEqual(testCase, results.rover_to_station.set_power_dbm, 21, "AbsTol", 1e-9);
end

function testReserveLowersABoardThatIsStillLegal(testCase)
% 26 + 1 - 1 + 2 = 28 dBm EIRP is under the legal power limit of 29.15 dBm
% but over the team power limit of 27.15 dBm, so the set power is lowered:
% the safety reserve works (issue #18). Without it the same board is left
% alone.
inputs = make_link_inputs();
inputs.station.tx_power_dbm.value = 26;
without_reserve = inputs;
without_reserve.link.safety_reserve_db.value = 0;

verifyTrue(testCase, link_budget(inputs).station_to_rover.power_lowered);
verifyFalse(testCase, link_budget(without_reserve).station_to_rover.power_lowered);
end

function testLoweredMarginUsesTheTeamPowerLimitMinusTwiceTheTolerance(testCase)
% A lowered end is set so that a strong board has the team power limit of
% 27.15 dBm EIRP;
% a weak one is two tolerances below that (issue #18). With a tolerance of
% 3 dB: 27.15 - 6 = 21.15 dBm EIRP. Then path loss (ITU-R P.525-5, constant
% 32.4, as in hand_received_dbm), rover 0 dBi and 1 dB cable, sensitivity
% -122 dBm. AbsTol 0.06 dB as in testMarginAtReferenceDistance.
inputs = make_link_inputs();
inputs.station.tx_power_dbm.value = 30;
inputs.station.tx_power_tolerance_db.value = 3;
Lbf_db = 32.4 + 20*log10(869.525) + 20*log10(0.100005);
expected_margin_db = 21.15 - Lbf_db + 0 - 1 - (-122);

results = link_budget(inputs);

verifyEqual(testCase, results.driving.margin_db, expected_margin_db, "AbsTol", 0.06);
end

function testMoreStationGainAtTheTeamPowerLimitHelpsOnlyRoverToStation(testCase)
% A station already at the team power limit (26 dBm, 28 dBm EIRP) cannot
% have a higher EIRP with a better antenna, so station to rover keeps its margin. The same
% antenna also receives: 3 dB more gain is 3 dB more margin from the rover.
base = make_link_inputs();
base.station.tx_power_dbm.value = 26;
better = base;
better.station.antenna_gain_dbi.value = 5;

base_results = link_budget(base);
better_results = link_budget(better);

verifyEqual(testCase, better_results.driving.margin_db - base_results.driving.margin_db, ...
    0, "AbsTol", 1e-9);
verifyEqual(testCase, better_results.status.margin_db - base_results.status.margin_db, ...
    3, "AbsTol", 1e-9);
end

function testDifferentSpreadingFactorBandwidthOrPreambleIsRejected(testCase)
% A receiver only hears a sender with the same spreading factor, bandwidth
% and preamble, so ends that differ describe a link that cannot exist. The
% error names the setting (issue #18).
for name = ["spreading_factor" "bandwidth_hz" "preamble_symbols"]
    inputs = make_link_inputs();
    inputs.rover_lora.(name).value = inputs.rover_lora.(name).value + 1;

    [error_id, message] = capture_error(@() link_budget(inputs));

    verifyEqual(testCase, error_id, "link_budget:differentSettings", name);
    verifySubstring(testCase, message, name);
end
end

function testEachEndSendsWithItsOwnCodingRate(testCase)
% The packet header tells the receiver which coding rate is used, so the
% ends may differ (issue #18). Station 4/5, rover 4/8. Semtech formula as
% in testSendingTimeMatchesTheLoraFormula, SF7, 125 kHz:
%   station, 10 bytes: 41.216 ms
%   rover, 50 bytes: ceil(416/28) = 15 -> 8 + 4.25 + 8 + 15*8 = 140.25
%       symbols * 1.024 ms = 143.616 ms
%   rover, 200 bytes: ceil(1616/28) = 58 -> 20.25 + 58*8 = 484.25 symbols
%       -> 495.872 ms
% AbsTol 1e-6 s only covers the rounding of the hand values.
inputs = make_link_inputs();
inputs.rover_lora.coding_rate_index.value = 4;

results = link_budget(inputs);

verifyEqual(testCase, results.driving.sending_time_s, 0.041216, "AbsTol", 1e-6);
verifyEqual(testCase, results.status.sending_time_s, 0.143616, "AbsTol", 1e-6);
verifyEqual(testCase, results.science_numbers.piece_sending_time_s, 0.495872, "AbsTol", 1e-6);
end

function testBoardNameIsTheOnlyTextValueAccepted(testCase)
% Each end has a board name, a text value with the unit "(text)" (issue
% #18). Text in any other input is rejected, also with that unit, and so is
% a blank board name or a number as a name.
inputs = make_link_inputs();
inputs.station.board = struct("value", "Board A", "unit", "(text)", ...
    "label", "assumed", "source", "test", "why", "test");

results = link_budget(inputs);

verifyTrue(testCase, results.required_ok);
for bad = {"   ", 7, ["A" "B"]}
    broken = inputs;
    broken.station.board.value = bad{1};
    verifyError(testCase, @() link_budget(broken), "link_budget:invalidInput");
end
other = inputs;
other.station.cable_loss_db.value = "1";
other.station.cable_loss_db.unit = "(text)";
verifyError(testCase, @() link_budget(other), "link_budget:invalidInput");
end

function testBoardExactlyAtTheTeamPowerLimitIsNotLowered(testCase)
% Only an end above the team power limit is lowered (issue #18). Rover with 0 dBi,
% 0.2 dB cable and 1 dB tolerance at 26.35 dBm: 26.35 + 1 - 0.2 = 27.15 dBm
% EIRP, exactly the team power limit, though not exactly in floating point.
inputs = make_link_inputs();
inputs.rover.tx_power_dbm.value = 26.35;
inputs.rover.cable_loss_db.value = 0.2;

results = link_budget(inputs);

verifyFalse(testCase, results.rover_to_station.power_lowered);
end

function testTodaysBoardsKeepBothMargins(testCase)
% The team power limit changes nothing for today's inputs (issue #18): both ends
% send 21 - 1 = 20 dBm. Rover to station has the same gains and losses as
% station to rover, so both margins are the hand value of
% testMarginAtReferenceDistance.
expected_margin_db = hand_received_dbm(32.4) - (-122);

results = link_budget(make_link_inputs());

verifyEqual(testCase, [results.station_to_rover.margin_db results.rover_to_station.margin_db], ...
    [expected_margin_db expected_margin_db], "AbsTol", 0.06);
end

function testDifferentBoardsGiveEachDirectionItsOwnResult(testCase)
% Rover board: 14 dBm (station 21) and sensitivity -130 dBm (station -122).
% Station to rover is received by the better rover: 8 dB more margin. Rover
% to station is sent with 7 dB less power: 7 dB less margin.
base = make_link_inputs();
other = base;
other.rover.tx_power_dbm.value = 14;
other.rover.sensitivity_dbm.value = -130;

base_results = link_budget(base);
results = link_budget(other);

verifyEqual(testCase, results.driving.margin_db - base_results.driving.margin_db, 8, "AbsTol", 1e-9);
verifyEqual(testCase, results.status.margin_db - base_results.status.margin_db, -7, "AbsTol", 1e-9);
end

function [error_id, message] = capture_error(fcn)
% Identifier and message of the error fcn raises, "" for both if none.
try
    fcn();
    error_id = "";
    message = "";
catch err
    error_id = string(err.identifier);
    message = string(err.message);
end
end

function received_dbm = hand_received_dbm(itu_constant_db)
% Hand calculation of the received power in dBm for the base inputs:
%   path sqrt(100^2 + (2-1)^2) = 100.005 m, ITU-R P.525-5 eq. (6) with the
%   constant itu_constant_db (32.4 as printed, 32.45 for the exact value),
%   transmit power 21 - 1 dBm, then 20 dBm + 2 dBi - 1 dB - Lbf + 0 dBi - 1 dB.
Lbf_db = itu_constant_db + 20*log10(869.525) + 20*log10(0.100005);
received_dbm = 20 + 2 - 1 - Lbf_db + 0 - 1;
end
