function txSig = modulate_waveforms(txData, params, plot_flag)
% MODULATE_WAVEFORMS Converts the M x N Delay-Doppler (OTFS) and
% Time-Frequency (OFDM) symbol grids into time-domain baseband signals.

    if nargin < 3
        plot_flag = false;
    end

    %% 1. Modulate Data Grids into Time-Domain Waveforms
    txSig.otfs = helperOTFSmod(txData.Xdd, params.padLen, params.padType);
    txSig.ofdm = ofdmmod(txData.Xofdm, params.M, params.padLen);

    %% 2. Optional Stage 2 Diagnostic Plot
    if plot_flag
        figure('Name', sprintf('Stage 2: Modulated Time-Domain Waveforms (%s)', params.MOD_TYPE), 'NumberTitle', 'off');

        subplot(2, 1, 1);
        plot(0:length(txSig.otfs)-1, abs(txSig.otfs), 'Color', [0.0 0.45 0.74]);
        grid on;
        title(sprintf('OTFS Time-Domain Tx Signal Magnitude (%s)', params.MOD_TYPE));
        xlabel('Sample Index'); ylabel('|x_{OTFS}[n]|');
        xlim([0 length(txSig.otfs)-1]);

        subplot(2, 1, 2);
        plot(0:length(txSig.ofdm)-1, abs(txSig.ofdm), 'Color', [0.85 0.33 0.10]);
        grid on;
        title(sprintf('OFDM Time-Domain Tx Signal Magnitude (%s)', params.MOD_TYPE));
        xlabel('Sample Index'); ylabel('|x_{OFDM}[n]|');
        xlim([0 length(txSig.ofdm)-1]);
    end
end