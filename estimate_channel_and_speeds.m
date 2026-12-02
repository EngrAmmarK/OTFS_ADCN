function chanEst = estimate_channel_and_speeds(txData, params, SNRdB, plot_pilots_flag, plot_chan_flag, print_flag)
% ESTIMATE_CHANNEL_AND_SPEEDS Compares OTFS 2D Delay-Doppler target sensing
% against standard OFDM inter-symbol phase-slope Doppler estimation.

    if nargin < 4, plot_pilots_flag = false; end
    if nargin < 5, plot_chan_flag   = false; end
    if nargin < 6, print_flag       = true;  end

    n0 = txData.Es / (10^(SNRdB / 10));   % Noise variance at SNRdB
    numPaths = length(params.chanParams.pathDelays);

    %% 1. Build Dedicated Pilot Grids
    pilotBin = floor(params.N / 2) + 1;    % Center Doppler bin (16)
    pilotVal = exp(1i * pi / 4);           % Unit-power reference pilot

    Xpilot_otfs = zeros(params.M, params.N);
    Xpilot_otfs(1, pilotBin) = pilotVal;   % Single impulse pilot at (Row 1, Col 16)

    Xpilot_ofdm = pilotVal * ones(params.M, params.N); % Full-grid pilot for OFDM

    %% 2. OTFS Pilot Transmission & Delay-Doppler LMMSE Estimation
    txPilotOTFS = helperOTFSmod(Xpilot_otfs, params.padLen, params.padType);
    chPilotOTFS = awgn(dopplerChannel(txPilotOTFS, params.fsamp, params.chanParams), SNRdB, 'measured');
    Ydd_pilot   = helperOTFSdemod(chPilotOTFS(1:params.numSamps), params.M, params.padLen, 0, params.padType);

    Hdd = Ydd_pilot * conj(pilotVal) / (abs(pilotVal)^2 + n0);

    % Extract top P = 3 strongest delay-Doppler scatterer peaks (OTFS)
    [~, sortedIdx] = sort(abs(Hdd(:)), 'descend');
    topIdx = sortedIdx(1:numPaths);
    [lp, vp] = ind2sub([params.M, params.N], topIdx);

    chanEst.pathGains    = Hdd(topIdx);
    chanEst.pathDelays   = lp - 1;                 % 0-indexed delay taps
    chanEst.pathDopplers = vp - pilotBin;          % Doppler offset relative to pilot
    chanEst.Hdd          = Hdd;
    chanEst.n0           = n0;

    chanEst.estDelays_us  = (chanEst.pathDelays / params.fsamp) * 1e6;
    chanEst.estDoppler_Hz = chanEst.pathDopplers * params.dopplerRes_Hz;
    chanEst.estSpeeds_kmh = (chanEst.estDoppler_Hz * params.c / params.fc) * 3.6;

    %% 3. OFDM Pilot Transmission & Standard Inter-Symbol Phase-Slope Estimator
    txPilotOFDM = ofdmmod(Xpilot_ofdm, params.M, params.padLen);
    chPilotOFDM = awgn(dopplerChannel(txPilotOFDM, params.fsamp, params.chanParams), SNRdB, 'measured');
    Yofdm_pilot = ofdmdemod(chPilotOFDM(1:params.numSamps), params.M, params.padLen);

    chanEst.Hofdm = Yofdm_pilot * conj(pilotVal) / (abs(pilotVal)^2 + n0);

    phaseDiff = chanEst.Hofdm(:, 2:end) .* conj(chanEst.Hofdm(:, 1:end-1));
    avgPhaseStep = angle(mean(phaseDiff(:)));
    chanEst.ofdmDoppler_Hz = avgPhaseStep / (2 * pi * params.T);
    chanEst.ofdmSpeed_kmh  = (chanEst.ofdmDoppler_Hz * params.c / params.fc) * 3.6;

    %% 4. Optional Stage 5a Diagnostic Plot (2x2 Pilot Grid Before vs. After Channel)
    if plot_pilots_flag
        figure('Name', sprintf('Stage 5a: Pilot Grids Before & After Channel (SNR = %d dB)', SNRdB), 'NumberTitle', 'off');

        % Top-Left: Raw OTFS Pilot Matrix
        subplot(2, 2, 1);
        imagesc(1:params.N, 1:params.M, abs(Xpilot_otfs));
        title(sprintf('Channel Estimation Grid Raw OTFS (Pilot at [1, %d])', pilotBin));
        xlabel('Doppler Index (1..30)'); ylabel('Delay Index (1..64)');
        colorbar; clim([0 1.2]);

        % Top-Right: OTFS Pilot Grid After Channel Applied
        subplot(2, 2, 2);
        imagesc(1:params.N, 1:params.M, abs(Ydd_pilot));
        title('Channel Estimation Grid After Channel Applied (OTFS)');
        xlabel('Doppler Index (1..30)'); ylabel('Delay Index (1..64)');
        colorbar; clim([0 1.2]);

        % Bottom-Left: Raw OFDM Pilot Matrix
        subplot(2, 2, 3);
        imagesc(1:params.N, 1:params.M, abs(Xpilot_ofdm));
        title('Channel Estimation Grid Raw OFDM (Full 64x30 Matrix)');
        xlabel('OFDM Symbol Index (1..30)'); ylabel('Subcarrier Index (1..64)');
        colorbar; clim([0 1.2]);

        % Bottom-Right: OFDM Pilot Grid After Channel Applied
        subplot(2, 2, 4);
        imagesc(1:params.N, 1:params.M, abs(Yofdm_pilot));
        title('Channel Estimation Grid After Channel Applied (OFDM)');
        xlabel('OFDM Symbol Index (1..30)'); ylabel('Subcarrier Index (1..64)');
        colorbar; clim([0 1.2]);
    end

    %% 5. Side-by-Side Command Window Summary
    if print_flag
        fprintf('\n====================================================================\n');
        fprintf('   CHANNEL ESTIMATION & TARGET SENSING SUMMARY (SNR = %d dB)\n', SNRdB);
        fprintf('====================================================================\n');
        fprintf('[OTFS - 2D Delay-Doppler Estimation (Resolves All %d Targets)]\n', numPaths);
        for p = 1:numPaths
            fprintf('  Target %d -> Delay: %5.2f us (Tap %2d) | Doppler: %6.1f Hz | Speed: %6.1f km/h\n', ...
                p, chanEst.estDelays_us(p), chanEst.pathDelays(p), ...
                chanEst.estDoppler_Hz(p), chanEst.estSpeeds_kmh(p));
        end
        fprintf('\n[OFDM - Standard Inter-Symbol Phase Estimator (Single Composite Estimate)]\n');
        fprintf('  Estimated Speed: %6.1f km/h (Doppler: %6.1f Hz) -> FAILS to separate 3 targets!\n', ...
            chanEst.ofdmSpeed_kmh, chanEst.ofdmDoppler_Hz);
        fprintf('====================================================================\n');
    end

    %% 6. Optional Stage 5b Diagnostic Plot: Estimated Channel Responses
    if plot_chan_flag
        figure('Name', sprintf('Stage 5b: OTFS DD Channel vs. OFDM TF Channel (SNR = %d dB)', SNRdB), 'NumberTitle', 'off');

        subplot(1, 2, 1);
        mesh(0:params.N-1, 0:params.M-1, abs(chanEst.Hdd));
        view([-15, 55]);
        title('OTFS Delay-Doppler Response |H_{dd}|');
        xlabel('Doppler Index'); ylabel('Delay Index'); zlabel('Magnitude');

        subplot(1, 2, 2);
        mesh(0:params.N-1, 0:params.M-1, abs(chanEst.Hofdm));
        title('OFDM Time-Frequency Response |H_{ofdm}| (ICI Ripples)');
        xlabel('OFDM Symbol Index'); ylabel('Subcarrier Index'); zlabel('Magnitude');
    end
end