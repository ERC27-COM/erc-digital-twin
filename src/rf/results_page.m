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

inputs = results.inputs;
driving = results.driving;

assumed_names = strings(1, 0);
for group = string(fieldnames(inputs))'
    for name = string(fieldnames(inputs.(group)))'
        if string(inputs.(group).(name).label) == "assumed"
            assumed_names(end+1) = group + "." + name; %#ok<AGROW>
        end
    end
end

if driving.ok
    verdict = "yes";
else
    verdict = "no";
end
answer = sprintf("Driving commands to the rover: %s. Margin %.1f dB at %g m along the ground; %.1f dB is required.", ...
    verdict, driving.margin_db, inputs.link.ground_distance_m.value, ...
    inputs.link.required_margin_db.value);
if ~driving.ok
    answer = answer + " " + driving.reason;
end
guesses = "The answer depends on these assumed numbers: " + join(assumed_names, ", ") + ".";

lines = [
    "Calculated, not yet tested outdoors"
    ""
    answer + " " + guesses
    ""
    "The Heltec WiFi LoRa 32 V3 is an example board, not the final choice."
    ""
    "# Link budget results"
    ];
page = join(lines, newline) + newline;
end
