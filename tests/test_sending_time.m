function tests = test_sending_time
tests = functiontests(localfunctions);
end

function testSendingTimeOfStatusAndScienceMessageSizes(testCase)
% sending_time_s is a function of its own, so the status and science jobs
% can ask for other message sizes than the driving message. Semtech
% SX1261/2 datasheet Rev 1.2, section 6.1.4 (see docs/references.md),
% hand calculated for SF7, 125 kHz, coding rate 4/5, 8 preamble symbols,
% explicit header, CRC on: symbol time 1.024 ms and
%   Nsymbol = 20.25 + 5 * ceil((8*PL + 16) / 28)
%   10 bytes:  ceil( 96/28)= 4 ->  40.25 symbols ->  41.216 ms
%   50 bytes:  ceil(416/28)=15 ->  95.25 symbols ->  97.536 ms
%  200 bytes:  ceil(1616/28)=58 -> 310.25 symbols -> 317.696 ms
% AbsTol 1e-6 s only covers the rounding of the hand values to 1
% microsecond, far inside the 1% the spec allows.
message_bytes = [10 50 200];
expected_s = [0.041216 0.097536 0.317696];
lora = make_link_inputs().lora;

for k = 1:numel(message_bytes)
    verifyEqual(testCase, sending_time_s(message_bytes(k), lora), expected_s(k), ...
        "AbsTol", 1e-6, sprintf("%d bytes", message_bytes(k)));
end
end
