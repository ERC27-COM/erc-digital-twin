function tests = test_fspl

tests = functiontests(localfunctions);
end

    function testReferenceValue(testCase)
        % Expected value from the ITU-R P.525 worked example (100 m,
        % 5.5 GHz -> 87.26 dB); AbsTol covers rounding in that source.
        L = fspl_db(100, 5.5e9);
        verifyEqual(testCase, L, 87.25, "AbsTol", 0.05);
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

    function testMismatchedSizeErrors(testCase)
    d = [10 50 100 200];
    f = [1e9 2e9 5.5e9];
    verifyError(testCase, @() fspl_db(d, f), "fspl_db:sizeMismatch");
    end

    function testComplexInputsError(testCase)
    verifyError(testCase, @() fspl_db(100 + 1i, 5.5e9), "MATLAB:validators:mustBeReal");
    verifyError(testCase, @() fspl_db(100, 5.5e9 + 1i), "MATLAB:validators:mustBeReal");
    end