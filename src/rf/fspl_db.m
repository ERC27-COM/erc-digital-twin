function L_db = fspl_db(d_m, f_hz)
%FSPL_DB Free-space path loss.
%   L_db = FSPL_DB(d_m, f_hz) returns the power lost between two isotropic
%   antennas that have a clear path through empty space.
%
%   Inputs:
%     d_m   distance between the antennas (m). Any array. Must be real,
%           positive and finite.
%     f_hz  frequency (Hz). A scalar, or an array the same size as d_m
%           (otherwise fspl_db:sizeMismatch is raised). Must be real,
%           positive and finite.
%   Output:
%     L_db  free-space path loss (dB), the same size as d_m.
%
%   Valid only in the far field, where d_m is much larger than the
%   wavelength; there the result is always positive. This is not
%   checked.

arguments
    d_m {mustBeReal, mustBePositive, mustBeFinite}
    f_hz {mustBeReal, mustBePositive, mustBeFinite}
end

if ~isscalar(f_hz) && ~isequal(size(f_hz), size(d_m))
    error("fspl_db:sizeMismatch", ...
        "f_hz must be a scalar or the same size as d_m.");
end

c = 299792458; % speed of light (m/s), exact by SI definition

% The power spreads over a sphere of area 4*pi*d^2, and an isotropic
% antenna catches lambda^2/(4*pi) of it, so the received share is
% (lambda/(4*pi*d))^2. In dB that is 20*log10(4*pi*d/lambda), and
% lambda = c/f. ITU-R P.525-5 eq. (6) gives the same loss for f in MHz and
% d in km as 32.4 + 20*log10(f) + 20*log10(d), where 32.4 is the exact
% constant 32.448 rounded to one decimal (see docs/references.md).
L_db = 20*log10(4*pi*d_m.*f_hz/c);

end
