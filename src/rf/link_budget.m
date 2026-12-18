function results = link_budget(inputs)
%LINK_BUDGET Radio link budget for the jobs between station and rover.
%   results = LINK_BUDGET(inputs) calculates the received power, the margin
%   and the duty cycle for the driving commands sent from the station to
%   the rover, and for the status, science numbers, science photo and video
%   sent from the rover to the station.
%
%   inputs is a struct in the shape of config/link_inputs.json: the groups
%   link, station and rover, each holding inputs with the fields value,
%   unit, label, source and why. The groups also include lora, driving,
%   status, science_numbers, science_photo and video.
%   Values are in the unit named by the suffix of the input name (_m
%   metres, _s seconds, _hz hertz, _dbm dBm, _db dB, _dbi dBi, _ratio a
%   dimensionless share from 0 to 1, _per_s a rate in 1/s, bits_per_s a
%   rate in bit/s); the other inputs of lora and the jobs are counts
%   (spreading_factor, coding_rate_index, preamble_symbols) or sizes in
%   bytes (message_bytes, total_bytes, piece_bytes). The bandwidth_hz of
%   the lora group is in hertz, and within_s of the science jobs is in
%   seconds.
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
%   results.status.margin_db is the margin in dB of the other direction,
%   rover to station, for the jobs the rover sends: the rover transmits at
%   the bad end of its datasheet tolerance and the station receives with
%   station.sensitivity_dbm. The path loss is the same both ways. Its lines,
%   as for results.driving, are results.status.tx_power_dbm,
%   rover_antenna_gain_dbi, rover_cable_loss_db, fspl_db,
%   station_antenna_gain_dbi, station_cable_loss_db and
%   received_power_dbm, in dBm, dBi or dB as the name suffix says.
%   results.status.sending_time_s (seconds) and results.status.duty_cycle_ratio
%   (0 to 1) are those of the status message, from the status inputs
%   message_bytes (bytes) and messages_per_s (1/s).
%   results.science_numbers.piece_count is the number of pieces the science
%   numbers are sent in, total_bytes / piece_bytes (bytes) rounded up, each
%   counted at the full piece_bytes. duty_cycle_ratio (0 to 1) is the
%   sending time of all pieces divided by within_s (s).
%   results.station_duty_cycle_ratio and results.rover_duty_cycle_ratio (0
%   to 1) are the duty cycle of all required jobs sent from that end: the
%   driving messages for the station; the status and the science numbers
%   added together for the rover.
%   results.science_photo has the same piece_count and duty_cycle_ratio for
%   the photo, from the science_photo inputs. It is never added to
%   results.rover_duty_cycle_ratio. results.science_photo.ok is the answer
%   as if the photo were added to the required jobs of the rover: its
%   margin, its sending time against the gap, and the duty cycle of the
%   rover's required jobs plus the photo against the limit, with reason as
%   for the required jobs, except that a broken duty cycle limit is
%   explained in plain words: how long the photo takes next to the
%   required jobs of the rover (seconds below 90 s, else minutes), or that
%   the required jobs already use all of the limit. The answers of the
%   required jobs do not change with the photo.
%   results.video has duty_cycle_ratio (0 to 1), ok and reason in the same
%   way, for a stream of video.bits_per_s (bit/s) sent in pieces of
%   video.piece_bytes (bytes): bits_per_s / (8 * piece_bytes) pieces per
%   second, each with its sending time. It too is never added to the
%   required jobs. Where the video alone breaks the duty cycle limit, its
%   reason says that LoRa is far too slow for video and another radio is
%   needed.
%   Every job (driving, status, science_numbers, science_photo, video) also
%   has margin_db (dB, the margin of its direction; the rover's jobs share
%   the rover to station margin) and end_duty_cycle_ratio (0 to 1, the
%   duty cycle of the end that sends it with the job counted in: the
%   station total for driving, the rover total for status and science
%   numbers, and the rover total plus the photo or the video).
%   results.required_ok is true when all required jobs, which are the
%   driving messages, the status and the science numbers, are a yes. The
%   photo and the video are not required and do not enter it.
%   results.driving.gap_s (seconds) is the time between the end of one
%   driving message and the start of the next, 1 / messages_per_s minus
%   results.driving.sending_time_s. The rover cannot listen while it sends,
%   so its messages must fit in that gap.
%   results.science_numbers.piece_sending_time_s (seconds) is the sending
%   time of one piece.
%   results.status.ok and results.science_numbers.ok are true when
%   results.status.margin_db is at least link.required_margin_db,
%   results.rover_duty_cycle_ratio is at most link.duty_cycle_limit_ratio,
%   and one message of the job (the status message, one science piece)
%   takes no longer to send than results.driving.gap_s. reason is "" for a
%   yes and for a no one sentence for each limit that is broken, the duty
%   cycle sentence giving the total of the rover and the gap sentence
%   giving the sending time and the gap in ms.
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
rover_tx_power_dbm = rover.tx_power_dbm.value - rover.tx_power_tolerance_db.value;
rover_received_dbm = rover_tx_power_dbm ...
    + rover.antenna_gain_dbi.value - rover.cable_loss_db.value - path_loss_db ...
    + station.antenna_gain_dbi.value - station.cable_loss_db.value;
results.status.tx_power_dbm = rover_tx_power_dbm;
results.status.rover_antenna_gain_dbi = rover.antenna_gain_dbi.value;
results.status.rover_cable_loss_db = rover.cable_loss_db.value;
results.status.fspl_db = path_loss_db;
results.status.station_antenna_gain_dbi = station.antenna_gain_dbi.value;
results.status.station_cable_loss_db = station.cable_loss_db.value;
results.status.received_power_dbm = rover_received_dbm;
results.status.margin_db = rover_received_dbm - station.sensitivity_dbm.value;
results.status.sending_time_s = sending_time_s(inputs.status.message_bytes.value, inputs.lora);
results.status.duty_cycle_ratio = duty_cycle_ratio(inputs.status.message_bytes.value, ...
    inputs.lora, inputs.status.messages_per_s.value);
[results.science_numbers.piece_count, results.science_numbers.duty_cycle_ratio] = ...
    pieces_duty_cycle(inputs.science_numbers, inputs.lora);
[results.science_photo.piece_count, results.science_photo.duty_cycle_ratio] = ...
    pieces_duty_cycle(inputs.science_photo, inputs.lora);
video_pieces_per_s = inputs.video.bits_per_s.value / (8 * inputs.video.piece_bytes.value);
results.video.duty_cycle_ratio = duty_cycle_ratio(inputs.video.piece_bytes.value, ...
    inputs.lora, video_pieces_per_s);
results.station_duty_cycle_ratio = results.driving.duty_cycle_ratio;
results.rover_duty_cycle_ratio = results.status.duty_cycle_ratio ...
    + results.science_numbers.duty_cycle_ratio;
results.driving.gap_s = 1 / inputs.driving.messages_per_s.value - results.driving.sending_time_s;
results.science_numbers.piece_sending_time_s = sending_time_s( ...
    inputs.science_numbers.piece_bytes.value, inputs.lora);
[results.driving.ok, results.driving.reason] = job_answer(results.driving.margin_db, ...
    results.station_duty_cycle_ratio, "", 0, Inf, link);
results.driving.end_duty_cycle_ratio = results.station_duty_cycle_ratio;
results.status.end_duty_cycle_ratio = results.rover_duty_cycle_ratio;
results.science_numbers.end_duty_cycle_ratio = results.rover_duty_cycle_ratio;
results.science_photo.end_duty_cycle_ratio = results.rover_duty_cycle_ratio ...
    + results.science_photo.duty_cycle_ratio;
results.video.end_duty_cycle_ratio = results.rover_duty_cycle_ratio ...
    + results.video.duty_cycle_ratio;
for job = ["science_numbers" "science_photo" "video"]
    results.(job).margin_db = results.status.margin_db;
end
rover_subject = " for the status and science numbers together";
[results.status.ok, results.status.reason] = job_answer(results.status.margin_db, ...
    results.status.end_duty_cycle_ratio, rover_subject, results.status.sending_time_s, ...
    results.driving.gap_s, link);
[results.science_numbers.ok, results.science_numbers.reason] = job_answer( ...
    results.science_numbers.margin_db, results.science_numbers.end_duty_cycle_ratio, rover_subject, ...
    results.science_numbers.piece_sending_time_s, results.driving.gap_s, link);
photo_sending_time_s = results.science_photo.duty_cycle_ratio * inputs.science_photo.within_s.value;
photo_sentence = photo_duty_cycle_sentence(photo_sending_time_s, inputs.science_photo.within_s.value, ...
    results.rover_duty_cycle_ratio, link.duty_cycle_limit_ratio.value);
[results.science_photo.ok, results.science_photo.reason] = job_answer( ...
    results.science_photo.margin_db, results.science_photo.end_duty_cycle_ratio, ...
    " for the required jobs of the rover and the photo together", ...
    sending_time_s(inputs.science_photo.piece_bytes.value, inputs.lora), results.driving.gap_s, link, ...
    DutyCycleSentence=photo_sentence);
video_sentence = "";
if results.video.duty_cycle_ratio > link.duty_cycle_limit_ratio.value
    video_sentence = "LoRa is far too slow for video, so the video needs another radio.";
end
[results.video.ok, results.video.reason] = job_answer( ...
    results.video.margin_db, results.video.end_duty_cycle_ratio, ...
    " for the required jobs of the rover and the video together", ...
    sending_time_s(inputs.video.piece_bytes.value, inputs.lora), results.driving.gap_s, link, ...
    DutyCycleSentence=video_sentence);
results.required_ok = results.driving.ok && results.status.ok && results.science_numbers.ok;
end

function [piece_count, ratio] = pieces_duty_cycle(job, lora)
%PIECES_DUTY_CYCLE Pieces and duty cycle of a job sent in equal pieces.
%   [piece_count, ratio] = PIECES_DUTY_CYCLE(job, lora) returns the number of
%   pieces, total_bytes / piece_bytes (bytes) rounded up, and the duty
%   cycle (0 to 1): all pieces, each counted at the full piece_bytes,
%   times their sending time, divided by within_s (s). job is a group of
%   the inputs with total_bytes, within_s and piece_bytes; lora is the lora
%   group of the inputs.
arguments
    job (1,1) struct
    lora (1,1) struct
end
piece_count = ceil(job.total_bytes.value / job.piece_bytes.value);
ratio = piece_count * sending_time_s(job.piece_bytes.value, lora) / job.within_s.value;
end

function sentence = photo_duty_cycle_sentence(photo_time_s, within_s, rover_ratio, limit_ratio)
%PHOTO_DUTY_CYCLE_SENTENCE Plain words for why the photo breaks the duty cycle limit.
%   sentence = PHOTO_DUTY_CYCLE_SENTENCE(photo_time_s, within_s,
%   rover_ratio, limit_ratio) says how long the photo takes at the duty
%   cycle that is left after the required jobs of the rover, or that
%   nothing is left. photo_time_s is the sending time of all pieces of
%   the photo (seconds), within_s the time the photo should take (seconds),
%   rover_ratio the duty cycle of the required jobs of the rover and
%   limit_ratio the legal limit (both 0 to 1).
arguments
    photo_time_s (1,1) double
    within_s (1,1) double
    rover_ratio (1,1) double
    limit_ratio (1,1) double
end
left_ratio = limit_ratio - rover_ratio;
if left_ratio <= 0
    sentence = sprintf("The required jobs of the rover already use all of the allowed %g%% of the time, so the photo cannot be sent next to them.", ...
        100 * limit_ratio);
    return
end
time_s = photo_time_s / left_ratio;
if time_s < 90
    time_text = sprintf("%.0f seconds", time_s);
else
    time_text = sprintf("%.0f minutes", time_s / 60);
end
sentence = sprintf("The photo should reach the station within %g s, but next to the required jobs of the rover it takes about %s.", ...
    within_s, time_text);
end

function [ok, reason] = job_answer(margin_db, duty_cycle_ratio, duty_cycle_subject, ...
        message_time_s, gap_s, link, options)
%JOB_ANSWER Yes or no for one job, with the reason for a no.
%   [ok, reason] = JOB_ANSWER(margin_db, duty_cycle_ratio, duty_cycle_subject,
%   message_time_s, gap_s, link) is true when margin_db (dB) is at least
%   link.required_margin_db, duty_cycle_ratio (0 to 1, all required jobs
%   sent from the same end) is at most link.duty_cycle_limit_ratio, and
%   message_time_s (the sending time of the job's largest message, in
%   seconds) is at most gap_s (the time between two driving messages, in
%   seconds; Inf for a job that has no gap to fit). reason is "" for a yes
%   and for a no one sentence for each limit that is broken;
%   duty_cycle_subject (text, "" or starting with a space) is added after
%   "Duty cycle 12.40%" to say which jobs the number covers. With the
%   option DutyCycleSentence (text), that sentence is the reason for a
%   broken duty cycle limit instead of the one with the percentages.
arguments
    margin_db (1,1) double
    duty_cycle_ratio (1,1) double
    duty_cycle_subject (1,1) string
    message_time_s (1,1) double
    gap_s (1,1) double
    link (1,1) struct
    options.DutyCycleSentence (1,1) string = ""
end
margin_ok = margin_db >= link.required_margin_db.value;
duty_cycle_ok = duty_cycle_ratio <= link.duty_cycle_limit_ratio.value;
fits_gap = message_time_s <= gap_s;
ok = margin_ok && duty_cycle_ok && fits_gap;
reasons = strings(1, 0);
if ~fits_gap
    reasons(end+1) = sprintf("A message takes %.2f ms to send but only %.2f ms fit between two driving messages.", ...
        1e3 * message_time_s, 1e3 * gap_s);
end
if ~margin_ok
    reasons(end+1) = sprintf("Margin %.2f dB is below the required %.2f dB.", ...
        margin_db, link.required_margin_db.value);
end
if ~duty_cycle_ok && options.DutyCycleSentence ~= ""
    reasons(end+1) = options.DutyCycleSentence;
elseif ~duty_cycle_ok
    reasons(end+1) = sprintf("Duty cycle %.2f%%%s is above the allowed %.2f%%.", ...
        100 * duty_cycle_ratio, duty_cycle_subject, 100 * link.duty_cycle_limit_ratio.value);
end
reason = "";
if ~isempty(reasons)
    reason = join(reasons, " ");
end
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
    "status", ["message_bytes" "messages_per_s"], ...
    "science_numbers", ["total_bytes" "within_s" "piece_bytes"], ...
    "science_photo", ["total_bytes" "within_s" "piece_bytes"], ...
    "video", ["bits_per_s" "piece_bytes"], ...
    "station", ["tx_power_dbm" "tx_power_tolerance_db" "sensitivity_dbm" "antenna_gain_dbi" "cable_loss_db" "antenna_height_m"], ...
    "rover", ["tx_power_dbm" "tx_power_tolerance_db" "sensitivity_dbm" "antenna_gain_dbi" "cable_loss_db" "antenna_height_m"]);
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
