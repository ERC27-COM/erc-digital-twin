function results = link_budget(inputs)
%LINK_BUDGET Radio link budget for the jobs between station and rover.
%   results = LINK_BUDGET(inputs) calculates the received power, the margin
%   and the duty cycle for the driving commands sent from the station to
%   the rover, and for the status, science numbers, science photo and video
%   sent from the rover to the station.
%
%   Input:
%     inputs   struct in the shape of config/link_inputs.json: the groups
%              link, station and rover, each holding inputs with the
%              fields value, unit, label and source, and why for an assumed
%              input. The groups also
%              include lora, driving, status, science_numbers,
%              science_photo and video.
%              Values are in the unit named by the suffix of the input name
%              (_m metres, _s seconds, _hz hertz, _dbm dBm, _db dB, _dbi
%              dBi, _ratio a dimensionless share from 0 to 1, _per_s a rate
%              in 1/s, bits_per_s a rate in bit/s); the other inputs of
%              lora and the jobs are counts (spreading_factor,
%              coding_rate_index, preamble_symbols) or sizes in bytes
%              (message_bytes, total_bytes, piece_bytes). The bandwidth_hz
%              of the lora group is in hertz, and within_s of the science
%              jobs is in seconds.
%   Output:
%     results  struct with the fields below. Each line gives the field,
%              its unit in brackets and what it means. A duty cycle ratio
%              is a dimensionless share of time: 1 is all the time, and
%              more than 1 means the job needs more time than there is
%              (the limit link.duty_cycle_limit_ratio is from 0 to 1).
%              A field that ends
%              in _dbm, _dbi, _db or _s is in dBm, dBi, dB or seconds.
%
%   Fields of results:
%     inputs                    copy of inputs
%     required_ok               (logical) true when all required jobs are a
%                               yes: the driving messages, the status and
%                               the science numbers. The photo and the
%                               video are not required and do not enter it.
%     station_duty_cycle_ratio  (ratio) duty cycle of all required jobs
%                               sent from the station: the driving messages
%     rover_duty_cycle_ratio    (ratio) duty cycle of all required jobs
%                               sent from the rover: the status and the
%                               science numbers added together. The photo
%                               and the video are never added to it.
%
%   Fields of results.driving, the commands sent from the station to the
%   rover:
%     sending_time_s            (s) sending time of one driving message
%     duty_cycle_ratio          (ratio) share of time spent sending the
%                               driving messages
%     duty_cycle_ratio_at_next_sf  (ratio) the same, one spreading factor
%                               slower; NaN where that setting is not
%                               modelled
%     max_message_bytes         (bytes) the largest driving message that
%                               keeps duty_cycle_ratio within the limit at
%                               the same message rate
%     gap_s                     (s) time between the end of one driving
%                               message and the start of the next. The rover
%                               cannot listen while it sends, so its
%                               messages must fit in that gap.
%     tx_power_dbm              (dBm) transmit power of the station, at the
%                               bad end of the datasheet tolerance
%     station_antenna_gain_dbi  (dBi) gain of the station antenna
%     station_cable_loss_db     (dB) cable loss at the station
%     fspl_db                   (dB) free-space path loss over the real path
%                               between the antennas, with their heights
%     rover_antenna_gain_dbi    (dBi) gain of the rover antenna
%     rover_cable_loss_db       (dB) cable loss at the rover
%     received_power_dbm        (dBm) power received by the rover
%     margin_db                 (dB) received power above the sensitivity
%                               of the rover
%     end_duty_cycle_ratio      (ratio) duty cycle of the end that sends
%                               the job, with the job counted in: the
%                               station total for driving
%     ok                        (logical) true when the job works
%     reason                    (text) "" for a yes; for a no one sentence
%                               for each limit that is broken
%
%   Fields of results.status, the status messages sent from the rover to
%   the station. The lines of the calculation are the same as for
%   results.driving, for the other direction:
%     tx_power_dbm              (dBm) transmit power of the rover, at the
%                               bad end of the datasheet tolerance
%     rover_antenna_gain_dbi    (dBi) gain of the rover antenna
%     rover_cable_loss_db       (dB) cable loss at the rover
%     fspl_db                   (dB) free-space path loss, the same both ways
%     station_antenna_gain_dbi  (dBi) gain of the station antenna
%     station_cable_loss_db     (dB) cable loss at the station
%     received_power_dbm        (dBm) power received by the station
%     margin_db                 (dB) margin of the direction rover to
%                               station, for the jobs the rover sends
%     sending_time_s            (s) sending time of one status message
%     duty_cycle_ratio          (ratio) share of time spent sending the
%                               status messages
%     end_duty_cycle_ratio      (ratio) the rover total for status
%     ok, reason                as for results.driving
%
%   Fields of results.science_numbers, the science numbers sent from the
%   rover to the station in pieces:
%     piece_count               (1) number of pieces the numbers are sent in
%     piece_sending_time_s      (s) sending time of one piece
%     duty_cycle_ratio          (ratio) share of time spent sending all
%                               pieces
%     margin_db                 (dB) margin of the rover to station direction
%     end_duty_cycle_ratio      (ratio) the rover total for science numbers
%     ok, reason                as for results.driving
%
%   Fields of results.science_photo, the photo sent from the rover to the
%   station in pieces. It is not a required job:
%     piece_count               (1) number of pieces the photo is sent in
%     duty_cycle_ratio          (ratio) share of time spent sending all
%                               pieces
%     margin_db                 (dB) margin of the rover to station direction
%     end_duty_cycle_ratio      (ratio) the rover total plus the photo
%     ok, reason                the answer as if the photo were added to the
%                               required jobs of the rover
%
%   Fields of results.video, a stream of video sent from the rover to the
%   station. It is not a required job:
%     duty_cycle_ratio          (ratio) share of time spent sending the video
%     margin_db                 (dB) margin of the rover to station direction
%     end_duty_cycle_ratio      (ratio) the rover total plus the video
%     ok, reason                the answer as if the video were added to the
%                               required jobs of the rover
%
%   An input that is missing, has no value, unit, label or source, or is
%   assumed without a why raises link_budget:invalidInput. So does a value
%   that is not one finite real number and a number label that is unknown.
%
%   Source: the structure of the budget and the answers for each job are
%   from the COM team link budget spec, GitHub issue 12. The duty cycle is
%   the time a transmitter is on divided by the observation period, as
%   defined in Commission Implementing Decision (EU) 2025/105, Annex (see
%   docs/references.md). The Decision's observation period is one hour;
%   here it is one second for a job sent at a steady rate, and within_s
%   for the science numbers and the photo, which is a stricter window.

% inputs must be one struct, not an array of structs or another type.
arguments
    inputs (1,1) struct
end

% Stop with link_budget:invalidInput if an input is missing or not
% explained, before any number is calculated from it.
check_inputs(inputs);

% Short names for the groups of inputs that describe the radio link.
link = inputs.link;
station = inputs.station;
rover = inputs.rover;

% Length of the real path between the two antennas (m). The distance in the
% inputs is along the ground, and the antennas are at different heights, so
% the path is the hypotenuse of the ground distance and the height
% difference. The radio waves travel straight, not along the ground.
height_difference_m = station.antenna_height_m.value - rover.antenna_height_m.value;
path_m = hypot(link.ground_distance_m.value, height_difference_m);
% Free-space path loss over that path (dB). The loss is the same in both
% directions.
path_loss_db = fspl_db(path_m, link.frequency_hz.value);

% Transmit power of the station (dBm) at the bad end of the datasheet
% tolerance: the nominal power minus the tolerance. The spec says to use the
% bad end of a tolerance, so that the answer holds for a weak board too.
tx_power_dbm = station.tx_power_dbm.value - station.tx_power_tolerance_db.value;
% Power received by the rover (dBm), the link budget in dB: start with the
% transmit power, add the station antenna gain, subtract the station cable
% loss and the path loss, add the rover antenna gain and subtract the rover
% cable loss.
received_dbm = tx_power_dbm + station.antenna_gain_dbi.value - station.cable_loss_db.value ...
    - path_loss_db + rover.antenna_gain_dbi.value - rover.cable_loss_db.value;

% Keep a copy of the inputs in the results, so that the results page can
% list the numbers that the answer came from.
results.inputs = inputs;
% Sending time (s) of one driving message, from its size and the LoRa
% settings.
results.driving.sending_time_s = sending_time_s(inputs.driving.message_bytes.value, inputs.lora);
% Duty cycle of the driving messages (ratio): their sending time times the
% number of messages per second.
results.driving.duty_cycle_ratio = duty_cycle_ratio(inputs.driving.message_bytes.value, ...
    inputs.lora, inputs.driving.messages_per_s.value);
% The same duty cycle one spreading factor slower, which the results page
% uses to say why slower settings are left out. It is NaN where that
% setting is not modelled.
results.driving.duty_cycle_ratio_at_next_sf = duty_cycle_ratio_at_next_sf( ...
    inputs.driving.message_bytes.value, inputs.lora, inputs.driving.messages_per_s.value);
% The largest driving message (bytes) that keeps the duty cycle within the
% limit at the same message rate.
results.driving.max_message_bytes = largest_message_bytes(inputs.lora, ...
    inputs.driving.messages_per_s.value, link.duty_cycle_limit_ratio.value);
% Each line of the driving link budget, so that the page shows where the
% signal goes. The margin (dB) is the received power above the sensitivity
% of the rover, the weakest signal it can receive.
results.driving.fspl_db = path_loss_db;
results.driving.tx_power_dbm = tx_power_dbm;
results.driving.station_cable_loss_db = station.cable_loss_db.value;
results.driving.station_antenna_gain_dbi = station.antenna_gain_dbi.value;
results.driving.rover_antenna_gain_dbi = rover.antenna_gain_dbi.value;
results.driving.rover_cable_loss_db = rover.cable_loss_db.value;
results.driving.received_power_dbm = received_dbm;
results.driving.margin_db = received_dbm - rover.sensitivity_dbm.value;
% The other direction, rover to station, for the jobs the rover sends. The
% rover transmits at the bad end of its datasheet tolerance and the station
% receives with station.sensitivity_dbm. The path loss is the same both
% ways. The link budget is the same as above with the two ends swapped.
rover_tx_power_dbm = rover.tx_power_dbm.value - rover.tx_power_tolerance_db.value;
rover_received_dbm = rover_tx_power_dbm ...
    + rover.antenna_gain_dbi.value - rover.cable_loss_db.value - path_loss_db ...
    + station.antenna_gain_dbi.value - station.cable_loss_db.value;
% Each line of the rover to station link budget, as for driving.
results.status.tx_power_dbm = rover_tx_power_dbm;
results.status.rover_antenna_gain_dbi = rover.antenna_gain_dbi.value;
results.status.rover_cable_loss_db = rover.cable_loss_db.value;
results.status.fspl_db = path_loss_db;
results.status.station_antenna_gain_dbi = station.antenna_gain_dbi.value;
results.status.station_cable_loss_db = station.cable_loss_db.value;
results.status.received_power_dbm = rover_received_dbm;
results.status.margin_db = rover_received_dbm - station.sensitivity_dbm.value;
% Sending time (s) and duty cycle (ratio) of the status message, from the
% status inputs message_bytes (bytes) and messages_per_s (1/s).
results.status.sending_time_s = sending_time_s(inputs.status.message_bytes.value, inputs.lora);
results.status.duty_cycle_ratio = duty_cycle_ratio(inputs.status.message_bytes.value, ...
    inputs.lora, inputs.status.messages_per_s.value);
% The science numbers and the photo are sent in pieces. For each, the number
% of pieces is total_bytes / piece_bytes rounded up, each counted at the
% full piece_bytes, and the duty cycle is the sending time of all pieces
% divided by within_s.
[results.science_numbers.piece_count, results.science_numbers.duty_cycle_ratio] = ...
    pieces_duty_cycle(inputs.science_numbers, inputs.lora);
[results.science_photo.piece_count, results.science_photo.duty_cycle_ratio] = ...
    pieces_duty_cycle(inputs.science_photo, inputs.lora);
% Duty cycle of the video (ratio). A stream of video.bits_per_s (bit/s)
% sent in pieces of video.piece_bytes (bytes) is bits_per_s / (8 * piece_bytes)
% pieces per second, each with its sending time.
video_pieces_per_s = inputs.video.bits_per_s.value / (8 * inputs.video.piece_bytes.value);
results.video.duty_cycle_ratio = duty_cycle_ratio(inputs.video.piece_bytes.value, ...
    inputs.lora, video_pieces_per_s);
% Duty cycle of all required jobs sent from each end (ratio). The station
% sends only the driving messages. The rover sends the status and the
% science numbers, added together. The photo and the video are not required
% jobs, so they are never added here.
results.station_duty_cycle_ratio = results.driving.duty_cycle_ratio;
results.rover_duty_cycle_ratio = results.status.duty_cycle_ratio ...
    + results.science_numbers.duty_cycle_ratio;
% Time between the end of one driving message and the start of the next
% (s): 1 / messages_per_s minus the sending time of one message. The rover
% cannot listen while it sends, so its messages must fit in this gap.
results.driving.gap_s = 1 / inputs.driving.messages_per_s.value - results.driving.sending_time_s;
% Sending time (s) of one piece of the science numbers.
results.science_numbers.piece_sending_time_s = sending_time_s( ...
    inputs.science_numbers.piece_bytes.value, inputs.lora);
% Answer for driving: yes when the margin is at least link.required_margin_db
% and the duty cycle of the station is at most link.duty_cycle_limit_ratio.
% Driving has no gap to fit, so its message time is 0 s against an
% infinite gap. The reason is "" for a yes, and for a no one sentence for
% each limit that is broken.
[results.driving.ok, results.driving.reason] = job_answer(results.driving.margin_db, ...
    results.station_duty_cycle_ratio, "", 0, Inf, link);
% Duty cycle of the end that sends each job (ratio), with the job counted in:
% the station total for driving, the rover total for status and science
% numbers, and the rover total plus the photo or the video.
results.driving.end_duty_cycle_ratio = results.station_duty_cycle_ratio;
results.status.end_duty_cycle_ratio = results.rover_duty_cycle_ratio;
results.science_numbers.end_duty_cycle_ratio = results.rover_duty_cycle_ratio;
results.science_photo.end_duty_cycle_ratio = results.rover_duty_cycle_ratio ...
    + results.science_photo.duty_cycle_ratio;
results.video.end_duty_cycle_ratio = results.rover_duty_cycle_ratio ...
    + results.video.duty_cycle_ratio;
% Every job the rover sends shares the rover to station margin.
for job = ["science_numbers" "science_photo" "video"]
    results.(job).margin_db = results.status.margin_db;
end
% Answers for the status and the science numbers: yes when the margin is at
% least link.required_margin_db, the duty cycle of the rover (status and
% science numbers together) is at most link.duty_cycle_limit_ratio, and one
% message of the job (the status message, one science piece) takes no
% longer to send than the gap between two driving messages. The reason is
% "" for a yes and for a no one sentence for each limit that is broken: the
% duty cycle sentence gives the total of the rover and the gap sentence
% gives the sending time and the gap in ms.
rover_subject = " for the status and science numbers together";
[results.status.ok, results.status.reason] = job_answer(results.status.margin_db, ...
    results.status.end_duty_cycle_ratio, rover_subject, results.status.sending_time_s, ...
    results.driving.gap_s, link);
[results.science_numbers.ok, results.science_numbers.reason] = job_answer( ...
    results.science_numbers.margin_db, results.science_numbers.end_duty_cycle_ratio, rover_subject, ...
    results.science_numbers.piece_sending_time_s, results.driving.gap_s, link);
% Answer for the photo, as if the photo were added to the required jobs of
% the rover: its margin, its sending time against the gap, and the duty
% cycle of the required jobs of the rover plus the photo against the limit.
% A broken duty cycle limit is explained in plain words: how long the photo
% takes next to the required jobs of the rover (seconds below 90 s, else
% minutes), or that the required jobs already use all of the limit. The
% photo takes the sending time of all pieces, which is its duty cycle times
% within_s. The answers of the required jobs do not change with the photo.
photo_sending_time_s = results.science_photo.duty_cycle_ratio * inputs.science_photo.within_s.value;
photo_sentence = photo_duty_cycle_sentence(photo_sending_time_s, inputs.science_photo.within_s.value, ...
    results.rover_duty_cycle_ratio, link.duty_cycle_limit_ratio.value);
[results.science_photo.ok, results.science_photo.reason] = job_answer( ...
    results.science_photo.margin_db, results.science_photo.end_duty_cycle_ratio, ...
    " for the required jobs of the rover and the photo together", ...
    sending_time_s(inputs.science_photo.piece_bytes.value, inputs.lora), results.driving.gap_s, link, ...
    DutyCycleSentence=photo_sentence);
% Answer for the video, in the same way as for the photo. Where the video
% alone breaks the duty cycle limit, its reason says that LoRa is far too
% slow for video and another radio is needed. The video is never added to
% the required jobs.
video_sentence = "";
if results.video.duty_cycle_ratio > link.duty_cycle_limit_ratio.value
    video_sentence = "LoRa is far too slow for video, so the video needs another radio.";
end
[results.video.ok, results.video.reason] = job_answer( ...
    results.video.margin_db, results.video.end_duty_cycle_ratio, ...
    " for the required jobs of the rover and the video together", ...
    sending_time_s(inputs.video.piece_bytes.value, inputs.lora), results.driving.gap_s, link, ...
    DutyCycleSentence=video_sentence);
% All required jobs work when the driving messages, the status and the
% science numbers are all a yes. The photo and the video do not enter.
results.required_ok = results.driving.ok && results.status.ok && results.science_numbers.ok;
end

function [piece_count, ratio] = pieces_duty_cycle(job, lora)
%PIECES_DUTY_CYCLE Pieces and duty cycle of a job sent in equal pieces.
%   [piece_count, ratio] = PIECES_DUTY_CYCLE(job, lora) calculates how many
%   pieces a job is sent in and the share of time spent sending them.
%
%   Inputs:
%     job          group of the inputs with total_bytes (bytes), within_s
%                  (s) and piece_bytes (bytes)
%     lora         the lora group of the inputs
%   Outputs:
%     piece_count  number of pieces (1): total_bytes / piece_bytes rounded up
%     ratio        duty cycle (dimensionless, 1 is all the time): all
%                  pieces, each counted at the full piece_bytes, times
%                  their sending time, divided by within_s
%
%   Source: the duty cycle is the time on divided by the observation period,
%   as in Commission Implementing Decision (EU) 2025/105, Annex (see
%   docs/references.md). Here the observation period is within_s, the
%   time the job should take, which is the project's choice and not the
%   one hour of the Decision.
arguments
    job (1,1) struct
    lora (1,1) struct
end
% The last piece may be only partly full, so round up to whole pieces.
piece_count = ceil(job.total_bytes.value / job.piece_bytes.value);
% Duty cycle: the sending time of all pieces, divided by the time the job
% should take. A partly full last piece is counted as a full one.
ratio = piece_count * sending_time_s(job.piece_bytes.value, lora) / job.within_s.value;
end

function sentence = photo_duty_cycle_sentence(photo_time_s, within_s, rover_ratio, limit_ratio)
%PHOTO_DUTY_CYCLE_SENTENCE Plain words for why the photo breaks the duty cycle limit.
%   sentence = PHOTO_DUTY_CYCLE_SENTENCE(photo_time_s, within_s,
%   rover_ratio, limit_ratio) says how long the photo takes at the duty
%   cycle that is left after the required jobs of the rover, or that
%   nothing is left.
%
%   Inputs:
%     photo_time_s  sending time of all pieces of the photo (s)
%     within_s      the time the photo should take (s)
%     rover_ratio   duty cycle of the required jobs of the rover
%                   (dimensionless, 1 is all the time)
%     limit_ratio   the legal duty cycle limit (0 to 1)
%   Output:
%     sentence      the sentence (text), in seconds below 90 s and else in
%                   minutes
%
%   The time is photo_time_s / (limit_ratio - rover_ratio): the photo must
%   fit in the part of the duty cycle that the required jobs leave over.
%   This is derived here, not taken from a source: sending photo_time_s
%   at a share left_ratio = limit_ratio - rover_ratio of the time takes
%   photo_time_s / left_ratio.
arguments
    photo_time_s (1,1) double
    within_s (1,1) double
    rover_ratio (1,1) double
    limit_ratio (1,1) double
end
% The part of the duty cycle that is left for the photo.
left_ratio = limit_ratio - rover_ratio;
% If nothing is left, the photo cannot be sent at all next to the required
% jobs, so say that instead of a time.
if left_ratio <= 0
    sentence = sprintf("The required jobs of the rover already use all of the allowed %g%% of the time, so the photo cannot be sent next to them.", ...
        100 * limit_ratio);
    return
end
% The time the photo takes when it can use only the part that is left: it
% needs photo_time_s of sending, and may send only left_ratio of the time.
time_s = photo_time_s / left_ratio;
% Write the time in seconds when it is short, else in minutes, so that the
% number stays easy to read.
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
%   [ok, reason] = JOB_ANSWER(margin_db, duty_cycle_ratio,
%   duty_cycle_subject, message_time_s, gap_s, link) checks the job against
%   the three limits: margin, duty cycle and the gap between driving
%   messages.
%
%   Inputs:
%     margin_db           margin of the job (dB)
%     duty_cycle_ratio    duty cycle of all required jobs sent from the same
%                         end (dimensionless, 1 is all the time)
%     duty_cycle_subject  words that say which jobs the duty cycle number
%                         covers (text, "" or starting with a space); added
%                         after "Duty cycle 12.40%" in the reason
%     message_time_s      sending time of the job's largest message (s)
%     gap_s               time between two driving messages (s); Inf for a
%                         job that has no gap to fit
%     link                the link group of the inputs, with
%                         required_margin_db (dB) and duty_cycle_limit_ratio
%                         (0 to 1)
%     options.DutyCycleSentence  sentence (text) that is the reason for a
%                         broken duty cycle limit instead of the one with
%                         the percentages; "" for the default
%   Outputs:
%     ok      true when margin_db is at least link.required_margin_db,
%             duty_cycle_ratio is at most link.duty_cycle_limit_ratio and
%             message_time_s is at most gap_s
%     reason  "" for a yes, and for a no one sentence for each limit that is
%             broken (text)
%
%   No equation is used.
arguments
    margin_db (1,1) double
    duty_cycle_ratio (1,1) double
    duty_cycle_subject (1,1) string
    message_time_s (1,1) double
    gap_s (1,1) double
    link (1,1) struct
    options.DutyCycleSentence (1,1) string = ""
end
% Check each of the three limits on its own, so that the reason can name
% every limit that is broken.
margin_ok = margin_db >= link.required_margin_db.value;
duty_cycle_ok = duty_cycle_ratio <= link.duty_cycle_limit_ratio.value;
fits_gap = message_time_s <= gap_s;
% The job works only if all three limits hold.
ok = margin_ok && duty_cycle_ok && fits_gap;
% Collect one sentence for each broken limit, with the times in ms and the
% percentages as the reader sees them.
reasons = strings(1, 0);
if ~fits_gap
    reasons(end+1) = sprintf("A message takes %.2f ms to send but only %.2f ms fit between two driving messages.", ...
        1e3 * message_time_s, 1e3 * gap_s);
end
if ~margin_ok
    reasons(end+1) = sprintf("Margin %.2f dB is below the required %.2f dB.", ...
        margin_db, link.required_margin_db.value);
end
% For a broken duty cycle limit, use the sentence given in the option if
% there is one, else the one with the percentages.
if ~duty_cycle_ok && options.DutyCycleSentence ~= ""
    reasons(end+1) = options.DutyCycleSentence;
elseif ~duty_cycle_ok
    reasons(end+1) = sprintf("Duty cycle %.2f%%%s is above the allowed %.2f%%.", ...
        100 * duty_cycle_ratio, duty_cycle_subject, 100 * link.duty_cycle_limit_ratio.value);
end
% Join the sentences into one text; the text is "" when no limit is broken.
reason = "";
if ~isempty(reasons)
    reason = join(reasons, " ");
end
end

function ratio = duty_cycle_ratio(message_bytes, lora, messages_per_s)
%DUTY_CYCLE_RATIO Share of time spent sending one kind of message.
%   ratio = DUTY_CYCLE_RATIO(message_bytes, lora, messages_per_s) calculates
%   the share of time the radio is on for one kind of message.
%
%   Inputs:
%     message_bytes   size of one message (bytes)
%     lora            the lora group of the inputs
%     messages_per_s  how many messages are sent in a second (1/s)
%   Output:
%     ratio           duty cycle (dimensionless, 1 is all the time)
%
%   Source: the duty cycle is the time on divided by the observation
%   period, as in Commission Implementing Decision (EU) 2025/105, Annex
%   (see docs/references.md). Here the observation period is one second
%   of messages sent at a steady rate (the Decision uses one hour), so it
%   is the sending time of one message (see sending_time_s, seconds)
%   times messages_per_s (1/s).
arguments
    message_bytes (1,1) double
    lora (1,1) struct
    messages_per_s (1,1) double
end
% Seconds of sending in each second: the sending time of one message times
% the number of messages per second.
ratio = sending_time_s(message_bytes, lora) * messages_per_s;
end

function ratio = duty_cycle_ratio_at_next_sf(message_bytes, lora, messages_per_s)
%DUTY_CYCLE_RATIO_AT_NEXT_SF Duty cycle one spreading factor slower.
%   ratio = DUTY_CYCLE_RATIO_AT_NEXT_SF(message_bytes, lora, messages_per_s)
%   calculates duty_cycle_ratio with the spreading factor raised by one and
%   everything else as given.
%
%   Inputs:
%     message_bytes   size of one message (bytes)
%     lora            the lora group of the inputs
%     messages_per_s  how many messages are sent in a second (1/s)
%   Output:
%     ratio           duty cycle (dimensionless, 1 is all the time); NaN
%                     where that setting is not modelled
%                     (link_budget:unsupportedSetting)
%
%   No equation is used.
arguments
    message_bytes (1,1) double
    lora (1,1) struct
    messages_per_s (1,1) double
end
% Raise the spreading factor by one. lora is a copy, so the caller's
% settings do not change.
lora.spreading_factor.value = lora.spreading_factor.value + 1;
% Calculate the duty cycle at the slower setting. If sending_time_s says
% that the setting is not modelled, answer NaN; any other error is passed on.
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
%   calculates the largest payload that can be sent messages_per_s times a
%   second with a duty cycle of at most limit_ratio.
%
%   Inputs:
%     lora            the lora group of the inputs, as for sending_time_s
%     messages_per_s  how many messages are sent in a second (1/s)
%     limit_ratio     the duty cycle limit (0 to 1)
%   Output:
%     bytes           the largest payload (bytes), or NaN if not even an
%                     empty message fits, but never more than 255 bytes
%
%   Source: 255 bytes is the largest LoRa payload of the SX1262
%   (Semtech SX1261/2 datasheet Rev 1.2, Table 13-68).
arguments
    lora (1,1) struct
    messages_per_s (1,1) double
    limit_ratio (1,1) double
end
% The largest payload the radio can send at all (bytes).
max_payload_bytes = 255;
% If even an empty message breaks the limit, no message fits.
if duty_cycle_ratio(0, lora, messages_per_s) > limit_ratio
    bytes = NaN;
    return
end
% Make the message one byte larger while it still fits the limit. The
% sending time grows with the size, so the first size that does not fit
% ends the search.
bytes = 0;
while bytes < max_payload_bytes && duty_cycle_ratio(bytes + 1, lora, messages_per_s) <= limit_ratio
    bytes = bytes + 1;
end
end

function check_inputs(inputs)
%CHECK_INPUTS Error if an input is missing or not explained.
%   CHECK_INPUTS(inputs) stops with an error if an input lacks a value,
%   unit, label or source, or if an assumed input lacks a why.
%
%   Input:
%     inputs  the struct given to link_budget. The values are in the units
%             named in the help text of link_budget.
%   Output:
%     none. link_budget:invalidInput is raised for a missing input, a
%     missing value, unit, label or source, a value that is not one finite
%     real number, a blank unit or source, an unknown number label, and an
%     assumed input without a why.
%
%   No equation is used.
arguments
    inputs (1,1) struct
end
% The inputs that the calculation reads, for each group.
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
% Every required input must be there, so that a missing one is named in the
% error instead of failing later in the calculation.
for group = string(fieldnames(required))'
    for name = required.(group)
        if ~isfield(inputs, group) || ~isfield(inputs.(group), name)
            error("link_budget:invalidInput", "Input %s.%s is missing.", group, name);
        end
    end
end
% Check every input in the file, also the ones the calculation does not
% read, so that no unexplained number reaches the results page.
for group = string(fieldnames(inputs))'
    for name = string(fieldnames(inputs.(group)))'
        entry = inputs.(group).(name);
        % Each input must say its value, unit, number label and source.
        for field = ["value" "unit" "label" "source"]
            if ~isfield(entry, field) || isempty(entry.(field))
                error("link_budget:invalidInput", ...
                    "Input %s.%s has no %s.", group, name, field);
            end
        end
        % The value must be one finite real number, not text, a list, a
        % complex number, Inf or NaN.
        if ~isnumeric(entry.value) || ~isscalar(entry.value) || ~isreal(entry.value) || ~isfinite(entry.value)
            error("link_budget:invalidInput", ...
                "Input %s.%s must have one finite real number as value.", group, name);
        end
        % A unit or source of only spaces says nothing, so it counts as
        % missing.
        for field = ["unit" "source"]
            if strlength(strip(string(entry.(field)))) == 0
                error("link_budget:invalidInput", ...
                    "Input %s.%s has a blank %s.", group, name, field);
            end
        end
        % The number label must be one of the five that the results page
        % groups the input numbers by.
        if ~ismember(string(entry.label), ["assumed" "datasheet" "rule" "calculated" "measured"])
            error("link_budget:invalidInput", ...
                "Input %s.%s has the unknown number label %s.", group, name, string(entry.label));
        end
        % The why is optional, so use an empty text where it is missing.
        why = "";
        if isfield(entry, "why") && ~isempty(entry.why)
            why = string(entry.why);
        end
        % An assumed number is a guess, so it must say why that guess was
        % made.
        if string(entry.label) == "assumed" && strlength(strip(why)) == 0
            error("link_budget:invalidInput", ...
                "Input %s.%s is assumed but has no why.", group, name);
        end
    end
end
end
