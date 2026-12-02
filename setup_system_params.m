function params = setup_system_params(MOD_TYPE, SNR_range, ref_SNR, plot_flag)
% SETUP_SYSTEM_PARAMS Initializes waveform, grid, and 3-target channel parameters.

    if nargin < 4
        plot_flag = false;
    end

    %% 1. Store Top-Level Controls
    params.MOD_TYPE  = upper(MOD_TYPE);
    params.SNR_range = SNR_range;
    params.ref_SNR   = ref_SNR;

    switch params.MOD_TYPE
        case 'QPSK'
            params.modOrder   = 4;
            params.bitsPerSym = 2;
        case '16QAM'
            params.modOrder   = 16;
            params.bitsPerSym = 4;
        otherwise
            error('Invalid MOD_TYPE. Use ''QPSK'' or ''16QAM''.');
    end

    %% 2. Frame & RF Parameters
    params.M       = 64;             % Delay bins / OFDM subcarriers
    params.N       = 30;             % Doppler bins / OFDM symbols per frame
    params.padLen  = 10;             % Zero-pad / Cyclic Prefix length
    params.padType = 'ZP';           % OTFS padding type
    params.df      = 15e3;           % Subcarrier spacing (15 kHz)
    params.fc      = 5e9;            % Carrier frequency (5 GHz)
    params.c       = physconst('LightSpeed');

    % Derived Timing & Resolution Metrics
    params.fsamp          = params.M * params.df;                  % 960 kHz
    params.Meff           = params.M + params.padLen;              % 74 samples/symbol
    params.T              = params.Meff / params.fsamp;            % Subsymbol duration (s)
    params.numSamps       = params.Meff * params.N;                % 2220 samples/frame
    params.dopplerRes_Hz  = 1 / (params.N * params.T);             % ~389.6 Hz/bin
    params.velocityRes_kmh = (params.dopplerRes_Hz * params.c / params.fc) * 3.6; % ~84.1 km/h/bin

    %% 3. Deterministic 3-Target Multipath Channel Setup
    % Path 1: Static clutter (0 km/h) -> Valid for both OFDM & OTFS
    % Path 2: Moderate mobility (~168 km/h) -> OFDM degrades, OTFS exact
    % Path 3: Extreme mobility (~505 km/h)  -> OFDM fails, OTFS exact
    params.chanParams.pathDelays       = [0, 5, 8];                % Delay in samples
    params.chanParams.pathGains        = [1, 0.7, 0.5];            % Deterministic path gains
    params.chanParams.pathDopplers     = [0, 2, 6];                % Integer Doppler bins
    params.chanParams.pathDopplerFreqs = params.chanParams.pathDopplers * params.dopplerRes_Hz;

    % Physical ground-truth values for verification
    params.trueDelays_us   = (params.chanParams.pathDelays / params.fsamp) * 1e6;
    params.trueSpeeds_kmh  = params.chanParams.pathDopplers * params.velocityRes_kmh;

    %% 4. Command Window Summary
    fprintf('========================================================\n');
    fprintf('   STAGE 0: SYSTEM PARAMETERS INITIALIZED (%s)\n', params.MOD_TYPE);
    fprintf('========================================================\n');
    fprintf('  Grid Size (M x N)   : %d x %d (%d symbols/frame)\n', params.M, params.N, params.M*params.N);
    fprintf('  Doppler Resolution  : %.2f Hz (%.2f km/h per bin)\n', params.dopplerRes_Hz, params.velocityRes_kmh);
    for p = 1:length(params.chanParams.pathDelays)
        fprintf('  Target %d Ground Truth: Delay = %.2f us | Speed = %.1f km/h (Bin %d)\n', ...
            p, params.trueDelays_us(p), params.trueSpeeds_kmh(p), params.chanParams.pathDopplers(p));
    end
    fprintf('========================================================\n\n');

    %% 5. Optional Stage 0 Diagnostic Plot
    if plot_flag
        figure('Name', 'Stage 0: Ground-Truth Target Delay-Doppler Profile', 'NumberTitle', 'off');
        stem3(params.trueSpeeds_kmh, params.trueDelays_us, abs(params.chanParams.pathGains), ...
            'filled', 'LineWidth', 2, 'MarkerSize', 8, 'Color', [0.1 0.4 0.8]);
        grid on; box on;
        xlabel('Target Speed (km/h)');
        ylabel('Path Delay (\mus)');
        zlabel('Path Gain |h_p|');
        title(sprintf('Stage 0: 3-Target Physical Channel Profile (%s)', params.MOD_TYPE));
        view([-35, 30]);
    end
end