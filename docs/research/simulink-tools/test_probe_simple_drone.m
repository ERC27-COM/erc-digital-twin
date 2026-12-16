function tests = test_probe_simple_drone
tests = functiontests(localfunctions);
end
function testFreeFallMatchesGravity(tc)
o = probe_simple_drone(0, 0.5, 0);           % motors off, start at 2 m
zExpected = 2 - 0.5*9.80665*0.5^2;           % z0 - g t^2 / 2
verifyEqual(tc, o.z(end), zExpected, 'AbsTol', 1e-6);
end
function testHoldsHeight(tc)
o = probe_simple_drone(3, 20, 1);            % climb from 2 m to 3 m
late = o.t > 15;
verifyLessThan(tc, max(abs(o.z(late) - 3)), 0.05);
end
