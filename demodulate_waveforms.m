function rxGrid = demodulate_waveforms(rxSig, txData, params, plot_flag)
% DEMODULATE_WAVEFORMS Trims channel delay extension and demodulates the
% received OTFS and OFDM time-domain signals back to their 2D domains.

    if nargin < 4
        plot_flag = false;
    end

    %% 1. Trim Channel Delay Extension & Demodulate
    rxGrid.rxOTFS_trim = rxSig.otfs(1:params.numSamps);
    rxGrid.Ydd         = helperOTFSdemod(rxGrid.rxOTFS_trim, params.M, params.padLen, 0, params.padType);

    rxGrid.rxOFDM_trim = rxSig.ofdm(1:params.numSamps);
    rxGrid.Yofdm       = ofdmdemod(rxGrid.rxOFDM_trim, params.M, params.padLen);

    %% 2. Optional Stage 4 Diagnostic Plot
    if plot_flag
        figure('Name', sprintf('Stage 4: Original vs. Demodulated Grids (%s)', params.MOD_TYPE), 'NumberTitle', 'off');

        subplot(2, 2, 1);
        imagesc(0:params.N-1, 0:params.M-1, abs(txData.Xdd));
        title('Original OTFS Grid (|X_{dd}|)');
        xlabel('Doppler Index (k)'); ylabel('Delay Index (l)'); colorbar;

        subplot(2, 2, 2);
        imagesc(0:params.N-1, 0:params.M-1, abs(rxGrid.Ydd));
        title('Demodulated OTFS Grid (|Y_{dd}|)');
        xlabel('Doppler Index (k)'); ylabel('Delay Index (l)'); colorbar;

        subplot(2, 2, 3);
        imagesc(0:params.N-1, 0:params.M-1, abs(txData.Xofdm));
        title('Original OFDM Grid (|X_{ofdm}|)');
        xlabel('Symbol Index (n)'); ylabel('Subcarrier Index (m)'); colorbar;

        subplot(2, 2, 4);
        imagesc(0:params.N-1, 0:params.M-1, abs(rxGrid.Yofdm));
        title('Demodulated OFDM Grid (|Y_{ofdm}|)');
        xlabel('Symbol Index (n)'); ylabel('Subcarrier Index (m)'); colorbar;
    end
end