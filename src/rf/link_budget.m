function results = link_budget(inputs)
%LINK_BUDGET Radio link budget for driving commands, station to rover.
%   results = LINK_BUDGET(inputs) calculates the received power and the
%   margin for the driving commands sent from the station to the rover.
%
%   inputs is a struct in the shape of config/link_inputs.json: the groups
%   link, station and rover, each holding inputs with the fields value,
%   unit, label, source and why. The groups also include lora and driving.
%   Values are in the unit named by the suffix of the input name (_m
%   metres, _hz hertz, _dbm dBm, _db dB, _dbi dBi, _ratio a dimensionless
%   share from 0 to 1, _per_s a rate in 1/s); lora and driving inputs are
%   counts (spreading_factor, coding_rate_index, preamble_symbols,
%   message_bytes) or rates (messages_per_s, in 1/s). The bandwidth_hz of
%   the lora group is in hertz.
%
%   results.inputs is a copy of inputs. results.driving holds the lines of
%   the calculation, in dB, dBm, dBi or seconds as the name suffix says:
%   sending_time_s (sending time of one driving message), duty_cycle_ratio
%   (share of time spent sending the driving messages, 0 to 1),
%   duty_cycle_ratio_at_next_sf (the same one spreading factor slower, NaN
%   where that setting is not modelled),
%   max_message_bytes (the largest driving message, in bytes, that keeps
%   duty_cycle_ratio within the limit at the same message rate),
%   tx_power_dbm (transmit power at the bad end of the datasheet
%   tolerance), station_antenna_gain_dbi, station_cable_loss_db, fspl_db
%   (free-space path loss over the real path between the antennas, with
%   their heights), rover_antenna_gain_dbi, rover_cable_loss_db,
%   received_power_dbm and margin_db. ok is true when margin_db is at
%   least link.required_margin_db and duty_cycle_ratio is at most
%   link.duty_cycle_limit_ratio; reason is "" for a yes and for a no one
%   sentence for each limit that is broken.
%
%   An input that is missing, has no value, unit, label or source, or is
%   assumed without a why raises link_budget:invalidInput.

arguments
    inputs (1,1) struct
end

check_inputs(inputs);

link = inputs.link;
station = inputs.station;
rover = inputs.rover;

height_difference_m = station.antenna_height_m.value - rover.antenna_height_m.value;
path_m = hypot(link.ground_distance_m.value, height_difference_m);
path_loss_db = fspl_db(path_m, link.frequency_hz.value);

tx_power_dbm = station.tx_power_dbm.value - station.tx_power_tolerance_db.value;
received_dbm = tx_power_dbm + station.antenna_gain_dbi.value - station.cable_loss_db.value ...
    - path_loss_db + rover.antenna_gain_dbi.value - rover.cable_loss_db.value;

results.inputs = inputs;
results.driving.sending_time_s = sending_time_s(inputs.driving.message_bytes.value, inputs.lora);
results.driving.duty_cycle_ratio = duty_cycle_ratio(inputs.driving.message_bytes.value, ...
    inputs.lora, inputs.driving.messages_per_s.value);
results.driving.duty_cycle_ratio_at_next_sf = duty_cycle_ratio_at_next_sf( ...
    inputs.driving.message_bytes.value, inputs.lora, inputs.driving.messages_per_s.value);
results.driving.max_message_bytes = largest_message_bytes(inputs.lora, ...
    inputs.driving.messages_per_s.value, link.duty_cycle_limit_ratio.value);
results.driving.fspl_db = path_loss_db;
results.driving.tx_power_dbm = tx_power_dbm;
results.driving.station_cable_loss_db = station.cable_loss_db.value;
results.driving.station_antenna_gain_dbi = station.antenna_gain_dbi.value;
results.driving.rover_antenna_gain_dbi = rover.antenna_gain_dbi.value;
results.driving.rover_cable_loss_db = rover.cable_loss_db.value;
results.driving.received_power_dbm = received_dbm;
results.driving.margin_db = received_dbm - rover.sensitivity_dbm.value;
margin_ok = results.driving.margin_db >= link.required_margin_db.value;
duty_cycle_ok = results.driving.duty_cycle_ratio <= link.duty_cycle_limit_ratio.value;
results.driving.ok = margin_ok && duty_cycle_ok;
reasons = strings(1, 0);
if ~margin_ok
    reasons(end+1) = sprintf("Margin %.2f dB is below the required %.2f dB.", ...
        results.driving.margin_db, link.required_margin_db.value);
end
if ~duty_cycle_ok
    reasons(end+1) = sprintf("Duty cycle %.2f%% is above the allowed %.2f%%.", ...
        100 * results.driving.duty_cycle_ratio, 100 * link.duty_cycle_limit_ratio.value);
end
results.driving.reason = "";
if ~isempty(reasons)
    results.driving.reason = join(reasons, " ");
end
end

function time_s = sending_time_s(message_bytes, lora)
%SENDING_TIME_S Sending time of one LoRa message, in seconds.
%   time_s = SENDING_TIME_S(message_bytes, lora) returns the time on air of a
%   message of message_bytes bytes (payload only), by the equation in
%   section 6.1.4 of the Semtech SX1261/2 datasheet Rev 1.2, for a packet
%   with explicit header and payload CRC. lora is the lora group of the
%   inputs: spreading_factor (1), bandwidth_hz (Hz), coding_rate_index
%   (1 for 4/5 up to 4 for 4/8) and preamble_symbols (symbols). Low data
%   rate optimization is not modelled: a symbol time of 16.38 ms or more,
%   where the datasheet recommends it, raises link_budget:unsupportedSetting.
%   So does a spreading factor below 7, which has its own equation.
arguments
    message_bytes (1,1) double
    lora (1,1) struct
end
sf = lora.spreading_factor.value;
if sf < 7
    error("link_budget:unsupportedSetting", ...
        "Spreading factor %g is not modelled; the equation here is for SF7 and up.", sf);
end
cr = lora.coding_rate_index.value;
crc_bits = 16;
header_symbols = 20;
symbol_time_s = 2^sf / lora.bandwidth_hz.value;
if symbol_time_s >= 16.38e-3
    error("link_budget:unsupportedSetting", ...
        "The symbol time %.2f ms needs low data rate optimization, which is not modelled.", ...
        1e3 * symbol_time_s);
end
payload_symbols = ceil(max(8*message_bytes + crc_bits - 4*sf + 8 + header_symbols, 0) / (4*sf)) * (cr + 4);
symbols = lora.preamble_symbols.value + 4.25 + 8 + payload_symbols;
time_s = symbols * symbol_time_s;
end

function ratio = duty_cycle_ratio(message_bytes, lora, messages_per_s)
%DUTY_CYCLE_RATIO Share of time spent sending one kind of message, 0 to 1.
%   ratio = DUTY_CYCLE_RATIO(message_bytes, lora, messages_per_s) is the
%   sending time of one message of message_bytes bytes (see sending_time_s,
%   seconds) times messages_per_s (1/s). lora is the lora group of the
%   inputs. The result is dimensionless.
arguments
    message_bytes (1,1) double
    lora (1,1) struct
    messages_per_s (1,1) double
end
ratio = sending_time_s(message_bytes, lora) * messages_per_s;
end

function ratio = duty_cycle_ratio_at_next_sf(message_bytes, lora, messages_per_s)
%DUTY_CYCLE_RATIO_AT_NEXT_SF Duty cycle one spreading factor slower, 0 to 1.
%   ratio = DUTY_CYCLE_RATIO_AT_NEXT_SF(message_bytes, lora, messages_per_s)
%   is duty_cycle_ratio with the spreading factor raised by one and
%   everything else as given (dimensionless). It is NaN where that setting
%   is not modelled (link_budget:unsupportedSetting).
arguments
    message_bytes (1,1) double
    lora (1,1) struct
    messages_per_s (1,1) double
end
lora.spreading_factor.value = lora.spreading_factor.value + 1;
try
    ratio = duty_cycle_ratio(message_bytes, lora, messages_per_s);
catch err
    if err.identifier ~= "link_budget:unsupportedSetting"
        rethrow(err);
    end
    ratio = NaN;
end
end

function bytes = largest_message_bytes(lora, messages_per_s, limit_ratio)
%LARGEST_MESSAGE_BYTES Largest message that keeps the duty cycle in the limit.
%   bytes = LARGEST_MESSAGE_BYTES(lora, messages_per_s, limit_ratio)
%   returns the largest payload, in bytes, that can be sent messages_per_s
%   times a second (1/s) with a duty cycle of at most limit_ratio (0 to 1),
%   or NaN if not even an empty message fits, but never more than 255
%   bytes, the largest LoRa payload of the SX1262
%   (datasheet Rev 1.2, Table 13-68). lora is the lora group of the
%   inputs, as for sending_time_s.
arguments
    lora (1,1) struct
    messages_per_s (1,1) double
    limit_ratio (1,1) double
end
max_payload_bytes = 255;
if duty_cycle_ratio(0, lora, messages_per_s) > limit_ratio
    bytes = NaN;
    return
end
bytes = 0;
while bytes < max_payload_bytes && duty_cycle_ratio(bytes + 1, lora, messages_per_s) <= limit_ratio
    bytes = bytes + 1;
end
end

function check_inputs(inputs)
%CHECK_INPUTS Error if an input lacks a value, unit, label or source,
%   or if an assumed input lacks a why. inputs is the struct given to
%   link_budget; nothing is returned.
arguments
    inputs (1,1) struct
end
required = struct( ...
    "link", ["ground_distance_m" "frequency_hz" "required_margin_db" "duty_cycle_limit_ratio"], ...
    "lora", ["spreading_factor" "bandwidth_hz" "coding_rate_index" "preamble_symbols"], ...
    "driving", ["message_bytes" "messages_per_s"], ...
    "station", ["tx_power_dbm" "tx_power_tolerance_db" "antenna_gain_dbi" "cable_loss_db" "antenna_height_m"], ...
    "rover", ["sensitivity_dbm" "antenna_gain_dbi" "cable_loss_db" "antenna_height_m"]);
for group = string(fieldnames(required))'
    for name = required.(group)
        if ~isfield(inputs, group) || ~isfield(inputs.(group), name)
            error("link_budget:invalidInput", "Input %s.%s is missing.", group, name);
        end
    end
end
for group = string(fieldnames(inputs))'
    for name = string(fieldnames(inputs.(group)))'
        entry = inputs.(group).(name);
        for field = ["value" "unit" "label" "source"]
            if ~isfield(entry, field) || isempty(entry.(field))
                error("link_budget:invalidInput", ...
                    "Input %s.%s has no %s.", group, name, field);
            end
        end
        if ~isnumeric(entry.value) || ~isscalar(entry.value) || ~isreal(entry.value) || ~isfinite(entry.value)
            error("link_budget:invalidInput", ...
                "Input %s.%s must have one finite real number as value.", group, name);
        end
        for field = ["unit" "source"]
            if strlength(strip(string(entry.(field)))) == 0
                error("link_budget:invalidInput", ...
                    "Input %s.%s has a blank %s.", group, name, field);
            end
        end
        if ~ismember(string(entry.label), ["assumed" "datasheet" "rule" "calculated" "measured"])
            error("link_budget:invalidInput", ...
                "Input %s.%s has the unknown number label %s.", group, name, string(entry.label));
        end
        why = "";
        if isfield(entry, "why") && ~isempty(entry.why)
            why = string(entry.why);
        end
        if string(entry.label) == "assumed" && strlength(strip(why)) == 0
            error("link_budget:invalidInput", ...
                "Input %s.%s is assumed but has no why.", group, name);
        end
    end
end
end
