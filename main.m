%% ========================================================================
%  OTFS vs. OFDM Performance & Velocity Estimation in High-Mobility Channels
%  ========================================================================
clear; clc; close all;

%%% 1. Top-Level Simulation Controls
MOD_TYPE  = '16QAM';          % Switchable Modulation: 'QPSK' or '16QAM'
SNR_range = 0:2:20;          % 11 SNR test points (dB)
ref_SNR   = 20;              % Reference SNR (dB) for single-point stage diagnostics


%%% 2. Stage-by-Stage Plot Control Flags
flags.plot_params   = false;   % Stage 0: Plot target Delay-Doppler & velocity profile
flags.plot_grids    = false;   % Stage 1: Plot OTFS & OFDM data grids
flags.plot_tx       = false;   % Stage 2: Plot time-domain modulated signals
flags.plot_channel  = false;   % Stage 3: Plot received signals after channel + AWGN
flags.plot_rx       = false;   % Stage 4: Plot raw demodulated grids (Ydd vs Yofdm)
flags.plot_pilots   = true;    % Stage 5a: Plot OTFS single-impulse vs. OFDM full-pilot grid
flags.plot_chan_est = false;   % Stage 5b: Plot 3D estimated channels (Hdd vs Hofdm)
flags.plot_eq       = false;   % Stage 6: Plot equalized constellations & single-point BER
flags.plot_sweep    = true;    % Stage 7: Plot final BER & EVM vs. SNR curves

%% 3. Stage 0: System Parameter Initialization
params = setup_system_params(MOD_TYPE, SNR_range, ref_SNR, flags.plot_params);

%% 4. Stage 1: Data Bit Generation & Switchable Modulation
txData = generate_data_grids(params, flags.plot_grids);

%% 5. Stage 2: Time-Domain Waveform Modulation (OTFS & OFDM)
txSig = modulate_waveforms(txData, params, flags.plot_tx);

%% 6. Stage 3: High-Mobility Multipath Doppler Channel + AWGN (at ref_SNR)
rxSig = apply_multipath_channel(txSig, params, params.ref_SNR, flags.plot_channel);

%% 7. Stage 4: Demodulate Received Signals to 2D Grids
rxGrid = demodulate_waveforms(rxSig, txData, params, flags.plot_rx);

%% 8. Stage 5: Pilot-Based Channel Estimation & Target Velocity Extraction
chanEst = estimate_channel_and_speeds(txData, params, params.ref_SNR, flags.plot_pilots, flags.plot_chan_est, true);

%% 9. Stage 6: Equalization, Demapping & Single-Point Metrics
singleRes = equalize_and_demap(rxGrid, chanEst, txData, params, params.ref_SNR, flags.plot_eq, true);

%% 10. Stage 7: Full SNR Sweep (0:2:20 dB) & Comparative Performance Curves
sweepRes = run_snr_sweep(txData, txSig, params, flags.plot_sweep);