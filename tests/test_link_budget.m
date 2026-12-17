function tests = test_link_budget
tests = functiontests(localfunctions);
end

function testMarginAtReferenceDistance(testCase)
% Independent hand calculation for driving commands, station to rover,
% 100 m along the ground, antennas 2 m and 1 m high.
%   Path between antennas: sqrt(100^2 + (2-1)^2) = 100.005 m.
%   ITU-R P.525-5 eq. (6) (see docs/references.md):
%     Lbf = 32.4 + 20*log10(f_MHz) + 20*log10(d_km)
%   Transmit power 21 - 1 dBm (bad end of the datasheet tolerance).
%   Received power = 20 dBm + 2 dBi - 1 dB - Lbf + 0 dBi - 1 dB.
%   Margin = received power - (-122 dBm).
% AbsTol 0.06 dB covers the rounded 32.4 constant (exact: about 32.45)
% and the rounding of 100.005 m.
Lbf_db = 32.4 + 20*log10(869.525) + 20*log10(0.100005);
expected_margin_db = (20 + 2 - 1 - Lbf_db + 0 - 1) - (-122);

results = link_budget(make_link_inputs());

verifyEqual(testCase, results.driving.margin_db, expected_margin_db, "AbsTol", 0.06);
end
