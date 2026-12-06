function sonify_stress_strain_app()
    % SONIFY_STRESS_STRAIN_APP Interactive uifigure app to explore and sonify
    % tensile stress-strain behavior across selectable material presets.

    presets = getMaterialPresets();
    names = fieldnames(presets);

    fig = uifigure( ...
        'Name', 'Interactive Stress-Strain Sonification', ...
        'Position', [120, 100, 1020, 560], ...
        'Color', [0.96, 0.97, 0.98]);

    gridMain = uigridlayout(fig, [1, 2]);
    gridMain.ColumnWidth = {290, '1x'};
    gridMain.Padding = [12, 12, 12, 12];
    gridMain.ColumnSpacing = 12;

    %% Left panel: Material selector and audio controls
    ctrlPanel = uipanel(gridMain, ...
        'Title', 'Material & Sound Controls', ...
        'FontWeight', 'bold', ...
        'FontSize', 13, ...
        'BackgroundColor', 'white');

    ctrlGrid = uigridlayout(ctrlPanel, [10, 1]);
    ctrlGrid.RowHeight = {22, 32, 22, 130, 38, 38, 22, 110, 12, '1x'};
    ctrlGrid.RowSpacing = 6;

    uilabel(ctrlGrid, 'Text', 'Select Material:', 'FontWeight', 'bold');
    ddMat = uidropdown(ctrlGrid, ...
        'Items', names, ...
        'Value', names{1});

    uilabel(ctrlGrid, 'Text', 'Material Properties:', 'FontWeight', 'bold');
    lblProps = uilabel(ctrlGrid, ...
        'Text', '', ...
        'FontSize', 11.5, ...
        'WordWrap', 'on', ...
        'VerticalAlignment', 'top', ...
        'FontColor', [0.22, 0.25, 0.28]);

    btnPlay = uibutton(ctrlGrid, ...
        'Text', 'Play Sonification', ...
        'FontWeight', 'bold', ...
        'BackgroundColor', [0.15, 0.45, 0.75], ...
        'FontColor', 'white');

    btnStop = uibutton(ctrlGrid, ...
        'Text', 'Stop Sound', ...
        'FontWeight', 'bold', ...
        'BackgroundColor', [0.75, 0.28, 0.22], ...
        'FontColor', 'white');

    uilabel(ctrlGrid, 'Text', 'How to Listen:', 'FontWeight', 'bold');
    uilabel(ctrlGrid, ...
        'Text', sprintf(['Pitch: rises with stress\n' ...
                       'Detuning/overtones: plastic flow\n' ...
                       'Snap: fracture event']), ...
        'FontSize', 11, ...
        'WordWrap', 'on', ...
        'VerticalAlignment', 'top', ...
        'FontColor', [0.38, 0.40, 0.44]);

    %% Right panel: Stress-strain plot
    ax = uiaxes(gridMain);
    grid(ax, 'on');
    xlabel(ax, 'Strain \epsilon (%)');
    ylabel(ax, 'Engineering Stress \sigma (MPa)');

    audioObj = [];
    ddMat.ValueChangedFcn = @(~, ~) updateAndPlay(false);
    btnPlay.ButtonPushedFcn = @(~, ~) updateAndPlay(true);
    btnStop.ButtonPushedFcn = @(~, ~) stopAudio();
    fig.CloseRequestFcn = @(~, ~) closeApp();

    % Initial draw without auto-playing on launch
    updateAndPlay(false);

    function closeApp()
        stopAudio();
        delete(fig);
    end

    function stopAudio()
        if ~isempty(audioObj) && isvalid(audioObj)
            stop(audioObj);
        end
    end

    function updateAndPlay(shouldPlay)
        stopAudio();

        matKey = ddMat.Value;
        p = presets.(matKey);

        lblProps.Text = sprintf([ ...
            '%s\n' ...
            'E = %.0f GPa | \\sigma_y = %.0f MPa\n' ...
            'UTS = %.0f MPa | \\epsilon_f = %.1f%%'], ...
            p.description, p.E / 1e3, p.sigmaY, p.sigmaUTS, p.epsFrac * 100);

        [eps, sigma, plasticFlag, epsY] = simulateTensileCurve(p, 400);

        cla(ax);
        hold(ax, 'on');
        plot(ax, eps * 100, sigma, 'LineWidth', 2.4, 'Color', p.color);
        xline(ax, epsY * 100, '--', 'Yield (\sigma_y)', 'LabelOrientation', 'horizontal');
        plot(ax, eps(end) * 100, sigma(end), 'ro', 'MarkerFaceColor', 'r', 'MarkerSize', 7);
        xlim(ax, [0, max(eps * 100) * 1.08]);
        ylim(ax, [0, max(sigma) * 1.15]);
        title(ax, sprintf('Tensile Curve: %s', matKey));
        hold(ax, 'off');

        if shouldPlay
            fs = 22050;
            durationSec = 3.8;
            sig = synthesizeTensileAudio(sigma, plasticFlag, p.sigmaUTS, durationSec, fs);
            audioObj = audioplayer(sig, fs);
            play(audioObj);
        end
    end
end

function presets = getMaterialPresets()
    presets.Structural_Steel = struct( ...
        'description', 'Ductile structural steel with clear yield & hardening.', ...
        'E', 200e3, 'sigmaY', 350, 'sigmaUTS', 520, ...
        'epsFrac', 0.22, 'neckStart', 0.14, 'neckDrop', 0.28, ...
        'color', [0.12, 0.45, 0.78]);

    presets.Annealed_Copper = struct( ...
        'description', 'Soft, high-ductility copper with prolonged plastic flow.', ...
        'E', 110e3, 'sigmaY', 70, 'sigmaUTS', 220, ...
        'epsFrac', 0.42, 'neckStart', 0.28, 'neckDrop', 0.35, ...
        'color', [0.78, 0.42, 0.14]);

    presets.Aluminum_6061 = struct( ...
        'description', 'Medium-strength alloy with higher yield-to-UTS ratio.', ...
        'E', 69e3, 'sigmaY', 275, 'sigmaUTS', 310, ...
        'epsFrac', 0.15, 'neckStart', 0.09, 'neckDrop', 0.22, ...
        'color', [0.18, 0.58, 0.45]);

    presets.Brittle_Cast_Iron = struct( ...
        'description', 'Low-ductility material; snaps shortly after yielding.', ...
        'E', 120e3, 'sigmaY', 180, 'sigmaUTS', 210, ...
        'epsFrac', 0.025, 'neckStart', 0.018, 'neckDrop', 0.12, ...
        'color', [0.55, 0.22, 0.48]);
end

function [eps, sigma, plasticFlag, epsY] = simulateTensileCurve(p, nPts)
    eps = linspace(0, p.epsFrac, nPts);
    sigma = zeros(1, nPts);
    plasticFlag = false(1, nPts);
    epsY = p.sigmaY / p.E;

    for i = 1:nPts
        e = eps(i);
        if e <= epsY
            sigma(i) = p.E * e;
            plasticFlag(i) = false;
        elseif e <= p.neckStart && p.neckStart > epsY
            plasticFlag(i) = true;
            tHard = (e - epsY) / (p.neckStart - epsY);
            sigma(i) = p.sigmaY + (p.sigmaUTS - p.sigmaY) * (tHard ^ 0.65);
        else
            plasticFlag(i) = true;
            denom = max(p.epsFrac - p.neckStart, 1e-6);
            tNeck = max(0, min(1, (e - p.neckStart) / denom));
            sigma(i) = p.sigmaUTS * (1 - p.neckDrop * (tNeck ^ 1.5));
        end
    end
end

function sig = synthesizeTensileAudio(sigma, plasticFlag, sigmaMaxRef, durationSec, fs)
    nSamples = round(durationSec * fs);
    nPts = numel(sigma);
    axisNorm = linspace(1, nPts, nSamples)';

    stressNorm = max(0, min(1.2, interp1(1:nPts, sigma / max(sigmaMaxRef, 1), axisNorm, 'linear')));
    plastNorm  = max(0, min(1.0, interp1(1:nPts, double(plasticFlag), axisNorm, 'linear')));

    fBase = 190 + 340 * stressNorm;
    fDetune = fBase .* (1 + 0.035 * plastNorm);

    ph1 = 2 * pi * cumsum(fBase) / fs;
    ph2 = 2 * pi * cumsum(fDetune) / fs;
    overtoneMix = 0.08 + 0.22 * plastNorm;

    sig = 0.65 * sin(ph1) + 0.35 * sin(ph2) + overtoneMix .* sin(2 * ph1);

    snapStart = round(0.96 * nSamples);
    snapLen = min(round(0.03 * fs), nSamples - snapStart + 1);
    if snapLen > 5
        tSnap = (0:snapLen-1)' / fs;
        snapWave = exp(-tSnap / 0.005) .* sin(2 * pi * 1650 * tSnap);
        sig(snapStart:snapStart+snapLen-1) = sig(snapStart:snapStart+snapLen-1) + 0.9 * snapWave;
    end

    fadeN = round(0.02 * fs);
    sig(1:fadeN) = sig(1:fadeN) .* linspace(0, 1, fadeN)';
    sig(end-fadeN+1:end) = sig(end-fadeN+1:end) .* linspace(1, 0, fadeN)';
    sig = 0.85 * (sig / max(abs(sig)));
end