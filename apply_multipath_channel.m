function rxSig = apply_multipath_channel(txSig, params, SNRdB, plot_flag)
% APPLY_MULTIPATH_CHANNEL Passes the OTFS and OFDM time-domain signals
% through the 3-target multipath Doppler channel and adds AWGN at SNRdB.

    if nargin < 4
        plot_flag = false;
    end

    %% 1. Apply 3-Path Multipath + Doppler Channel
    dopplerOutOTFS = dopplerChannel(txSig.otfs, params.fsamp, params.chanParams);
    dopplerOutOFDM = dopplerChannel(txSig.ofdm, params.fsamp, params.chanParams);

    %% 2. Add AWGN Noise at Specified SNR (dB)
    rxSig.otfs = awgn(dopplerOutOTFS, SNRdB, 'measured');
    rxSig.ofdm = awgn(dopplerOutOFDM, SNRdB, 'measured');

    %% 3. Optional Stage 3 Diagnostic Plot
    if plot_flag
        figure('Name', sprintf('Stage 3: Received Waveforms After Channel + AWGN (SNR = %d dB)', SNRdB), 'NumberTitle', 'off');

        subplot(2, 1, 1);
        plot(0:length(rxSig.otfs)-1, abs(rxSig.otfs), 'Color', [0.0 0.45 0.74]);
        grid on;
        title(sprintf('OTFS Rx Signal Magnitude (SNR = %d dB)', SNRdB));
        xlabel('Sample Index'); ylabel('|r_{OTFS}[n]|');
        xlim([0 length(rxSig.otfs)-1]);

        subplot(2, 1, 2);
        plot(0:length(rxSig.ofdm)-1, abs(rxSig.ofdm), 'Color', [0.85 0.33 0.10]);
        grid on;
        title(sprintf('OFDM Rx Signal Magnitude (SNR = %d dB)', SNRdB));
        xlabel('Sample Index'); ylabel('|r_{OFDM}[n]|');
        xlim([0 length(rxSig.ofdm)-1]);
    end
end