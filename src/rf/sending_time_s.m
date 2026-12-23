function time_s = sending_time_s(message_bytes, lora)
%SENDING_TIME_S Sending time of one LoRa message, in seconds.
%   time_s = SENDING_TIME_S(message_bytes, lora) returns how long the radio
%   transmits one LoRa message, for a packet with explicit header and
%   payload CRC.
%
%   Inputs:
%     message_bytes  size of the message, payload only (bytes)
%     lora           the LoRa settings of one end, with these inputs, each
%                    holding its number in the field value:
%       spreading_factor    spreading factor SF (1)
%       bandwidth_hz        bandwidth BW (Hz)
%       coding_rate_index   1 for coding rate 4/5, up to 4 for 4/8 (1)
%       preamble_symbols    length of the preamble (symbols)
%   Output:
%     time_s         sending time of the message (s)
%
%   Raises link_budget:unsupportedSetting for a setting that is not
%   modelled: a spreading factor below 7, or a symbol time of 16.38 ms or
%   more.
arguments
    message_bytes (1,1) double
    lora (1,1) struct
end

sf = lora.spreading_factor.value;
% SF5 and SF6 have their own equation in the datasheet, so refuse them
% instead of giving a wrong time.
if sf < 7
    error("link_budget:unsupportedSetting", ...
        "Spreading factor %g is not modelled; the equation here is for SF7 and up.", sf);
end
cr = lora.coding_rate_index.value;
% The datasheet names these N_bit_CRC (16 with the payload CRC on) and
% N_symbol_header (20 with an explicit header). The equation below adds
% both to the payload bits, although the second one is called symbols.
crc_bits = 16;
header_symbols = 20;
% A symbol is 2^SF chips, sent at BW chips per second.
symbol_time_s = 2^sf / lora.bandwidth_hz.value;
% The datasheet usually recommends low data rate optimization from this
% symbol time (section 6.1.1.4) and then uses another divisor, 4*(SF - 2).
% The equation here is the one without it, so refuse these settings.
if symbol_time_s >= 16.38e-3
    error("link_budget:unsupportedSetting", ...
        "The symbol time %.2f ms needs low data rate optimization, which is not modelled.", ...
        1e3 * symbol_time_s);
end
% Semtech SX1261/2 datasheet Rev 1.2, section 6.1.4, for SF7 and up:
%   Nsymbol = Npreamble + 4.25 + 8
%             + ceil(max(8*PL + N_bit_CRC - 4*SF + 8 + N_symbol_header, 0)
%                    / (4*SF)) * (CR + 4)
% with PL the payload in bytes, as printed there. The ceil is there because
% only whole symbols are sent: every group of 4*SF bits becomes CR + 4
% symbols, which is where the coding rate 4/(CR + 4) comes from.
payload_symbols = ceil(max(8*message_bytes + crc_bits - 4*sf + 8 + header_symbols, 0) / (4*sf)) * (cr + 4);
symbols = lora.preamble_symbols.value + 4.25 + 8 + payload_symbols;
time_s = symbols * symbol_time_s;
end
