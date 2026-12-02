function txData = generate_data_grids(params, plot_flag)
% GENERATE_DATA_GRIDS Generates random bit streams and maps them to M x N
% Delay-Doppler (OTFS) and Time-Frequency (OFDM) symbol grids using the
% selected modulation scheme ('QPSK' or '16QAM').

    if nargin < 2
        plot_flag = false;
    end

    numSyms = params.M * params.N;

    %% 1. Generate Independent Random Bit Streams
    txData.bitsOTFS = randi([0 1], params.bitsPerSym, numSyms);
    txData.bitsOFDM = randi([0 1], params.bitsPerSym, numSyms);

    %% 2. Switchable Symbol Modulation (Unit Average Power)
    switch params.MOD_TYPE
        case 'QPSK'
            symsOTFS  = pskmod(txData.bitsOTFS, 4, pi/4, InputType="bit");
            symsOFDM  = pskmod(txData.bitsOFDM, 4, pi/4, InputType="bit");
            txData.Es = mean(abs(pskmod(0:3, 4, pi/4)).^2);

        case '16QAM'
            symsOTFS  = qammod(txData.bitsOTFS, 16, InputType="bit", UnitAveragePower=true);
            symsOFDM  = qammod(txData.bitsOFDM, 16, InputType="bit", UnitAveragePower=true);
            txData.Es = 1.0;

        otherwise
            error('Unsupported MOD_TYPE: %s', params.MOD_TYPE);
    end

    %% 3. Reshape into M x N Grids
    txData.Xdd   = reshape(symsOTFS, params.M, params.N);   % Delay-Doppler grid
    txData.Xofdm = reshape(symsOFDM, params.M, params.N);   % Time-Frequency grid

    %% 4. Optional Stage 1 Diagnostic Plot
    if plot_flag
        figure('Name', sprintf('Stage 1: Data Grids & Constellation (%s)', params.MOD_TYPE), 'NumberTitle', 'off');

        subplot(1, 3, 1);
        imagesc(0:params.N-1, 0:params.M-1, abs(txData.Xdd));
        title(sprintf('X_{dd}: OTFS Data Grid (%s)', params.MOD_TYPE));
        xlabel('Doppler Index (k)'); ylabel('Delay Index (l)'); colorbar;

        subplot(1, 3, 2);
        imagesc(0:params.N-1, 0:params.M-1, abs(txData.Xofdm));
        title(sprintf('X_{ofdm}: OFDM Data Grid (%s)', params.MOD_TYPE));
        xlabel('OFDM Symbol Index (n)'); ylabel('Subcarrier Index (m)'); colorbar;

        subplot(1, 3, 3);
        plot(real(symsOTFS), imag(symsOTFS), 'bo', 'MarkerFaceColor', 'b', 'MarkerSize', 5);
        grid on; axis equal;
        xlim([-1.5 1.5]); ylim([-1.5 1.5]);
        xlabel('In-Phase (I)'); ylabel('Quadrature (Q)');
        title(sprintf('Tx Constellation (%s)', params.MOD_TYPE));
    end
end