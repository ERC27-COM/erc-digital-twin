function L_db = fspl_db(d_m, f_hz)
%FSPL_DB Free-space path loss.
%   L_db = FSPL_DB(d_m, f_hz) returns the free-space path loss in dB
%   between two isotropic antennas, for distance d_m in metres and
%   frequency f_hz in hertz.
%
%   d_m can be any array; f_hz must be either a scalar or an array the
%   same size as d_m (otherwise fspl_db:sizeMismatch is raised).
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

L_db = 20*log10(4*pi*d_m.*f_hz/c);

end
