function L_db = fspl_db(d_m, f_hz)
%FSPL_DB Free-space path loss.
%   L_db = FSPL_DB(d_m, f_hz) calculates how much power is lost between
%   two isotropic antennas that have a clear path through empty space.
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
%
%   Source: the equation is L = 20*log10(4*pi*d*f/c). ITU-R P.525-5,
%   eq. (6), gives the same loss, rounded (32.4 is printed, 32.45 is exact),
%   for f in MHz and d in km as 32.4 + 20*log10(f) + 20*log10(d) (see
%   docs/references.md).

% Reject values that are complex, zero, negative, infinite or NaN, because
% the logarithm below only makes sense for a positive real number.
arguments
    d_m {mustBeReal, mustBePositive, mustBeFinite}
    f_hz {mustBeReal, mustBePositive, mustBeFinite}
end

% Pair each distance with a frequency: either one frequency for all
% distances, or one frequency per distance. Any other shape is a mistake.
if ~isscalar(f_hz) && ~isequal(size(f_hz), size(d_m))
    error("fspl_db:sizeMismatch", ...
        "f_hz must be a scalar or the same size as d_m.");
end

c = 299792458; % speed of light (m/s), exact by SI definition

% Free-space path loss. The terms are the distance d_m (m), the frequency
% f_hz (Hz) and the speed of light c (m/s). 4*pi*d_m*f_hz/c is the distance
% measured in wavelengths, times 4*pi: the power spreads over a sphere, so
% the loss grows with the square of that number, which is 20*log10 in dB.
L_db = 20*log10(4*pi*d_m.*f_hz/c);

end
