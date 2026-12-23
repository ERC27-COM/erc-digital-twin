function results = link_budget(inputs)
%LINK_BUDGET Radio link budget for the jobs between station and rover.
%   results = LINK_BUDGET(inputs) calculates the received power, the margin
%   and the duty cycle for the driving commands sent from the station to
%   the rover, and for the status, science numbers, science photo and video
%   sent from the rover to the station.
%
%   Input:
%     inputs   struct in the shape of config/link_inputs.json: the groups
%              link, station, rover, station_lora, rover_lora, driving, status,
%              science_numbers, science_photo and video, each holding
%              inputs with the fields value, unit, label and source, and
%              why for an assumed input.
%              station.board and rover.board are the board names (text,
%              unit "(text)"). Other values are in the unit named by the
%              suffix of the input name (_m metres, _s seconds, _hz hertz,
%              _dbm dBm, _db dB, _dbi dBi, _ratio a dimensionless share,
%              _per_s a rate in 1/s, bits_per_s a rate in bit/s); the other
%              inputs of the LoRa
%              groups and the jobs are counts (spreading_factor,
%              coding_rate_index, preamble_symbols) or sizes in bytes
%              (message_bytes, total_bytes, piece_bytes). within_s of the
%              science jobs is in seconds.
%   Output:
%     results  struct with the fields below, each with its unit in
%              brackets. A ratio is a dimensionless share of time: 1 is all
%              the time, and more than 1 means that the job needs more
%              time than there is.
%
%   Raises link_budget:invalidInput for an input that is missing or not
%   explained (see check_inputs), and link_budget:differentSettings when
%   spreading_factor, bandwidth_hz or preamble_symbols differ between
%   station_lora and rover_lora.
%
%   Fields of results:
%     inputs                    (struct) copy of inputs
%     required_ok               (logical) true when the required jobs, the
%                               driving messages, the status and the
%                               science numbers, are all a yes. The photo
%                               and the video are not required, and the
%                               answers of the required jobs do not change
%                               with them.
%     station_duty_cycle_ratio  (ratio) duty cycle of the required jobs
%                               sent from the station: the driving messages
%     rover_duty_cycle_ratio    (ratio) duty cycle of the required jobs
%                               sent from the rover: the status and the
%                               science numbers added together
%
%   Fields of each of results.driving, results.status,
%   results.science_numbers, results.science_photo and results.video:
%     margin_db                 (dB) received power above the sensitivity
%                               of the receiver, in the direction the job
%                               is sent. The jobs of the rover share one
%                               margin.
%     end_duty_cycle_ratio      (ratio) duty cycle of the end that sends the
%                               job, with the job counted in: the station
%                               total for driving, the rover total for
%                               status and science numbers, the rover total
%                               plus the photo or the video
%     ok                        (logical) true when the job works:
%                               margin_db is at least
%                               link.required_margin_db,
%                               end_duty_cycle_ratio is at most
%                               link.duty_cycle_limit_ratio, and one
%                               message of the job fits in
%                               results.driving.gap_s (driving has no gap
%                               to fit)
%     reason                    (text) "" for a yes; for a no one sentence
%                               for each condition that is broken
%
%   Fields of results.driving, the commands sent from the station to the
%   rover:
%     sending_time_s            (s) sending time of one driving message
%     duty_cycle_ratio          (ratio) share of time spent sending the
%                               driving messages
%     duty_cycle_ratio_at_next_sf  (ratio) the same, one spreading factor
%                               slower
%     max_message_bytes         (bytes) the largest driving message that
%                               keeps duty_cycle_ratio within the duty
%                               cycle limit at the same message rate
%     gap_s                     (s) time between the end of one driving
%                               message and the start of the next
%
%   Fields of results.station_to_rover, the signal from the station to the
%   rover:
%     margin_db                 (dB) received power above the sensitivity
%                               of the rover
%     weak_board_tx_power_dbm   (dBm) transmit power of the weak board of the
%                               station
%     power_lowered             (logical) true when the EIRP of the strong
%                               board would be above the team power limit;
%                               the set power is then lowered until that EIRP
%                               is at the team power limit
%     set_power_dbm             (dBm) set power of the station, after any
%                               lowering
%     eirp_dbm                  (dBm) EIRP of the strong board
%     legal_power_limit_dbm     (dBm) legal power limit,
%                               link.legal_power_limit_dbm
%     team_power_limit_dbm      (dBm) team power limit: the legal power limit
%                               minus the safety reserve,
%                               link.safety_reserve_db
%     room_left_db              (dB) room left: team_power_limit_dbm minus
%                               eirp_dbm
%     station_antenna_gain_dbi  (dBi) gain of the station antenna
%     station_cable_loss_db     (dB) cable loss at the station
%     fspl_db                   (dB) free-space path loss over the real path
%                               between the antennas, with their heights
%     rover_antenna_gain_dbi    (dBi) gain of the rover antenna
%     rover_cable_loss_db       (dB) cable loss at the rover
%     received_power_dbm        (dBm) power received by the rover
%
%   Fields of results.status, the status messages sent from the rover to
%   the station:
%     sending_time_s            (s) sending time of one status message
%     duty_cycle_ratio          (ratio) share of time spent sending the
%                               status messages
%
%   Fields of results.rover_to_station, the signal from the rover to the
%   station, shared by all jobs the rover sends:
%     margin_db                 (dB) received power above the sensitivity
%                               of the station
%     weak_board_tx_power_dbm   (dBm) transmit power of the weak board of the
%                               rover
%     power_lowered             (logical) as for station_to_rover, for the
%                               rover
%     set_power_dbm, eirp_dbm, legal_power_limit_dbm, team_power_limit_dbm,
%     room_left_db              as for station_to_rover, for the rover
%     rover_antenna_gain_dbi    (dBi) gain of the rover antenna
%     rover_cable_loss_db       (dB) cable loss at the rover
%     fspl_db                   (dB) free-space path loss, as for driving
%     station_antenna_gain_dbi  (dBi) gain of the station antenna
%     station_cable_loss_db     (dB) cable loss at the station
%     received_power_dbm        (dBm) power received by the station
%
%   Fields of results.science_numbers, the science numbers sent from the
%   rover to the station in pieces:
%     piece_count               (1) number of pieces
%     piece_sending_time_s      (s) sending time of one piece
%     duty_cycle_ratio          (ratio) share of time spent sending all
%                               pieces
%
%   Fields of results.science_photo, the photo sent from the rover to the
%   station in pieces. Its ok and reason are the answer as if the photo
%   were added to the required jobs of the rover, and a broken duty cycle
%   limit is explained in plain words (see photo_duty_cycle_sentence):
%     piece_count               (1) number of pieces
%     duty_cycle_ratio          (ratio) share of time spent sending all
%                               pieces
%
%   Fields of results.video, a stream of video sent from the rover to the
%   station. Its ok and reason are the answer as if the video were added to
%   the required jobs of the rover. Where the video alone breaks the duty
%   cycle limit, its reason says that LoRa is far too slow for video:
%     duty_cycle_ratio          (ratio) share of time spent sending the
%                               video

arguments
    inputs (1,1) struct
end

check_inputs(inputs);

% A receiver only hears a sender with the same spreading factor, bandwidth
% and preamble.
for name = ["spreading_factor" "bandwidth_hz" "preamble_symbols"]
    if inputs.station_lora.(name).value ~= inputs.rover_lora.(name).value
        error("link_budget:differentSettings", ...
            "The station and the rover have a different %s, so they cannot hear each other.", name);
    end
end
% The coding rate may differ, because the packet header tells the receiver
% which one is used, so each end sends with its own settings.
station_lora = inputs.station_lora;
rover_lora = inputs.rover_lora;

link = inputs.link;
station = inputs.station;
rover = inputs.rover;

% The antennas are at different heights, so the radio path is longer than
% the distance along the ground.
height_difference_m = station.antenna_height_m.value - rover.antenna_height_m.value;
path_m = hypot(link.ground_distance_m.value, height_difference_m);
% The loss is the same in both directions, so the rover to station
% direction below uses it too.
path_loss_db = fspl_db(path_m, link.frequency_hz.value);

% The antenna gains and cable losses are assumed, so the safety reserve is
% there to keep an error in them from taking an end over the legal power
% limit (issue #18).
team_power_limit_dbm = link.legal_power_limit_dbm.value - link.safety_reserve_db.value;
[weak_board_tx_power_dbm, results.station_to_rover.power_lowered, eirp_dbm] = ...
    tx_power_within_team_power_limit(station, team_power_limit_dbm);
results.station_to_rover = add_power_limit_lines(results.station_to_rover, eirp_dbm, team_power_limit_dbm, link);
% The set power is one tolerance above what the weak board sends.
results.station_to_rover.set_power_dbm = weak_board_tx_power_dbm + station.tx_power_tolerance_db.value;
% Link budget as in the COM team link budget spec, GitHub issue 12: gains
% are added, and cable losses and path loss are subtracted.
received_dbm = weak_board_tx_power_dbm + station.antenna_gain_dbi.value - station.cable_loss_db.value ...
    - path_loss_db + rover.antenna_gain_dbi.value - rover.cable_loss_db.value;

results.inputs = inputs;
results.driving.sending_time_s = sending_time_s(inputs.driving.message_bytes.value, station_lora);
results.driving.duty_cycle_ratio = duty_cycle_ratio(inputs.driving.message_bytes.value, ...
    station_lora, inputs.driving.messages_per_s.value);
results.driving.duty_cycle_ratio_at_next_sf = duty_cycle_ratio_at_next_sf( ...
    inputs.driving.message_bytes.value, station_lora, inputs.driving.messages_per_s.value);
results.driving.max_message_bytes = largest_message_bytes(station_lora, ...
    inputs.driving.messages_per_s.value, link.duty_cycle_limit_ratio.value);
results.station_to_rover.fspl_db = path_loss_db;
results.station_to_rover.weak_board_tx_power_dbm = weak_board_tx_power_dbm;
results.station_to_rover.station_cable_loss_db = station.cable_loss_db.value;
results.station_to_rover.station_antenna_gain_dbi = station.antenna_gain_dbi.value;
results.station_to_rover.rover_antenna_gain_dbi = rover.antenna_gain_dbi.value;
results.station_to_rover.rover_cable_loss_db = rover.cable_loss_db.value;
results.station_to_rover.received_power_dbm = received_dbm;
results.station_to_rover.margin_db = received_dbm - rover.sensitivity_dbm.value;
results.driving.margin_db = results.station_to_rover.margin_db;
[rover_weak_board_tx_power_dbm, results.rover_to_station.power_lowered, rover_eirp_dbm] = ...
    tx_power_within_team_power_limit(rover, team_power_limit_dbm);
results.rover_to_station = add_power_limit_lines(results.rover_to_station, rover_eirp_dbm, team_power_limit_dbm, link);
results.rover_to_station.set_power_dbm = rover_weak_board_tx_power_dbm + rover.tx_power_tolerance_db.value;
rover_received_dbm = rover_weak_board_tx_power_dbm ...
    + rover.antenna_gain_dbi.value - rover.cable_loss_db.value - path_loss_db ...
    + station.antenna_gain_dbi.value - station.cable_loss_db.value;
results.rover_to_station.weak_board_tx_power_dbm = rover_weak_board_tx_power_dbm;
results.rover_to_station.rover_antenna_gain_dbi = rover.antenna_gain_dbi.value;
results.rover_to_station.rover_cable_loss_db = rover.cable_loss_db.value;
results.rover_to_station.fspl_db = path_loss_db;
results.rover_to_station.station_antenna_gain_dbi = station.antenna_gain_dbi.value;
results.rover_to_station.station_cable_loss_db = station.cable_loss_db.value;
results.rover_to_station.received_power_dbm = rover_received_dbm;
results.rover_to_station.margin_db = rover_received_dbm - station.sensitivity_dbm.value;
results.status.margin_db = results.rover_to_station.margin_db;
results.status.sending_time_s = sending_time_s(inputs.status.message_bytes.value, rover_lora);
results.status.duty_cycle_ratio = duty_cycle_ratio(inputs.status.message_bytes.value, ...
    rover_lora, inputs.status.messages_per_s.value);
[results.science_numbers.piece_count, results.science_numbers.duty_cycle_ratio] = ...
    pieces_duty_cycle(inputs.science_numbers, rover_lora);
[results.science_photo.piece_count, results.science_photo.duty_cycle_ratio] = ...
    pieces_duty_cycle(inputs.science_photo, rover_lora);
% A stream is treated as pieces sent at a steady rate, so that the video
% uses the same duty cycle calculation as the driving messages.
video_pieces_per_s = inputs.video.bits_per_s.value / (8 * inputs.video.piece_bytes.value);
results.video.duty_cycle_ratio = duty_cycle_ratio(inputs.video.piece_bytes.value, ...
    rover_lora, video_pieces_per_s);
results.station_duty_cycle_ratio = results.driving.duty_cycle_ratio;
results.rover_duty_cycle_ratio = results.status.duty_cycle_ratio ...
    + results.science_numbers.duty_cycle_ratio;
% The rover cannot listen while it sends, so each of its messages must fit
% in this gap between two driving messages.
results.driving.gap_s = 1 / inputs.driving.messages_per_s.value - results.driving.sending_time_s;
results.science_numbers.piece_sending_time_s = sending_time_s( ...
    inputs.science_numbers.piece_bytes.value, rover_lora);
% Driving has no gap to fit: the message time is 0 s against an infinite
% gap.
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
% The sending time of all pieces of the photo is its duty cycle times the
% time it should take, the inverse of pieces_duty_cycle.
photo_sending_time_s = results.science_photo.duty_cycle_ratio * inputs.science_photo.within_s.value;
photo_sentence = photo_duty_cycle_sentence(photo_sending_time_s, inputs.science_photo.within_s.value, ...
    results.rover_duty_cycle_ratio, link.duty_cycle_limit_ratio.value);
[results.science_photo.ok, results.science_photo.reason] = job_answer( ...
    results.science_photo.margin_db, results.science_photo.end_duty_cycle_ratio, ...
    " for the required jobs of the rover and the photo together", ...
    sending_time_s(inputs.science_photo.piece_bytes.value, rover_lora), results.driving.gap_s, link, ...
    DutyCycleSentence=photo_sentence);
video_sentence = "";
if results.video.duty_cycle_ratio > link.duty_cycle_limit_ratio.value
    video_sentence = "LoRa is far too slow for video, so the video needs another radio.";
end
[results.video.ok, results.video.reason] = job_answer( ...
    results.video.margin_db, results.video.end_duty_cycle_ratio, ...
    " for the required jobs of the rover and the video together", ...
    sending_time_s(inputs.video.piece_bytes.value, rover_lora), results.driving.gap_s, link, ...
    DutyCycleSentence=video_sentence);
results.required_ok = results.driving.ok && results.status.ok && results.science_numbers.ok;
end

function lines = add_power_limit_lines(lines, eirp_dbm, team_power_limit_dbm, link)
%ADD_POWER_LIMIT_LINES Add how close one end is to the team power limit.
%   lines = ADD_POWER_LIMIT_LINES(lines, eirp_dbm, team_power_limit_dbm, link)
%   adds the radiated power (EIRP), the two power limits and the room left to
%   the lines of a direction.
%
%   Inputs:
%     lines                 struct with the lines of one direction
%     eirp_dbm              EIRP of the strong board of the sending end (dBm)
%     team_power_limit_dbm  the team power limit (dBm EIRP)
%     link                  the link group of the inputs, with
%                           legal_power_limit_dbm (dBm)
%   Output:
%     lines  the same struct with eirp_dbm, legal_power_limit_dbm,
%            team_power_limit_dbm (dBm EIRP) and room_left_db (dB) added
arguments
    lines (1,1) struct
    eirp_dbm (1,1) double
    team_power_limit_dbm (1,1) double
    link (1,1) struct
end
lines.eirp_dbm = eirp_dbm;
lines.legal_power_limit_dbm = link.legal_power_limit_dbm.value;
lines.team_power_limit_dbm = team_power_limit_dbm;
% An end exactly at the team power limit is not lowered, but rounding can put
% it a hair above, which would show as -0.00 dB.
lines.room_left_db = max(team_power_limit_dbm - eirp_dbm, 0);
end

function [weak_board_tx_power_dbm, lowered, eirp_dbm] = tx_power_within_team_power_limit(board, team_power_limit_dbm)
%TX_POWER_WITHIN_TEAM_POWER_LIMIT Transmit power of one end within the team power limit.
%   [weak_board_tx_power_dbm, lowered, eirp_dbm] =
%   TX_POWER_WITHIN_TEAM_POWER_LIMIT(board, team_power_limit_dbm) returns
%   the power to calculate the margin with.
%
%   Inputs:
%     board                 group of the inputs for one end, with
%                           tx_power_dbm, tx_power_tolerance_db,
%                           cable_loss_db and antenna_gain_dbi
%     team_power_limit_dbm  the team power limit (dBm EIRP)
%   Outputs:
%     weak_board_tx_power_dbm  transmit power of the weak board (dBm)
%     lowered                  true when the set power was lowered to stay
%                              within the team power limit (logical)
%     eirp_dbm                 EIRP of the strong board, after any lowering
%                              (dBm)
arguments
    board (1,1) struct
    team_power_limit_dbm (1,1) double
end
tolerance_db = board.tx_power_tolerance_db.value;
gain_db = board.antenna_gain_dbi.value - board.cable_loss_db.value;
% The spec of the link budget (GitHub issue 12) says to calculate with the
% weak board, so that the answer holds for any board of the datasheet.
weak_board_tx_power_dbm = board.tx_power_dbm.value - tolerance_db;
% The team power limit must hold for a strong board too, and it sends two
% tolerances more than a weak one.
eirp_dbm = weak_board_tx_power_dbm + 2 * tolerance_db + gain_db;
% 1e-9 dB absorbs floating point rounding, so that a board exactly at the
% team power limit is not reported as lowered.
lowered = eirp_dbm > team_power_limit_dbm + 1e-9;
if lowered
    weak_board_tx_power_dbm = team_power_limit_dbm - 2 * tolerance_db - gain_db;
    eirp_dbm = team_power_limit_dbm;
end
end

function [piece_count, ratio] = pieces_duty_cycle(job, lora)
%PIECES_DUTY_CYCLE Pieces and duty cycle of a job sent in equal pieces.
%   [piece_count, ratio] = PIECES_DUTY_CYCLE(job, lora) returns how many
%   pieces a job is sent in and the share of time spent sending them.
%
%   Inputs:
%     job          group of the inputs with total_bytes (bytes), within_s
%                  (s) and piece_bytes (bytes)
%     lora         the LoRa settings of the sending end
%   Outputs:
%     piece_count  number of pieces (1)
%     ratio        duty cycle of the whole job (dimensionless)
arguments
    job (1,1) struct
    lora (1,1) struct
end
% The last piece is counted at the full piece_bytes, so that the duty cycle
% is not underestimated.
piece_count = ceil(job.total_bytes.value / job.piece_bytes.value);
% The job is sent once, within within_s, so that is the observation period
% (see duty_cycle_ratio). It is shorter than the one hour of the Decision,
% which makes the duty cycle limit stricter.
ratio = piece_count * sending_time_s(job.piece_bytes.value, lora) / job.within_s.value;
end

function sentence = photo_duty_cycle_sentence(photo_time_s, within_s, rover_ratio, duty_cycle_limit_ratio)
%PHOTO_DUTY_CYCLE_SENTENCE Plain words for why the photo breaks the duty cycle limit.
%   sentence = PHOTO_DUTY_CYCLE_SENTENCE(photo_time_s, within_s,
%   rover_ratio, duty_cycle_limit_ratio) says how long the photo takes at the duty
%   cycle that is left after the required jobs of the rover, or that
%   nothing is left.
%
%   Inputs:
%     photo_time_s  sending time of all pieces of the photo (s)
%     within_s      the time the photo should take (s)
%     rover_ratio   duty cycle of the required jobs of the rover
%                   (dimensionless)
%     duty_cycle_limit_ratio  the duty cycle limit (dimensionless)
%   Output:
%     sentence      the sentence (text). The time is in seconds below 90 s
%                   and else in minutes.
arguments
    photo_time_s (1,1) double
    within_s (1,1) double
    rover_ratio (1,1) double
    duty_cycle_limit_ratio (1,1) double
end
left_ratio = duty_cycle_limit_ratio - rover_ratio;
if left_ratio <= 0
    sentence = sprintf("The required jobs of the rover already use all of the allowed %g%% of the time, so the photo cannot be sent next to them.", ...
        100 * duty_cycle_limit_ratio);
    return
end
% The photo may use only left_ratio of the time, so sending for
% photo_time_s takes photo_time_s / left_ratio.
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
%   [ok, reason] = JOB_ANSWER(margin_db, duty_cycle_ratio,
%   duty_cycle_subject, message_time_s, gap_s, link) checks one job against
%   the conditions on margin, duty cycle and gap that link_budget describes
%   for ok.
%
%   Inputs:
%     margin_db           margin of the job (dB)
%     duty_cycle_ratio    duty cycle of all required jobs sent from the same
%                         end (dimensionless)
%     duty_cycle_subject  words that say which jobs the duty cycle number
%                         covers (text, "" or starting with a space); added
%                         after "Duty cycle 12.40%" in the reason
%     message_time_s      sending time of the job's largest message (s)
%     gap_s               time between two driving messages (s); Inf for a
%                         job that has no gap to fit
%     link                the link group of the inputs, with
%                         required_margin_db (dB) and duty_cycle_limit_ratio
%                         (dimensionless)
%     options.DutyCycleSentence  sentence (text) that is the reason for a
%                         broken duty cycle limit instead of the one with
%                         the percentages; "" for the default
%   Outputs:
%     ok      true when all three conditions hold (logical)
%     reason  "" for a yes, and for a no one sentence for each condition that is
%             broken (text)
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
%DUTY_CYCLE_RATIO Share of time spent sending one kind of message.
%   ratio = DUTY_CYCLE_RATIO(message_bytes, lora, messages_per_s) returns
%   the share of time the radio is on for one kind of message.
%
%   Inputs:
%     message_bytes   size of one message (bytes)
%     lora            the LoRa settings of the sending end
%     messages_per_s  how many messages are sent in a second (1/s)
%   Output:
%     ratio           duty cycle (dimensionless)
arguments
    message_bytes (1,1) double
    lora (1,1) struct
    messages_per_s (1,1) double
end
% The duty cycle is the time on divided by the observation period
% (Commission Implementing Decision (EU) 2025/105, Annex; see
% docs/references.md). At a steady rate the ratio is the same for any
% period, so one second is used, instead of the Decision's one hour.
ratio = sending_time_s(message_bytes, lora) * messages_per_s;
end

function ratio = duty_cycle_ratio_at_next_sf(message_bytes, lora, messages_per_s)
%DUTY_CYCLE_RATIO_AT_NEXT_SF Duty cycle one spreading factor slower.
%   ratio = DUTY_CYCLE_RATIO_AT_NEXT_SF(message_bytes, lora, messages_per_s)
%   returns duty_cycle_ratio with the spreading factor raised by one and
%   everything else as given.
%
%   Inputs:
%     message_bytes   size of one message (bytes)
%     lora            the LoRa settings of the sending end
%     messages_per_s  how many messages are sent in a second (1/s)
%   Output:
%     ratio           duty cycle (dimensionless); NaN where that setting is
%                     not modelled (link_budget:unsupportedSetting)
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

function bytes = largest_message_bytes(lora, messages_per_s, duty_cycle_limit_ratio)
%LARGEST_MESSAGE_BYTES Largest message within the duty cycle limit.
%   bytes = LARGEST_MESSAGE_BYTES(lora, messages_per_s,
%   duty_cycle_limit_ratio) returns the largest payload that can be sent
%   messages_per_s times a second with a duty cycle of at most
%   duty_cycle_limit_ratio.
%
%   Inputs:
%     lora                    the LoRa settings of the sending end
%     messages_per_s          how many messages are sent in a second (1/s)
%     duty_cycle_limit_ratio  the duty cycle limit (dimensionless)
%   Output:
%     bytes           the largest payload (bytes), never more than the
%                     largest LoRa payload; NaN if not even an empty
%                     message fits
arguments
    lora (1,1) struct
    messages_per_s (1,1) double
    duty_cycle_limit_ratio (1,1) double
end
% 255 bytes is the largest LoRa payload of the SX1262 (Semtech SX1261/2
% datasheet Rev 1.2, Table 13-68).
max_payload_bytes = 255;
if duty_cycle_ratio(0, lora, messages_per_s) > duty_cycle_limit_ratio
    bytes = NaN;
    return
end
% The sending time grows with the size, so the first size that does not fit
% ends the search.
bytes = 0;
while bytes < max_payload_bytes && duty_cycle_ratio(bytes + 1, lora, messages_per_s) <= duty_cycle_limit_ratio
    bytes = bytes + 1;
end
end

function check_inputs(inputs)
%CHECK_INPUTS Error if an input is missing or not explained.
%   CHECK_INPUTS(inputs) stops with link_budget:invalidInput for a missing
%   input, a missing value, unit, label or source, a value that is not one
%   finite real number (for an input named board: not one text that is not
%   blank), a blank unit or source, an unknown number label, or
%   an assumed input without a why.
%
%   Input:
%     inputs  the struct given to link_budget
arguments
    inputs (1,1) struct
end
required = struct( ...
    "link", ["ground_distance_m" "frequency_hz" "required_margin_db" "duty_cycle_limit_ratio" ...
        "legal_power_limit_dbm" "safety_reserve_db"], ...
    "station_lora", ["spreading_factor" "bandwidth_hz" "coding_rate_index" "preamble_symbols"], ...
    "rover_lora", ["spreading_factor" "bandwidth_hz" "coding_rate_index" "preamble_symbols"], ...
    "driving", ["message_bytes" "messages_per_s"], ...
    "status", ["message_bytes" "messages_per_s"], ...
    "science_numbers", ["total_bytes" "within_s" "piece_bytes"], ...
    "science_photo", ["total_bytes" "within_s" "piece_bytes"], ...
    "video", ["bits_per_s" "piece_bytes"], ...
    "station", ["board" "tx_power_dbm" "tx_power_tolerance_db" "sensitivity_dbm" "antenna_gain_dbi" "cable_loss_db" "antenna_height_m"], ...
    "rover", ["board" "tx_power_dbm" "tx_power_tolerance_db" "sensitivity_dbm" "antenna_gain_dbi" "cable_loss_db" "antenna_height_m"]);
for group = string(fieldnames(required))'
    for name = required.(group)
        if ~isfield(inputs, group) || ~isfield(inputs.(group), name)
            error("link_budget:invalidInput", "Input %s.%s is missing.", group, name);
        end
    end
end
% Every input in the file is checked, also the ones the calculation does
% not read, so that no unexplained number reaches the results page.
for group = string(fieldnames(inputs))'
    for name = string(fieldnames(inputs.(group)))'
        entry = inputs.(group).(name);
        for field = ["value" "unit" "label" "source"]
            if ~isfield(entry, field) || isempty(entry.(field))
                error("link_budget:invalidInput", ...
                    "Input %s.%s has no %s.", group, name, field);
            end
        end
        % The board name of an end is the one input that is text. jsondecode
        % gives it as char, so both kinds of text are accepted.
        if name == "board"
            if ~(ischar(entry.value) || (isstring(entry.value) && isscalar(entry.value))) ...
                    || strlength(strip(string(entry.value))) == 0
                error("link_budget:invalidInput", ...
                    "Input %s.%s must have a name in text as value.", group, name);
            end
        elseif ~isnumeric(entry.value) || ~isscalar(entry.value) || ~isreal(entry.value) || ~isfinite(entry.value)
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
