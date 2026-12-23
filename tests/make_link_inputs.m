function inputs = make_link_inputs()
%MAKE_LINK_INPUTS Valid example input set for link_budget tests.
%   inputs = MAKE_LINK_INPUTS() returns the input struct that link_budget
%   expects, in the same shape as config/link_inputs.json after
%   jsondecode. Each input is a struct with the fields value, unit, label,
%   source and why. The numbers are for tests only; the real numbers live
%   in config/link_inputs.json.
%
%   Units of the values are given by the unit field and by the name suffix
%   (_m metres, _hz hertz, _dbm dBm, _db dB, _dbi dBi).

inputs.link.ground_distance_m = make_input(100, "m", "assumed", "test", "test");
inputs.link.frequency_hz = make_input(869.525e6, "Hz", "assumed", "test", "test");
inputs.link.required_margin_db = make_input(20, "dB", "assumed", "test", "test");
inputs.link.duty_cycle_limit_ratio = make_input(0.1, "ratio", "rule", "test", "");

inputs.link.legal_power_limit_dbm = make_input(29.15, "dBm", "rule", "test", "");
inputs.link.safety_reserve_db = make_input(2, "dB", "assumed", "test", "test");

inputs.station_lora.spreading_factor = make_input(7, "1", "assumed", "test", "test");
inputs.station_lora.bandwidth_hz = make_input(125000, "Hz", "assumed", "test", "test");
inputs.station_lora.coding_rate_index = make_input(1, "1", "assumed", "test", "test");
inputs.station_lora.preamble_symbols = make_input(8, "symbols", "assumed", "test", "test");
inputs.rover_lora = inputs.station_lora;

inputs.driving.message_bytes = make_input(10, "bytes", "assumed", "test", "test");
inputs.driving.messages_per_s = make_input(2, "1/s", "assumed", "test", "test");

inputs.status.message_bytes = make_input(50, "bytes", "assumed", "test", "test");
inputs.status.messages_per_s = make_input(0.2, "messages per second", "assumed", "test", "test");

inputs.science_numbers.total_bytes = make_input(1000, "bytes", "assumed", "test", "test");
inputs.science_numbers.within_s = make_input(60, "s", "assumed", "test", "test");
inputs.science_numbers.piece_bytes = make_input(200, "bytes", "assumed", "test", "test");

inputs.science_photo.total_bytes = make_input(100000, "bytes", "assumed", "test", "test");
inputs.science_photo.within_s = make_input(60, "s", "assumed", "test", "test");
inputs.science_photo.piece_bytes = make_input(200, "bytes", "assumed", "test", "test");

inputs.video.bits_per_s = make_input(5e6, "bit/s", "assumed", "test", "test");
inputs.video.piece_bytes = make_input(200, "bytes", "assumed", "test", "test");

inputs.station.tx_power_dbm = make_input(21, "dBm", "datasheet", "test", "");
inputs.station.tx_power_tolerance_db = make_input(1, "dB", "datasheet", "test", "");
inputs.station.antenna_gain_dbi = make_input(2, "dBi", "assumed", "test", "test");
inputs.station.cable_loss_db = make_input(1, "dB", "assumed", "test", "test");
inputs.station.antenna_height_m = make_input(2, "m", "assumed", "test", "test");
inputs.station.sensitivity_dbm = make_input(-122, "dBm", "datasheet", "test", "");

inputs.rover.tx_power_dbm = make_input(21, "dBm", "datasheet", "test", "");
inputs.rover.tx_power_tolerance_db = make_input(1, "dB", "datasheet", "test", "");
inputs.rover.sensitivity_dbm = make_input(-122, "dBm", "datasheet", "test", "");
inputs.rover.antenna_gain_dbi = make_input(0, "dBi", "assumed", "test", "test");
inputs.rover.cable_loss_db = make_input(1, "dB", "assumed", "test", "test");
inputs.rover.antenna_height_m = make_input(1, "m", "assumed", "test", "test");

inputs.station.board = make_input("Test board", "(text)", "assumed", "test", "test");
inputs.rover.board = make_input("Test board", "(text)", "assumed", "test", "test");
end

function s = make_input(value, unit, label, source, why)
s = struct("value", value, "unit", unit, "label", label, "source", source, "why", why);
end
