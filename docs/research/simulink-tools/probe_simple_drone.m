function out = probe_simple_drone(zRef_m, tEnd_s, thrustOn)
% Probe only: 1-D drone (up/down) in plain MATLAB with ode45 and a PID on height.
m = 0.5; g = 9.80665; Tmax = 4*3.5;  % kg, m/s^2, N (team's assumed numbers)
kp = 6; ki = 2; kd = 4;              % rough gains, not tuned
f = @(t, x) rhs(x);
[t, x] = ode45(f, [0 tEnd_s], [2; 0; 0], odeset('RelTol', 1e-8, 'AbsTol', 1e-10));
out.t = t; out.z = x(:, 1); out.v = x(:, 2);
    function dx = rhs(x)
        z = x(1); v = x(2); ie = x(3);
        e = zRef_m - z;
        T = thrustOn * min(max(m*g + m*(kp*e + ki*ie - kd*v), 0), Tmax);
        dx = [v; T/m - g; e];
    end
end
