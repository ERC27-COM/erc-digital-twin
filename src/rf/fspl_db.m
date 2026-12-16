function L_db = fspl_db(d_m, f_hz)
%FSPL_DB Free-space path loss.
%   L_db = FSPL_DB(d_m, f_hz) returns the free-space path loss in dB
%   for distance d_m in metres and frequency f_hz in hertz.
%   Inputs can be scalars or arrays of the same size.

arguments
    d_m {mustBePositive, mustBeFinite}
    f_hz {mustBePositive, mustBeFinite}
end

if ~isscalar(f_hz) && ~isequal(size(f_hz), size(d_m))
    error("fspl_db:sizeMismatch", ...
        "f_hz must be a scalar or the same size as d_m.");
end

c = 299792458; % speed of light (m/s)

L_db = 20*log10(4*pi*d_m.*f_hz/c);

    

end
