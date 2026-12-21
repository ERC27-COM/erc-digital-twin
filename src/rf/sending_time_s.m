function time_s = sending_time_s(message_bytes, lora)
%SENDING_TIME_S Sending time of one LoRa message, in seconds.
%   time_s = SENDING_TIME_S(message_bytes, lora) calculates how long the
%   radio transmits one LoRa message, for a packet with explicit header
%   and payload CRC.
%
%   Inputs:
%     message_bytes  size of the message, payload only (bytes)
%     lora           the lora group of the inputs, with these inputs, each
%                    holding its number in the field value:
%       spreading_factor    spreading factor SF (1), 7 or more
%       bandwidth_hz        bandwidth BW (Hz)
%       coding_rate_index   1 for coding rate 4/5, up to 4 for 4/8 (1)
%       preamble_symbols    length of the preamble (symbols)
%   Output:
%     time_s         time on air of the message (s)
%
%   Low data rate optimization is not modelled: a symbol time of 16.38 ms
%   or more, where the datasheet usually recommends it, raises
%   link_budget:unsupportedSetting. So does a spreading factor below 7,
%   which has its own equation.
%
%   Source: Semtech SX1261/2 datasheet Rev 1.2, section 6.1.4, time on air
%   (see docs/references.md).
arguments
    message_bytes (1,1) double
    lora (1,1) struct
end

% Read the LoRa settings. Each input is a struct; its number is in value.
sf = lora.spreading_factor.value;
% The equation below is the datasheet's one for SF7 to SF12. SF5 and SF6
% use another one, so refuse them instead of giving a wrong time.
if sf < 7
    error("link_budget:unsupportedSetting", ...
        "Spreading factor %g is not modelled; the equation here is for SF7 and up.", sf);
end
% Coding rate index CR (1 for 4/5 up to 4 for 4/8): each group of payload
% bits is sent as CR + 4 symbols, as the equation below shows.
cr = lora.coding_rate_index.value;
% Packet format: the payload CRC adds 16 bits (N_bit_CRC in the datasheet),
% and the explicit header adds N_symbol_header = 20, which the equation
% below counts together with the payload bits and the CRC bits.
crc_bits = 16;
header_symbols = 20;
% Time of one symbol: a symbol lasts 2^SF chips and the radio sends BW
% chips per second, so symbol time = 2^SF / BW.
symbol_time_s = 2^sf / lora.bandwidth_hz.value;
% The datasheet usually recommends low data rate optimization from a
% symbol time of 16.38 ms (section 6.1.1.4), and it has its own divisor in
% the equation. The equation used here is the one without it, so refuse
% those settings instead of giving a time for another setting.
if symbol_time_s >= 16.38e-3
    error("link_budget:unsupportedSetting", ...
        "The symbol time %.2f ms needs low data rate optimization, which is not modelled.", ...
        1e3 * symbol_time_s);
end
% Symbols that carry the payload, header and CRC:
%   ceil(max(8*PL + N_bit_CRC - 4*SF + 8 + N_symbol_header, 0) / (4*SF)) * (CR + 4)
% where PL is message_bytes, so 8*PL is the payload in bits. The term
% -4*SF + 8 is -4*(SF - 2): the bits that the first 8 symbols of the
% packet (the 8 in Nsymbol below) already carry. The ceil
% rounds up to whole groups of 4*SF bits, because the radio sends only
% whole symbols, and each group is sent as CR + 4 symbols (CR is
% coding_rate_index), which adds the error correction. The max keeps a
% short message from giving a negative count.
payload_symbols = ceil(max(8*message_bytes + crc_bits - 4*sf + 8 + header_symbols, 0) / (4*sf)) * (cr + 4);
% Symbols of the whole packet: Nsymbol = Npreamble + 4.25 + 8 + payload
% symbols, where Npreamble is preamble_symbols (the preamble length) and
% 4.25 and 8 are the fixed numbers of symbols that the datasheet equation
% adds to every packet.
symbols = lora.preamble_symbols.value + 4.25 + 8 + payload_symbols;
% Time on air (s): ToA = 2^SF / BW * Nsymbol, the symbol time above times
% the number of symbols of the packet.
time_s = symbols * symbol_time_s;
end
