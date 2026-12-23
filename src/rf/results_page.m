function page = results_page(results)
%RESULTS_PAGE Text of the link budget results page.
%   page = RESULTS_PAGE(results) turns the results of link_budget into the
%   Markdown text of RESULTS.md. It calculates nothing and does not save:
%   scripts/write_results.m saves it.
%
%   Input:
%     results  the struct returned by link_budget
%   Output:
%     page     the Markdown text of the page (string). Numbers on the page
%              are in the units named in the text, and a duty cycle is
%              shown in percent.

arguments
    results (1,1) struct
end

inputs = results.inputs;
driving = results.driving;

rate_per_s = inputs.driving.messages_per_s.value;
rate_unit = "messages per second";
if rate_per_s == 1
    rate_unit = "message per second";
end

distance_m = inputs.link.ground_distance_m.value;
if results.required_ok
    answer = sprintf("**Yes: all required jobs work at %g m along the ground.**", distance_m);
else
    required_names = ["driving and stop" "status" "science numbers"];
    required_ok = [driving.ok results.status.ok results.science_numbers.ok];
    answer = sprintf("**No: at %g m along the ground, these required jobs do not work: %s.**", ...
        distance_m, join(required_names(~required_ok), ", "));
end
duty_sentence = sprintf("Duty cycle of the required jobs sent from the station: %.1f%%; from the rover: %.1f%%; at most %g%% is allowed for each end.", ...
    100 * results.station_duty_cycle_ratio, 100 * results.rover_duty_cycle_ratio, ...
    100 * inputs.link.duty_cycle_limit_ratio.value);
if isnan(driving.max_message_bytes)
    largest_sentence = "No driving message fits within the duty cycle limit.";
else
    largest_sentence = sprintf("Largest driving message that still fits at %g %s: %d bytes.", ...
        rate_per_s, rate_unit, driving.max_message_bytes);
end
next_sf = inputs.station_lora.spreading_factor.value + 1;
limit_percent = 100 * inputs.link.duty_cycle_limit_ratio.value;
if isnan(driving.duty_cycle_ratio_at_next_sf)
    slower_sentence = sprintf("Slower LoRa settings are left out: SF%g needs low data rate optimization, which is not modelled.", ...
        next_sf);
elseif driving.duty_cycle_ratio_at_next_sf > inputs.link.duty_cycle_limit_ratio.value
    slower_sentence = sprintf("Slower LoRa settings are left out: at SF%g, driving alone already breaks the %g%% duty cycle limit.", ...
        next_sf, limit_percent);
else
    slower_sentence = sprintf("Slower LoRa settings are left out: at SF%g, driving alone would use %.1f%% of the allowed %g%%; they are not calculated here.", ...
        next_sf, 100 * driving.duty_cycle_ratio_at_next_sf, limit_percent);
end
assumed_sentence = sprintf("The answer depends most on these assumed numbers: the distance of %g m, the required margin of %g dB, the driving message size of %g bytes and the driving message rate of %g %s. The table of assumed numbers below lists all of them.", ...
    distance_m, inputs.link.required_margin_db.value, inputs.driving.message_bytes.value, ...
    rate_per_s, rate_unit);

lines = [
    "Calculated, not yet tested outdoors"
    ""
    "**The legal power limit and the duty cycle limit come from the law and the ERC 2026 rules, and the 2027 rules are not out yet.**"
    ""
    answer
    ""
    lowered_sentences(results)
    job_table(results)
    ""
    duty_sentence + " " + largest_sentence + " " + assumed_sentence
    ""
    sprintf("Station: %s, rover: %s. Both are examples, not the final choice.", ...
        inputs.station.board.value, inputs.rover.board.value)
    ""
    "# Link budget results"
    ""
    "## Driving commands, station to rover"
    ""
    "| Line | Value | Unit |"
    "|---|---|---|"
    table_row("Transmit power, station (weak board)", results.station_to_rover.weak_board_tx_power_dbm, "dBm")
    table_row("Antenna gain, station", results.station_to_rover.station_antenna_gain_dbi, "dBi")
    table_row("Cable loss, station", results.station_to_rover.station_cable_loss_db, "dB")
    table_row("Free-space path loss", results.station_to_rover.fspl_db, "dB")
    table_row("Antenna gain, rover", results.station_to_rover.rover_antenna_gain_dbi, "dBi")
    table_row("Cable loss, rover", results.station_to_rover.rover_cable_loss_db, "dB")
    table_row("Received power", results.station_to_rover.received_power_dbm, "dBm")
    table_row("Receiver sensitivity, rover", inputs.rover.sensitivity_dbm.value, "dBm")
    table_row("Margin", results.station_to_rover.margin_db, "dB")
    power_limit_rows(results.station_to_rover, inputs.link.safety_reserve_db.value)
    ""
    "## Jobs from the rover, rover to station"
    ""
    "| Line | Value | Unit |"
    "|---|---|---|"
    table_row("Transmit power, rover (weak board)", results.rover_to_station.weak_board_tx_power_dbm, "dBm")
    table_row("Antenna gain, rover", results.rover_to_station.rover_antenna_gain_dbi, "dBi")
    table_row("Cable loss, rover", results.rover_to_station.rover_cable_loss_db, "dB")
    table_row("Free-space path loss", results.rover_to_station.fspl_db, "dB")
    table_row("Antenna gain, station", results.rover_to_station.station_antenna_gain_dbi, "dBi")
    table_row("Cable loss, station", results.rover_to_station.station_cable_loss_db, "dB")
    table_row("Received power", results.rover_to_station.received_power_dbm, "dBm")
    table_row("Receiver sensitivity, station", inputs.station.sensitivity_dbm.value, "dBm")
    table_row("Margin", results.rover_to_station.margin_db, "dB")
    power_limit_rows(results.rover_to_station, inputs.link.safety_reserve_db.value)
    ""
    "## Input numbers"
    input_sections(inputs)
    ""
    "## Safety reserves"
    ""
    "The answer keeps these reserves, so it depends on their sizes. We chose the first two sizes ourselves, and the tolerance comes from the datasheet."
    ""
    "| Reserve | Size | Guards against | If it is lowered |"
    "|---|---|---|---|"
    sprintf("| Required margin | %g dB | Losses that are not calculated, such as short drops. | A job gets a yes with a weaker signal, so the link can fail where this page says yes. |", ...
        inputs.link.required_margin_db.value)
    sprintf("| Safety reserve under the legal power limit | %g dB | Errors in the antenna gain and the cable loss. | An end may send a higher EIRP, so such an error can take it over the legal power limit. |", ...
        inputs.link.safety_reserve_db.value)
    sprintf("| Transmit power tolerance | station %g dB, rover %g dB | A board that sends more or less than its set power: the margin is calculated with a weak board, and the check against the team power limit uses a strong board. | The margin looks better than a weak board gives, and a strong board can go over the team power limit. |", ...
        inputs.station.tx_power_tolerance_db.value, inputs.rover.tx_power_tolerance_db.value)
    ""
    sprintf("The legal power limit (%g dBm EIRP) and the %g%% duty cycle limit are not safety reserves and cannot be relaxed.", ...
        inputs.link.legal_power_limit_dbm.value, 100 * inputs.link.duty_cycle_limit_ratio.value)
    ""
    "## Left out"
    ""
    "This page answers one question: do the required jobs (driving and stop, status and science numbers) work at the distance above, in an open field. It does not answer the following."
    ""
    "- Not calculated: the hill, short drops (fading), uneven ground and other teams' radios."
    "- The radio software that decides what is sent when."
    "- " + slower_sentence
    "- Added by later tickets: ground reflection, extra loss and the margin plot from 1 to 200 m."
    ];
page = join(lines, newline) + newline;
end

function lines = job_table(results)
%JOB_TABLE Markdown lines of the job table, one row per job.
%   lines = JOB_TABLE(results) returns the header and a row for each job:
%   driving and stop, status, science numbers, science photo and video, in
%   that order.
%
%   Input:
%     results  the struct returned by link_budget
%   Output:
%     lines    column of Markdown lines (strings). A row has the job, its
%              direction, whether it is required, the yes or no, the
%              margin (dB), the duty cycle of the job itself in percent
%              (not the total of its end) and the reason.
arguments
    results (1,1) struct
end
names = ["Driving and stop" "Status" "Science numbers" "Science photo" "Video"];
directions = ["station to rover" "rover to station" "rover to station" "rover to station" "rover to station"];
required = ["yes" "yes" "yes" "not known yet" "no, for comparison"];
fields = ["driving" "status" "science_numbers" "science_photo" "video"];
lines = [
    "| Job | Direction | Required | Works | Margin | Duty cycle | Reason |"
    "|---|---|---|---|---|---|---|"];
for k = 1:numel(names)
    job = results.(fields(k));
    lines(end+1, 1) = sprintf("| %s | %s | %s | %s | %.1f dB | %.1f%% | %s |", names(k), directions(k), ...
        required(k), yes_or_no(job.ok), job.margin_db, 100 * job.duty_cycle_ratio, job.reason); %#ok<AGROW>
end
end

function text = yes_or_no(flag)
%YES_OR_NO Turn a logical value into the word "yes" or "no".
%   text = YES_OR_NO(flag) returns "yes" for true and "no" for false.
%
%   Input:
%     flag  the value to turn into a word (logical scalar)
%   Output:
%     text  "yes" or "no" (string)
arguments
    flag (1,1) logical
end
text = "no";
if flag
    text = "yes";
end
end

function row = table_row(label, value, unit)
%TABLE_ROW One Markdown table row with a label, a value and a unit.
%   row = TABLE_ROW(label, value, unit) returns the three as the cells of
%   one row of a Markdown table.
%
%   Inputs:
%     label  name of the line (text)
%     value  number of the line, in the unit given by unit
%     unit   unit of the value, such as "dB" (text)
%   Output:
%     row    the Markdown table row (string), with the value to one
%            decimal
arguments
    label (1,1) string
    value (1,1) double
    unit (1,1) string
end
row = sprintf("| %s | %.1f | %s |", label, value, unit);
end

function lines = lowered_sentences(results)
%LOWERED_SENTENCES Markdown lines that say whose power was lowered.
%   lines = LOWERED_SENTENCES(results) returns one sentence and a blank line
%   for each end whose set power was lowered.
%
%   Input:
%     results  the struct returned by link_budget
%   Output:
%     lines    column of Markdown lines (strings), empty when nothing was
%              lowered
arguments
    results (1,1) struct
end
lines = strings(0, 1);
ends = ["station" "rover"];
directions = ["station_to_rover" "rover_to_station"];
for k = 1:2
    direction = results.(directions(k));
    board = results.inputs.(ends(k));
    if direction.power_lowered
        lines = [lines
            sprintf("The %s's set power was lowered from %g dBm to %g dBm, so that a strong board stays within the team power limit of %g dBm EIRP: the legal power limit of %g dBm EIRP minus our %g dB safety reserve.", ...
                ends(k), board.tx_power_dbm.value, direction.set_power_dbm, ...
                direction.team_power_limit_dbm, direction.legal_power_limit_dbm, ...
                results.inputs.link.safety_reserve_db.value)
            ""]; %#ok<AGROW>
    end
end
end

function lines = power_limit_rows(direction, safety_reserve_db)
%POWER_LIMIT_ROWS Markdown table rows on how close one end is to the team power limit.
%   lines = POWER_LIMIT_ROWS(direction, safety_reserve_db) returns the rows for the
%   radiated power (EIRP), the legal power limit, the team power limit and
%   the room left.
%
%   Inputs:
%     direction   results.station_to_rover or results.rover_to_station
%     safety_reserve_db  the safety reserve under the legal power limit (dB)
%   Output:
%     lines       column of four Markdown table rows (strings)
arguments
    direction (1,1) struct
    safety_reserve_db (1,1) double
end
% Two decimals, because one would round away the 29.15 and 27.15 dBm of the
% power limits.
lines = [
    sprintf("| Radiated power (EIRP), strong board | %.2f | dBm |", direction.eirp_dbm)
    sprintf("| Legal power limit (EIRP) | %.2f | dBm |", direction.legal_power_limit_dbm)
    sprintf("| Team power limit (EIRP, %g dB safety reserve) | %.2f | dBm |", safety_reserve_db, direction.team_power_limit_dbm)
    sprintf("| Room left (team power limit minus EIRP) | %.2f | dB |", direction.room_left_db)
    ];
end

function lines = input_sections(inputs)
%INPUT_SECTIONS Markdown lines of the input numbers, one section per label.
%   lines = INPUT_SECTIONS(inputs) returns one section for each number label
%   (assumed, rule, datasheet, calculated, measured) that some input has,
%   with a row for each input with that label.
%
%   Input:
%     inputs  the input struct kept in the results of link_budget. The
%             value of each input is in the unit named in its unit field.
%   Output:
%     lines   column of Markdown lines (strings). A row has the input name,
%             its value, its unit, its source and its why.
arguments
    inputs (1,1) struct
end
% The assumed numbers come first, because they are the ones to check.
labels = ["assumed" "rule" "datasheet" "calculated" "measured"];
lines = strings(0, 1);
for label = labels
    rows = strings(0, 1);
    for group = string(fieldnames(inputs))'
        for name = string(fieldnames(inputs.(group)))'
            entry = inputs.(group).(name);
            if string(entry.label) == label
                why = "";
                if isfield(entry, "why")
                    why = string(entry.why);
                end
                value = entry.value;
                if isnumeric(value)
                    value = sprintf("%.10g", value);
                end
                rows(end+1, 1) = sprintf("| %s.%s | %s | %s | %s | %s |", ...
                    group, name, value, string(entry.unit), string(entry.source), why); %#ok<AGROW>
            end
        end
    end
    if ~isempty(rows)
        lines = [lines
            ""
            "### " + label
            ""
            "| Input | Value | Unit | Source | Why |"
            "|---|---|---|---|---|"
            rows]; %#ok<AGROW>
    end
end
end
