function tests = test_fspl

tests = functiontests(localfunctions);
end

    function testReferenceValue(testCase)
        % Independent derivation via ITU-R P.525-5 eq. (6):
        %   Lbf = 32.4 + 20*log10(f_MHz) + 20*log10(d_km)
        % For 100 m (0.1 km), 5.5 GHz (5500 MHz):
        %   32.4 + 20*log10(5500) + 20*log10(0.1) = 87.21 dB
        % AbsTol covers the rounding of the 32.4 constant (the exact
        % value, from 20*log10(4*pi*1e9/c), is about 32.45).
        L = fspl_db(100, 5.5e9);
        verifyEqual(testCase, L, 87.21, "AbsTol", 0.05);
    end

    function testDoubling(testCase)
    % 20*log10(2) = 6.02 dB: doubling distance always adds this,
    % independent of the fspl_db formula itself.
    L1 = fspl_db(100, 5.5e9);
    L2 = fspl_db(200, 5.5e9);
    verifyEqual(testCase, L2 - L1, 6.02, "AbsTol", 0.01);
    end

    function testVectorInput(testCase)
    d = [10 50 100 200];
    L = fspl_db(d, 5.5e9);
    verifySize(testCase, L, size(d));
    end

    function testNegativeDistanceErrors(testCase)
    verifyError(testCase, @() fspl_db(-100, 5.5e9), "MATLAB:validators:mustBePositive");
    end

    function testZeroDistanceErrors(testCase)
    verifyError(testCase, @() fspl_db(0, 5.5e9), "MATLAB:validators:mustBePositive");
    end

    function testNonPositiveFrequencyErrors(testCase)
    verifyError(testCase, @() fspl_db(100, 0), "MATLAB:validators:mustBePositive");
    verifyError(testCase, @() fspl_db(100, -5.5e9), "MATLAB:validators:mustBePositive");
    end

    function testNonFiniteInputsError(testCase)
    verifyError(testCase, @() fspl_db(NaN, 5.5e9), "MATLAB:validators:mustBePositive");
    verifyError(testCase, @() fspl_db(Inf, 5.5e9), "MATLAB:validators:mustBeFinite");
    verifyError(testCase, @() fspl_db(100, NaN), "MATLAB:validators:mustBePositive");
    verifyError(testCase, @() fspl_db(100, Inf), "MATLAB:validators:mustBeFinite");
    end

    function testVectorDistanceWithScalarOrMatchingFrequency(testCase)
    d = [10 50 100 200];
    Lscalar = fspl_db(d, 5.5e9);
    verifySize(testCase, Lscalar, size(d));

    f = [1e9 2e9 5.5e9 9e9];
    Lvector = fspl_db(d, f);
    verifySize(testCase, Lvector, size(d));
    end

    function testVectorPerElementPairing(testCase)
    d = [10 50 100 200];
    f = [1e9 2e9 5.5e9 9e9];
    Lvector = fspl_db(d, f);
    expected = arrayfun(@(dd, ff) fspl_db(dd, ff), d, f);
    verifyEqual(testCase, Lvector, expected, "AbsTol", 1e-9);
    end

    function testMismatchedSizeErrors(testCase)
    d = [10 50 100 200];
    f = [1e9 2e9 5.5e9];
    verifyError(testCase, @() fspl_db(d, f), "fspl_db:sizeMismatch");
    end

    function testRowDistanceWithColumnFrequencyErrors(testCase)
    d = [10 50 100 200];
    f = [1e9; 2e9; 5.5e9; 9e9];
    verifyError(testCase, @() fspl_db(d, f), "fspl_db:sizeMismatch");
    end

    function testComplexInputsError(testCase)
    verifyError(testCase, @() fspl_db(100 + 1i, 5.5e9), "MATLAB:validators:mustBeReal");
    verifyError(testCase, @() fspl_db(100, 5.5e9 + 1i), "MATLAB:validators:mustBeReal");
    end