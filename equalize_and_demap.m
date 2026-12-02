function results = equalize_and_demap(rxGrid, chanEst, txData, params, SNRdB, plot_flag, print_flag)
% EQUALIZE_AND_DEMAP Performs time-domain LMMSE equalization for OTFS and
% single-tap FDE for OFDM, demaps symbols back to bits using the selected
% modulation ('QPSK' or '16QAM'), and computes BER and EVM.

    if nargin < 6, plot_flag = false; end
    if nargin < 7, print_flag = true; end

    %% 1. OTFS Time-Domain LMMSE Equalization
    G = getG(params.M, params.N, chanEst, params.padLen, params.padType);
    y_otfs = ((G' * G) + chanEst.n0 * eye(params.numSamps)) \ (G' * rxGrid.rxOTFS_trim);
    results.Xhat_otfs = helperOTFSdemod(y_otfs, params.M, params.padLen, 0, params.padType);

    %% 2. OFDM Single-Tap Frequency-Domain Equalization (FDE)
    results.Xhat_ofdm = conj(chanEst.Hofdm) .* rxGrid.Yofdm ./ (abs(chanEst.Hofdm).^2 + chanEst.n0);

    %% 3. Switchable Symbol-to-Bit Demapping
    switch params.MOD_TYPE
        case 'QPSK'
            bitsOTFS_hat = pskdemod(results.Xhat_otfs, 4, pi/4, OutputType="bit", OutputDataType="double");
            bitsOFDM_hat = pskdemod(results.Xhat_ofdm, 4, pi/4, OutputType="bit", OutputDataType="double");

        case '16QAM'
            bitsOTFS_hat = qamdemod(results.Xhat_otfs, 16, OutputType="bit", OutputDataType="double", UnitAveragePower=true);
            bitsOFDM_hat = qamdemod(results.Xhat_ofdm, 16, OutputType="bit", OutputDataType="double", UnitAveragePower=true);

        otherwise
            error('Unsupported MOD_TYPE: %s', params.MOD_TYPE);
    end

    %% 4. Compute BER & EVM (%)
    results.berOTFS = mean(bitsOTFS_hat(:) ~= txData.bitsOTFS(:));
    results.berOFDM = mean(bitsOFDM_hat(:) ~= txData.bitsOFDM(:));

    results.evmOTFS = sqrt(mean(abs(results.Xhat_otfs(:) - txData.Xdd(:)).^2)) / sqrt(mean(abs(txData.Xdd(:)).^2)) * 100;
    results.evmOFDM = sqrt(mean(abs(results.Xhat_ofdm(:) - txData.Xofdm(:)).^2)) / sqrt(mean(abs(txData.Xofdm(:)).^2)) * 100;

    if print_flag
        fprintf('\n--- Single-Point Recovery Results (SNR = %d dB | %s) ---\n', SNRdB, params.MOD_TYPE);
        fprintf('  OTFS -> BER: %.5f | EVM: %6.2f%%\n', results.berOTFS, results.evmOTFS);
        fprintf('  OFDM -> BER: %.5f | EVM: %6.2f%%\n', results.berOFDM, results.evmOFDM);
        fprintf('---------------------------------------------------------------\n');
    end

    %% 5. Optional Stage 6 Diagnostic Plot
    if plot_flag
        figure('Name', sprintf('Stage 6: Equalized Constellations & BER (SNR = %d dB | %s)', SNRdB, params.MOD_TYPE), 'NumberTitle', 'off');

        subplot(1, 3, 1);
        plot(real(results.Xhat_otfs(:)), imag(results.Xhat_otfs(:)), 'b.', 'MarkerSize', 8);
        grid on; axis equal; xlim([-1.6 1.6]); ylim([-1.6 1.6]);
        title(sprintf('OTFS Equalized (EVM: %.1f%%)', results.evmOTFS));
        xlabel('In-Phase (I)'); ylabel('Quadrature (Q)');

        subplot(1, 3, 2);
        plot(real(results.Xhat_ofdm(:)), imag(results.Xhat_ofdm(:)), 'r.', 'MarkerSize', 8);
        grid on; axis equal; xlim([-1.6 1.6]); ylim([-1.6 1.6]);
        title(sprintf('OFDM Equalized (EVM: %.1f%%)', results.evmOFDM));
        xlabel('In-Phase (I)'); ylabel('Quadrature (Q)');

        subplot(1, 3, 3);
        b = bar(categorical({'OTFS', 'OFDM'}), [results.berOTFS, results.berOFDM]);
        b.FaceColor = 'flat';
        b.CData(1, :) = [0.0 0.45 0.74];
        b.CData(2, :) = [0.85 0.33 0.10];
        grid on;
        title(sprintf('BER Comparison (SNR = %d dB)', SNRdB));
        ylabel('Bit Error Rate (BER)');
    end
end