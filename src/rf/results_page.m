function page = results_page(results)
%RESULTS_PAGE Text of the link budget results page.
%   page = RESULTS_PAGE(results) writes the results of link_budget as the
%   Markdown text of RESULTS.md. It calculates nothing and does not save:
%   scripts/write_results.m saves it.
%
%   Input:
%     results  the struct returned by link_budget, with its inputs and
%              answers in the units named in the help text of link_budget
%   Output:
%     page     the Markdown text of the page (string). Numbers on the page
%              are in the units named in the text (dB, dBm, dBi, m, s, Hz,
%              bytes, bit/s, messages per second, ms for sending times in
%              a reason, and percent for the duty cycle, which link_budget
%              gives as a ratio, 1 being all the time). Apart from that conversion
%              for display, it only formats.
%
%   No equation is used.

% results must be one struct, as returned by link_budget.
arguments
    results (1,1) struct
end

% Short names for the two parts of results that are used most below.
inputs = results.inputs;
driving = results.driving;

% The driving message rate in words: "message" for exactly 1 per second,
% "messages" for any other rate, so that the sentences read correctly.
rate_per_s = inputs.driving.messages_per_s.value;
rate_unit = "messages per second";
if rate_per_s == 1
    rate_unit = "message per second";
end

% The headline answer: yes if all required jobs work at this distance,
% otherwise a no that names the required jobs that do not work.
distance_m = inputs.link.ground_distance_m.value;
if results.required_ok
    answer = sprintf("**Yes: all required jobs work at %g m along the ground.**", distance_m);
else
    required_names = ["driving and stop" "status" "science numbers"];
    required_ok = [driving.ok results.status.ok results.science_numbers.ok];
    answer = sprintf("**No: at %g m along the ground, these required jobs do not work: %s.**", ...
        distance_m, join(required_names(~required_ok), ", "));
end
% The duty cycle of each end, from a ratio to percent, next to the
% limit that is allowed for each end.
duty_sentence = sprintf("Duty cycle of the required jobs sent from the station: %.1f%%; from the rover: %.1f%%; at most %g%% is allowed for each end.", ...
    100 * results.station_duty_cycle_ratio, 100 * results.rover_duty_cycle_ratio, ...
    100 * inputs.link.duty_cycle_limit_ratio.value);
% How large a driving message can be: NaN means that not even an empty
% message fits within the duty cycle limit.
if isnan(driving.max_message_bytes)
    largest_sentence = "No driving message fits within the duty cycle limit.";
else
    largest_sentence = sprintf("Largest driving message that still fits at %g %s: %d bytes.", ...
        rate_per_s, rate_unit, driving.max_message_bytes);
end
% Say why the slower LoRa settings are left out. next_sf is the spreading
% factor one step slower and limit_percent the duty cycle limit in percent.
% Three cases: that setting is not modelled (NaN), driving alone already
% breaks the limit at that setting, or it would use part of the limit.
next_sf = inputs.lora.spreading_factor.value + 1;
limit_percent = 100 * inputs.link.duty_cycle_limit_ratio.value;
if isnan(driving.duty_cycle_ratio_at_next_sf)
    slower_sentence = sprintf("Slower LoRa settings are left out: SF%g needs low data rate optimization, which is not modelled.", ...
        next_sf);
elseif driving.duty_cycle_ratio_at_next_sf > inputs.link.duty_cycle_limit_ratio.value
    slower_sentence = sprintf("Slower LoRa settings are left out: at SF%g, driving alone already breaks the %g%% limit.", ...
        next_sf, limit_percent);
else
    slower_sentence = sprintf("Slower LoRa settings are left out: at SF%g, driving alone would use %.1f%% of the allowed %g%%; they are not calculated here.", ...
        next_sf, 100 * driving.duty_cycle_ratio_at_next_sf, limit_percent);
end
% Name the assumed numbers that the answer depends on most, with their
% values, so that a reader sees what to check first.
assumed_sentence = sprintf("The answer depends most on these assumed numbers: the distance of %g m, the required margin of %g dB, the driving message size of %g bytes and the driving message rate of %g %s. The table of assumed numbers below lists all of them.", ...
    distance_m, inputs.link.required_margin_db.value, inputs.driving.message_bytes.value, ...
    rate_per_s, rate_unit);

% The page, one line of Markdown for each row in the order of the page: the
% headline answer and the job table, the summary sentences, the tables of
% the driving and rover lines, the input numbers, and what is left out.
lines = [
    "Calculated, not yet tested outdoors"
    ""
    answer
    ""
    job_table(results)
    ""
    duty_sentence + " " + largest_sentence + " " + assumed_sentence
    ""
    "The Heltec WiFi LoRa 32 V3 is an example board, not the final choice."
    ""
    "# Link budget results"
    ""
    "## Driving commands, station to rover"
    ""
    "| Line | Value | Unit |"
    "|---|---|---|"
    table_row("Transmit power, station (bad end of tolerance)", driving.tx_power_dbm, "dBm")
    table_row("Antenna gain, station", driving.station_antenna_gain_dbi, "dBi")
    table_row("Cable loss, station", driving.station_cable_loss_db, "dB")
    table_row("Free-space path loss", driving.fspl_db, "dB")
    table_row("Antenna gain, rover", driving.rover_antenna_gain_dbi, "dBi")
    table_row("Cable loss, rover", driving.rover_cable_loss_db, "dB")
    table_row("Received power", driving.received_power_dbm, "dBm")
    table_row("Receiver sensitivity, rover", inputs.rover.sensitivity_dbm.value, "dBm")
    table_row("Margin", driving.margin_db, "dB")
    ""
    "## Jobs from the rover, rover to station"
    ""
    "| Line | Value | Unit |"
    "|---|---|---|"
    table_row("Transmit power, rover (bad end of tolerance)", results.status.tx_power_dbm, "dBm")
    table_row("Antenna gain, rover", results.status.rover_antenna_gain_dbi, "dBi")
    table_row("Cable loss, rover", results.status.rover_cable_loss_db, "dB")
    table_row("Free-space path loss", results.status.fspl_db, "dB")
    table_row("Antenna gain, station", results.status.station_antenna_gain_dbi, "dBi")
    table_row("Cable loss, station", results.status.station_cable_loss_db, "dB")
    table_row("Received power", results.status.received_power_dbm, "dBm")
    table_row("Receiver sensitivity, station", inputs.station.sensitivity_dbm.value, "dBm")
    table_row("Margin", results.status.margin_db, "dB")
    ""
    "## Input numbers"
    input_sections(inputs)
    ""
    "## Left out"
    ""
    "This page answers one question: do the required jobs (driving and stop, status and science numbers) work at the distance above, in an open field. It does not answer the following."
    ""
    "- Not calculated: the hill, short drops (fading), uneven ground and other teams' radios."
    "- The radio software that decides what is sent when."
    "- " + slower_sentence
    "- Added by later tickets: ground reflection, extra loss, the legal power limit, a check for different LoRa settings at the two ends, and the margin plot from 1 to 200 m."
    ];
% Put a line break between the lines and one at the end, so the saved
% file ends with a line break as text files should.
page = join(lines, newline) + newline;
end

function lines = job_table(results)
%JOB_TABLE Markdown lines of the job table, one row per job.
%   lines = JOB_TABLE(results) writes the header and a row for each job:
%   driving and stop, status, science numbers, science photo and video, in
%   that order.
%
%   Input:
%     results  the struct returned by link_budget
%   Output:
%     lines    column of Markdown lines (strings). Each row has the job,
%              its direction, whether it is required, the yes or no, the
%              margin (dB), its own duty cycle in percent (not the total
%              of its end) and the reason from link_budget.
%
%   The duty cycle is 100 times the ratio (1 is all the time) from
%   link_budget.
arguments
    results (1,1) struct
end
% The text of each column for each job, in the order of the rows: the name,
% the direction of the radio link, whether the job is required, and the
% name of the job in results.
names = ["Driving and stop" "Status" "Science numbers" "Science photo" "Video"];
directions = ["station to rover" "rover to station" "rover to station" "rover to station" "rover to station"];
required = ["yes" "yes" "yes" "not known yet" "no, for comparison"];
fields = ["driving" "status" "science_numbers" "science_photo" "video"];
% The header of the table and the line under it that Markdown needs.
lines = [
    "| Job | Direction | Required | Works | Margin | Duty cycle | Reason |"
    "|---|---|---|---|---|---|---|"];
% Add one row for each job, with the duty cycle converted to percent.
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
% Start from "no" and change it only when the flag is true.
text = "no";
if flag
    text = "yes";
end
end

function row = table_row(label, value, unit)
%TABLE_ROW One Markdown table row with a label, a value and a unit.
%   row = TABLE_ROW(label, value, unit) writes the three as the cells of
%   one row of a Markdown table.
%
%   Inputs:
%     label  name of the line (text)
%     value  number of the line, in the unit given by unit
%     unit   unit of the value, such as "dB" (text)
%   Output:
%     row    the Markdown table row (string), with the value to one
%            decimal.
arguments
    label (1,1) string
    value (1,1) double
    unit (1,1) string
end
% Put the three cells between bars, as Markdown tables need.
row = sprintf("| %s | %.1f | %s |", label, value, unit);
end

function lines = input_sections(inputs)
%INPUT_SECTIONS Markdown lines of the input numbers, one section per label.
%   lines = INPUT_SECTIONS(inputs) writes one section for each number label
%   (assumed, rule, datasheet, calculated, measured), with the assumed ones
%   first and a row for each input with that label.
%
%   Input:
%     inputs  the input struct kept in the results of link_budget. The
%             value of each input is in the unit named in its unit field.
%   Output:
%     lines   column of Markdown lines (strings). A row has the input
%             name, its value, its unit, its source and its why. A label
%             with no inputs gets no section.
arguments
    inputs (1,1) struct
end
% The labels in the order of the sections, with the assumed numbers first
% because they are the ones that need checking.
labels = ["assumed" "rule" "datasheet" "calculated" "measured"];
lines = strings(0, 1);
% Make one section for each label: first collect a row for each input that
% has the label, looking through every group of the inputs.
for label = labels
    rows = strings(0, 1);
    for group = string(fieldnames(inputs))'
        for name = string(fieldnames(inputs.(group)))'
            entry = inputs.(group).(name);
            if string(entry.label) == label
                % The why is only given for some inputs, so use an empty
                % text where it is missing.
                why = "";
                if isfield(entry, "why")
                    why = string(entry.why);
                end
                rows(end+1, 1) = sprintf("| %s.%s | %.10g | %s | %s | %s |", ...
                    group, name, entry.value, string(entry.unit), string(entry.source), why); %#ok<AGROW>
            end
        end
    end
    % Add the section (heading, table header and rows) only if some input
    % has this label.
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
