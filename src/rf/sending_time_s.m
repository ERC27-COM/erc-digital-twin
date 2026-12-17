function time_s = sending_time_s(message_bytes, lora)
%SENDING_TIME_S Sending time of one LoRa message, in seconds.
%   time_s = SENDING_TIME_S(message_bytes, lora) returns how long the radio
%   transmits one message of message_bytes bytes (payload only), by the equation in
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
