function sweepRes = run_snr_sweep(txData, txSig, params, plot_flag)
% RUN_SNR_SWEEP Sweeps across params.SNR_range, logs OTFS 3-target speed
% estimates vs. OFDM composite speed estimate, and plots BER & EVM curves.

    if nargin < 4
        plot_flag = true;
    end

    numSNR   = length(params.SNR_range);
    numPaths = length(params.chanParams.pathDelays);

    sweepRes.SNR_dB         = params.SNR_range(:);
    sweepRes.berOTFS        = zeros(numSNR, 1);
    sweepRes.berOFDM        = zeros(numSNR, 1);
    sweepRes.evmOTFS        = zeros(numSNR, 1);
    sweepRes.evmOFDM        = zeros(numSNR, 1);
    sweepRes.otfsSpeeds_kmh = zeros(numSNR, numPaths);
    sweepRes.ofdmSpeed_kmh  = zeros(numSNR, 1);

    fprintf('\n====================================================================\n');
    fprintf('   STAGE 7: RUNNING SNR SWEEP (%d to %d dB | %s)\n', ...
        min(params.SNR_range), max(params.SNR_range), params.MOD_TYPE);
    fprintf('====================================================================\n');

    for idx = 1:numSNR
        SNRdB = params.SNR_range(idx);

        % 1. Pass transmitted waveforms through multipath Doppler channel + AWGN
        rxSig_i = apply_multipath_channel(txSig, params, SNRdB, false);

        % 2. Demodulate received frames to 2D grids
        rxGrid_i = demodulate_waveforms(rxSig_i, txData, params, false);

        % 3. Pilot-based channel estimation & target velocity extraction
        chanEst_i = estimate_channel_and_speeds(txData, params, SNRdB, false, false, true);

        % Sort OTFS paths by delay tap for consistent Target 1, 2, 3 ordering
        [~, sortOrder] = sort(chanEst_i.pathDelays, 'ascend');
        sweepRes.otfsSpeeds_kmh(idx, :) = chanEst_i.estSpeeds_kmh(sortOrder);
        sweepRes.ofdmSpeed_kmh(idx)     = chanEst_i.ofdmSpeed_kmh;

        % 4. Equalize, demap bits, and compute BER & EVM
        res_i = equalize_and_demap(rxGrid_i, chanEst_i, txData, params, SNRdB, false, false);

        sweepRes.berOTFS(idx) = res_i.berOTFS;
        sweepRes.berOFDM(idx) = res_i.berOFDM;
        sweepRes.evmOTFS(idx) = res_i.evmOTFS;
        sweepRes.evmOFDM(idx) = res_i.evmOFDM;
    end

    %% Print Summary Table in Command Window
    summaryTable = table( ...
        sweepRes.SNR_dB, ...
        sweepRes.berOTFS, ...
        sweepRes.berOFDM, ...
        sweepRes.otfsSpeeds_kmh(:,1), ...
        sweepRes.otfsSpeeds_kmh(:,2), ...
        sweepRes.otfsSpeeds_kmh(:,3), ...
        sweepRes.ofdmSpeed_kmh, ...
        'VariableNames', {'SNR_dB', 'BER_OTFS', 'BER_OFDM', ...
                          'OTFS_T1_kmh', 'OTFS_T2_kmh', 'OTFS_T3_kmh', ...
                          'OFDM_Est_kmh'});

    fprintf('\n====================================================================\n');
    fprintf('   FINAL SNR SWEEP SUMMARY TABLE (%s | True: 0, 186.7, 560.0 km/h)\n', params.MOD_TYPE);
    fprintf('====================================================================\n');
    disp(summaryTable);
    sweepRes.table = summaryTable;

    %% Optional Stage 7 Comparative Plots
    if plot_flag
        figure('Name', sprintf('Stage 7: OTFS vs. OFDM Performance Sweep (%s)', params.MOD_TYPE), 'NumberTitle', 'off');

        subplot(1, 2, 1);
        berOTFS_plot = max(sweepRes.berOTFS, 1e-5);
        berOFDM_plot = max(sweepRes.berOFDM, 1e-5);
        semilogy(sweepRes.SNR_dB, berOTFS_plot, '-bo', 'LineWidth', 2, 'MarkerFaceColor', 'b', 'DisplayName', 'OTFS (LMMSE)');
        hold on;
        semilogy(sweepRes.SNR_dB, berOFDM_plot, '--rs', 'LineWidth', 2, 'MarkerFaceColor', 'r', 'DisplayName', 'OFDM (Single-Tap FDE)');
        grid on; box on;
        ylim([1e-5 1]);
        xlabel('SNR (dB)');
        ylabel('Bit Error Rate (BER)');
        title(sprintf('BER vs. SNR (%s | Speeds: 0, 187, 560 km/h)', params.MOD_TYPE));
        legend('Location', 'southwest');

        subplot(1, 2, 2);
        plot(sweepRes.SNR_dB, sweepRes.evmOTFS, '-bo', 'LineWidth', 2, 'MarkerFaceColor', 'b', 'DisplayName', 'OTFS (LMMSE)');
        hold on;
        plot(sweepRes.SNR_dB, sweepRes.evmOFDM, '--rs', 'LineWidth', 2, 'MarkerFaceColor', 'r', 'DisplayName', 'OFDM (Single-Tap FDE)');
        grid on; box on;
        xlabel('SNR (dB)');
        ylabel('Error Vector Magnitude — EVM (%)');
        title(sprintf('EVM vs. SNR (%s)', params.MOD_TYPE));
        legend('Location', 'northeast');
    end
end