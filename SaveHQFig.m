function SaveHQFig(hFig, outputDir, filename, varargin)
% SAVEHQFIG Formats and saves publication-quality figures using export_fig.
%
% USAGE:
%   SaveHQFig(gcf, 'C:\MyDocs\Figs', 'ResultsPlot');
%   SaveHQFig(gcf, 'output', 'Fig1', 'ColorScheme', 'Dark', 'Background', 'Transparent');
%   SaveHQFig(gcf, 'output', 'Fig1', 'ColorScheme', {'Light', 'Dark'}, 'Background', 'White');
%
% INPUTS:
%   hFig      - Handle to the figure.
%   outputDir - Target directory path (will be created if it doesn't exist).
%   filename  - Base filename (without extension).
%
% OPTIONAL PARAMETERS (Name-Value):
%   'Style'       - 'Screen' (default), 'Paper', 'Poster', or 'CJ'.
%   'ColorScheme'  - 'Light' (default) or 'Dark', or cell array like {'Light', 'Dark'}.
%                    'Light' = black text/axes on white/transparent background
%                    'Dark'  = white text/axes on black/transparent background
%   'Background'   - 'White' (default), 'Black', or 'Transparent'.
%                    Controls the actual background fill color.
%   'Formats'      - Cell array of extensions. Default {'png'}.
%                    Use {'fig','png'} for reproducible analysis outputs,
%                    {'png','eps'} for publication/vector outputs.
%   'ExportBackend' - 'auto' (default), 'export_fig', or 'exportgraphics'.
%                    Auto uses exportgraphics for raster figures containing
%                    tiled-layout legends because export_fig relocates them.
%   'ExportPaddingInches' - Optional nonnegative padding used by
%                    exportgraphics. Empty uses the MATLAB default.
%   'Metadata'     - Optional provenance struct written to
%                    filename.provenance.json. Recommended fields:
%                    DataPaths, DataScope, ProcessingCode,
%                    GenerationCommand, AnalysisNotes.
%   'Width'        - Figure width (default depends on Style).
%   'AspectRatio'  - Height/Width ratio. If empty, maintains current aspect.
%   'Resolution'   - DPI for raster formats (default 300).
%   'SquareAxes'   - true/false. If true, forces axes to be square (default: auto-detect).
%                    Auto-detection: enabled when X and Y ranges are equal (within 1%).
%                    Use this for square matrices, heatmaps, etc.
%                    Figure size is automatically adjusted to maintain font scale.
%   'AutoDetectSquareAxes' - true/false (default true). Set false when
%                    SquareAxes=false must be enforced explicitly.
%   'NoCrop'       - true/false. If empty, defaults true for Style='CJ' and
%                    false otherwise.
%   'AutoFitLegends' - true/false. If empty, defaults true for Style='CJ'.
%                    Shrinks/clamps legends inside the exported canvas after resizing.
%   'PreserveTiledLegendLayout' - true/false (default true). Leaves legends
%                    assigned to tiledlayout north/south/east/west tiles under
%                    layout-manager control instead of rewriting Position.
%   'LegendFontSize' - Optional explicit legend font size. Defaults to style font size.
%   'MinimumLegendFontSize' - Smallest size allowed during auto-fit (default 8).
%   'LegendMargin' - Normalized figure margin used when clamping legends (default 0.015).
%   'PreserveFontSizes' - true/false (default false). Keeps the figure's
%                    object-specific font hierarchy; an explicit
%                    LegendFontSize still overrides legend text.
%   'AxesClipping' - 'preserve' (default), 'on', or 'off'. This controls
%                    axes clipping during export and is restored afterward.

    %% 1. Parse Inputs
    p = inputParser;
    addRequired(p, 'hFig', @(x) isgraphics(x, 'figure'));
    addRequired(p, 'outputDir', @(x) ischar(x) || isstring(x));
    addRequired(p, 'filename', @(x) ischar(x) || isstring(x));
    addParameter(p, 'Style', 'Screen', @(x) any(validatestring(char(x), {'Screen', 'Paper', 'Poster', 'CJ'})));
    addParameter(p, 'ColorScheme', {'Light'}, @(x) ischar(x) || isstring(x) || iscell(x));
    addParameter(p, 'Background', 'White', @(x) any(validatestring(char(x), {'White', 'Black', 'Transparent'})));
    addParameter(p, 'Formats', {'png'}, @(x) iscell(x) || isstring(x) || ischar(x));
    addParameter(p, 'ExportBackend', 'auto', ...
        @(x) any(validatestring(char(x), ...
        {'auto', 'export_fig', 'exportgraphics'})));
    addParameter(p, 'ExportPaddingInches', [], ...
        @(x) isempty(x) || (isnumeric(x) && isscalar(x) && x >= 0));
    addParameter(p, 'Width', [], @isnumeric);
    addParameter(p, 'AspectRatio', [], @isnumeric);
    addParameter(p, 'Resolution', 300, @isnumeric);
    addParameter(p, 'SquareAxes', false, @islogical);
    addParameter(p, 'AutoDetectSquareAxes', true, @islogical);
    addParameter(p, 'NoCrop', [], @(x) isempty(x) || islogical(x));
    addParameter(p, 'AutoFitLegends', [], @(x) isempty(x) || islogical(x));
    addParameter(p, 'PreserveTiledLegendLayout', true, @islogical);
    addParameter(p, 'LegendFontSize', [], @(x) isempty(x) || (isnumeric(x) && isscalar(x) && x > 0));
    addParameter(p, 'MinimumLegendFontSize', 8, @(x) isnumeric(x) && isscalar(x) && x > 0);
    addParameter(p, 'LegendMargin', 0.015, @(x) isnumeric(x) && isscalar(x) && x >= 0 && x < 0.2);
    addParameter(p, 'PreserveFontSizes', false, @islogical);
    addParameter(p, 'AxesClipping', 'preserve', ...
        @(x) any(validatestring(char(x), {'preserve', 'on', 'off'})));
    addParameter(p, 'LineWidth', [], @(x) isempty(x) || (isnumeric(x) && isscalar(x) && x > 0));
    addParameter(p, 'Markers', 'preserve', @(x) any(validatestring(char(x), {'on', 'off', 'preserve'})));
    addParameter(p, 'Metadata', struct(), @(x) isempty(x) || isstruct(x));
    parse(p, hFig, outputDir, filename, varargin{:});
    
    opts = p.Results;
    outputDir = char(outputDir);
    filename = char(filename);
    opts.Style = validatestring(char(opts.Style), {'Screen', 'Paper', 'Poster', 'CJ'});
    opts.Formats = normalizeFormats(opts.Formats);
    opts.ExportBackend = validatestring(char(opts.ExportBackend), ...
        {'auto', 'export_fig', 'exportgraphics'});
    opts.Markers = validatestring(char(opts.Markers), {'on', 'off', 'preserve'});
    opts.AxesClipping = validatestring(char(opts.AxesClipping), ...
        {'preserve', 'on', 'off'});
    if strcmpi(opts.Style, 'CJ') && strcmpi(opts.Markers, 'preserve')
        opts.Markers = 'off';
    end
    if isempty(opts.NoCrop)
        opts.NoCrop = strcmpi(opts.Style, 'CJ');
    end
    if isempty(opts.AutoFitLegends)
        opts.AutoFitLegends = strcmpi(opts.Style, 'CJ');
    end

    % Normalize ColorScheme to a cell array and validate
    if ischar(opts.ColorScheme) || isstring(opts.ColorScheme)
        colorSchemes = cellstr(string(opts.ColorScheme));
    else
        colorSchemes = opts.ColorScheme;
    end
    
    for i = 1:length(colorSchemes)
        colorSchemes{i} = validatestring(colorSchemes{i}, {'Light', 'Dark'});
    end
    
    % Validate Background
    bgType = validatestring(char(opts.Background), {'White', 'Black', 'Transparent'});

    % Create Output Directory if it doesn't exist
    if ~exist(outputDir, 'dir')
        mkdir(outputDir);
    end
    
    % Auto-detect if axes should be square
    if opts.AutoDetectSquareAxes && ~opts.SquareAxes
        axesList = findobj(hFig, 'Type', 'Axes');
        for ax = axesList'
            xLim = ax.XLim;
            yLim = ax.YLim;
            xRange = diff(xLim);
            yRange = diff(yLim);
            
            % If ranges are equal (within 1% tolerance), auto-enable square axes
            if abs(xRange - yRange) / max(xRange, yRange) < 0.01
                opts.SquareAxes = true;
                fprintf('Auto-detected square data range, enabling SquareAxes mode.\n');
                break;
            end
        end
    end

    %% 2. Backup Current State
    oldState.Position = hFig.Position;
    oldState.Units = hFig.Units;
    oldState.Color = hFig.Color;
    oldState.InvertHardcopy = hFig.InvertHardcopy;
    oldState.PaperPositionMode = hFig.PaperPositionMode;
    if isprop(hFig, 'PaperUnits'), oldState.PaperUnits = hFig.PaperUnits; end
    if isprop(hFig, 'PaperSize'), oldState.PaperSize = hFig.PaperSize; end
    
    allFonts = findall(hFig, '-property', 'FontSize');
    oldState.Fonts = getPropertyCell(allFonts, 'FontSize');
    allLines = findall(hFig, '-property', 'LineWidth');
    oldState.Lines = getPropertyCell(allLines, 'LineWidth');
    allMarkerLines = findall(hFig, 'Type', 'Line');
    oldState.LineMarkers = getPropertyCell(allMarkerLines, 'Marker');
    oldState.LineMarkerSizes = getPropertyCell(allMarkerLines, 'MarkerSize');
    oldState.ClippingAxes = findall(hFig, '-property', 'Clipping');
    oldState.AxesClipping = getPropertyCell(oldState.ClippingAxes, 'Clipping');
    [oldState.TiledLegends, oldState.TiledLegendTiles] = ...
        localCaptureTiledLegendLayout(hFig);
    
    % Restore automatically when function ends or crashes
    cleanupObj = onCleanup(@() restoreFigure(hFig, oldState, allFonts, allLines, allMarkerLines));

    %% 3. Apply Common Geometry/Style
    switch opts.Style
        case 'Screen'
            baseFontSize = 16; baseLineWidth = 3; markerSize = 80; defWidth = 8;
        case 'Paper'
            baseFontSize = 10; baseLineWidth = 1; markerSize = 25; defWidth = 6;
        case 'Poster'
            baseFontSize = 24; baseLineWidth = 3; markerSize = 100; defWidth = 15;
        case 'CJ'
            baseFontSize = 14; baseLineWidth = 1.5; markerSize = 36; defWidth = 6;
    end
    if ~isempty(opts.LineWidth)
        baseLineWidth = opts.LineWidth;
    end
    if isempty(opts.LegendFontSize)
        legendFontSize = baseFontSize;
    else
        legendFontSize = opts.LegendFontSize;
    end
    opts.EffectiveLineWidth = baseLineWidth;
    opts.EffectiveLegendFontSize = legendFontSize;
    
    % Increase sizes for square axes to compensate for taller figure
    if opts.SquareAxes && ~strcmpi(opts.Style, 'CJ')
        baseFontSize = baseFontSize * 1.3;
        baseLineWidth = baseLineWidth * 1.3;
    end

    targetWidth = opts.Width;
    if isempty(targetWidth), targetWidth = defWidth; end

    set(hFig, 'Units', 'inches');
    currPos = hFig.Position;
    
    % Calculate target height
    if isempty(opts.AspectRatio)
        if opts.SquareAxes
            % For square axes, make figure square to accommodate 1:1 data
            targetHeight = targetWidth;
        else
            targetHeight = targetWidth * (currPos(4) / currPos(3));
        end
    else
        targetHeight = targetWidth * opts.AspectRatio;
    end
    
    hFig.Position = [1, 1, targetWidth, targetHeight];
    hFig.PaperPositionMode = 'auto';
    if isprop(hFig, 'PaperUnits'), hFig.PaperUnits = 'inches'; end
    if isprop(hFig, 'PaperSize'), hFig.PaperSize = [targetWidth targetHeight]; end
    if isprop(hFig, 'PaperPosition'), hFig.PaperPosition = [0 0 targetWidth targetHeight]; end

    % Apply Font/Line Sizes
    if ~opts.PreserveFontSizes
        set(findall(hFig, '-property', 'FontSize'), 'FontSize', baseFontSize);
    end
    if ~opts.PreserveFontSizes || ~isempty(opts.LegendFontSize)
        set(findall(hFig, 'Type', 'Legend'), 'FontSize', legendFontSize);
    end
    set(findall(hFig, '-property', 'LineWidth'), 'LineWidth', baseLineWidth);
    set(findall(hFig, 'Type', 'Scatter'), 'SizeData', markerSize);
    if strcmpi(opts.Markers, 'off')
        set(findall(hFig, 'Type', 'Line'), 'Marker', 'none');
    elseif strcmpi(opts.Markers, 'on')
        lineObjsForMarkers = findall(hFig, 'Type', 'Line');
        for iLineObj = 1:numel(lineObjsForMarkers)
            if strcmp(lineObjsForMarkers(iLineObj).Marker, 'none')
                lineObjsForMarkers(iLineObj).Marker = 'o';
            end
        end
    end
    
    axesList = findobj(hFig, 'Type', 'Axes');
    for ax = axesList'
        ax.Box = 'on';
        ax.FontName = 'Helvetica';
        ax.LabelFontSizeMultiplier = 1.1;
        ax.TitleFontSizeMultiplier = 1.2;
        ax.LineWidth = baseLineWidth;  % Apply to axes box lines
    end

    if strcmpi(opts.Style, 'CJ') && exist('ApplyCJFigureStyle', 'file') == 2
        ApplyCJFigureStyle(hFig, ...
            'ColorScheme', ternary(strcmpi(bgType, 'Black') || any(strcmpi(colorSchemes, 'Dark')), 'Dark', 'White'), ...
            'LineWidth', baseLineWidth, ...
            'FontSize', baseFontSize, ...
            'LegendFontSize', legendFontSize, ...
            'Markers', opts.Markers, ...
            'MarkerSize', max(4, sqrt(markerSize)), ...
            'SquareAxes', opts.SquareAxes);
        axesList = findobj(hFig, 'Type', 'Axes');
    end

    if opts.PreserveFontSizes
        localRestoreObjectFonts(allFonts, oldState.Fonts);
        if ~isempty(opts.LegendFontSize)
            set(findall(hFig, 'Type', 'Legend'), ...
                'FontSize', legendFontSize);
        end
    end
    if opts.PreserveTiledLegendLayout
        localRestoreTiledLegendLayout(oldState.TiledLegends, ...
            oldState.TiledLegendTiles);
        drawnow;
    end

    if ~strcmpi(opts.AxesClipping, 'preserve')
        set(axesList, 'Clipping', opts.AxesClipping);
    end
    
    % Apply square axes constraint AFTER all other formatting
    if opts.SquareAxes
        for ax = axesList'
            daspect(ax, [1 1 1]);  % Equal data units in all directions
            ax.PlotBoxAspectRatioMode = 'auto';  % Let plot box adjust to data
            
            % Force same tick marks on both axes for truly square appearance
            xLim = ax.XLim;
            yLim = ax.YLim;
            
            % Use the same limits and ticks for both axes
            if abs(diff(xLim) - diff(yLim)) < 1e-6  % If ranges are equal
                % Generate common tick marks
                tickValues = ax.XTick;
                if length(ax.YTick) < length(ax.XTick)
                    tickValues = ax.YTick;  % Use the sparser one
                end
                
                % Apply same ticks to both axes
                ax.XTick = tickValues;
                ax.YTick = tickValues;
            end
        end
        drawnow;  % Force update
    end

    %% 4. Loop Through Color Schemes and Export
    exportedFiles = {};
    for c = 1:length(colorSchemes)
        currentScheme = colorSchemes{c};
        
        % --- A. Apply Color Scheme ---
        applyColorScheme(hFig, currentScheme, axesList);
        
        % --- B. Apply Background ---
        applyBackground(hFig, bgType, axesList);
        drawnow; 
        if opts.AutoFitLegends
            localFitLegendsInFigure(hFig, opts.MinimumLegendFontSize, ...
                opts.LegendMargin, opts.PreserveTiledLegendLayout);
            drawnow;
        end

        % --- C. Determine Export Arguments & Suffix ---
        if opts.NoCrop
            exportArgs = {sprintf('-r%d', opts.Resolution), '-nocrop'};
        else
            exportArgs = {sprintf('-r%d', opts.Resolution)};
        end
        
        % Naming Logic: Append suffix only if requesting multiple color schemes
        if length(colorSchemes) > 1
            suffix = ['_' currentScheme];
        else
            suffix = ''; 
        end
        
        % Transparency/Renderer Logic
        useTransparency = strcmpi(bgType, 'Transparent');
        if useTransparency
            % Set a temporary non-transparent background color for rendering
            % We'll use the opposite of the text color to ensure visibility
            if strcmpi(currentScheme, 'Dark')
                tempBg = [0.01 0.01 0.01];  % Nearly black (not pure black to differentiate)
            else
                tempBg = [0.99 0.99 0.99];  % Nearly white
            end
            hFig.Color = tempBg;
            set(axesList, 'Color', tempBg);
            legObjs = findall(hFig, 'Type', 'Legend');
            set(legObjs, 'Color', tempBg);
            drawnow;
        end
        
        renderer = '-painters';

        % --- D. Export Formats ---
        for i = 1:length(opts.Formats)
            fmt = opts.Formats{i};
            
            % Construct full path: Dir / filename + suffix . fmt
            finalName = fullfile(outputDir, [filename suffix '.' fmt]);
            
            fprintf('Saving (%s, %s bg): %s ... ', currentScheme, bgType, finalName);
            try
                if strcmp(fmt, 'fig')
                    saveas(hFig, finalName);
                else
                    useExportGraphics = localUseExportGraphics(opts, fmt, ...
                        ~isempty(oldState.TiledLegends));
                    if useExportGraphics
                        localExportGraphics(hFig, finalName, fmt, ...
                            opts.Resolution, useTransparency, ...
                            opts.ExportPaddingInches);
                    else
                        export_fig(finalName, ['-' fmt], renderer, ...
                            exportArgs{:}, hFig);
                    end

                    if ~useExportGraphics && useTransparency && ...
                            (strcmp(fmt, 'png') || strcmp(fmt, 'tiff'))
                        makeBackgroundTransparent(finalName, tempBg);
                    end
                end
                exportedFiles{end+1} = finalName; %#ok<AGROW>
                fprintf('Done.\n');
            catch ME
                fprintf('FAILED.\nError: %s\n', ME.message);
            end
        end
    end

    if ~isempty(opts.Metadata)
        writeFigureProvenance(outputDir, filename, opts, exportedFiles);
    end
end

%% Helper Functions

function formats = normalizeFormats(formatsIn)
    if ischar(formatsIn)
        formats = {formatsIn};
    elseif isstring(formatsIn)
        formats = cellstr(formatsIn(:).');
    elseif iscell(formatsIn)
        formats = formatsIn;
    else
        error('Formats must be a char, string array, or cell array.');
    end
    for iFormat = 1:numel(formats)
        formats{iFormat} = lower(regexprep(char(formats{iFormat}), '^\.', ''));
    end
end

function value = ternary(condition, trueValue, falseValue)
    if condition
        value = trueValue;
    else
        value = falseValue;
    end
end

function tf = localUseExportGraphics(opts, format, hasTiledLegend)
    switch opts.ExportBackend
        case 'exportgraphics'
            tf = true;
        case 'export_fig'
            tf = false;
        otherwise
            rasterFormats = {'png', 'jpg', 'jpeg', 'tif', 'tiff'};
            tf = opts.PreserveTiledLegendLayout && hasTiledLegend && ...
                ismember(format, rasterFormats);
    end
end

function localExportGraphics(hFig, finalName, format, resolution, ...
        useTransparency, paddingInches)
    if useTransparency
        backgroundColor = 'none';
    else
        backgroundColor = hFig.Color;
    end
    paddingArgs = {};
    if ~isempty(paddingInches)
        paddingArgs = {'Units', 'inches', 'Padding', paddingInches};
    end
    if ismember(format, {'eps', 'pdf', 'svg'})
        exportgraphics(hFig, finalName, 'ContentType', 'vector', ...
            'BackgroundColor', backgroundColor, paddingArgs{:});
    else
        exportgraphics(hFig, finalName, 'Resolution', resolution, ...
            'BackgroundColor', backgroundColor, paddingArgs{:});
    end
end

function writeFigureProvenance(outputDir, filename, opts, exportedFiles)
    metadata = opts.Metadata;
    requiredFields = {'DataPaths', 'DataScope', 'ProcessingCode', 'GenerationCommand'};
    for iField = 1:numel(requiredFields)
        if ~isfield(metadata, requiredFields{iField})
            warning('SaveHQFig:MissingProvenanceField', ...
                'Metadata.%s is missing from figure provenance.', requiredFields{iField});
        end
    end

    provenance = struct();
    provenance.figure_name = filename;
    provenance.created_datetime = char(datetime('now', ...
        'Format', 'yyyy-MM-dd HH:mm:ss'));
    provenance.matlab_version = version;
    provenance.computer = computer;
    provenance.hostname = getenv('COMPUTERNAME');
    if isempty(provenance.hostname)
        provenance.hostname = getenv('HOSTNAME');
    end
    provenance.user = getenv('USERNAME');
    if isempty(provenance.user)
        provenance.user = getenv('USER');
    end
    provenance.output_files = exportedFiles;
    provenance.metadata = metadata;
    provenance.style = struct( ...
        'style_name', opts.Style, ...
        'color_scheme', {opts.ColorScheme}, ...
        'background', opts.Background, ...
        'formats', {opts.Formats}, ...
        'export_backend', opts.ExportBackend, ...
        'export_padding_inches', opts.ExportPaddingInches, ...
        'width_inches', opts.Width, ...
        'aspect_ratio', opts.AspectRatio, ...
        'resolution_dpi', opts.Resolution, ...
        'square_axes', opts.SquareAxes, ...
        'auto_detect_square_axes', opts.AutoDetectSquareAxes, ...
        'axes_clipping', opts.AxesClipping, ...
        'preserve_tiled_legend_layout', opts.PreserveTiledLegendLayout, ...
        'preserve_font_sizes', opts.PreserveFontSizes, ...
        'line_width', opts.EffectiveLineWidth, ...
        'markers', opts.Markers, ...
        'no_crop', opts.NoCrop);
    provenance.export_code = struct( ...
        'SaveHQFig', which('SaveHQFig'), ...
        'ApplyCJFigureStyle', which('ApplyCJFigureStyle'));

    jsonPath = fullfile(outputDir, [filename '.provenance.json']);
    try
        jsonText = jsonencode(provenance, 'PrettyPrint', true);
    catch
        jsonText = jsonencode(provenance);
    end
    fid = fopen(jsonPath, 'w');
    if fid < 0
        warning('SaveHQFig:ProvenanceWriteFailed', 'Could not open provenance path for writing: %s', jsonPath);
        return;
    end
    cleanupObj = onCleanup(@() fclose(fid));
    fwrite(fid, jsonText, 'char');
    fprintf('Wrote provenance: %s\n', jsonPath);
end

function applyColorScheme(hFig, scheme, axesList)
    % Apply text and axes colors based on color scheme
    textObjs = findall(hFig, 'Type', 'Text');
    legObjs = findall(hFig, 'Type', 'Legend');
    cbarObjs = findall(hFig, 'Type', 'Colorbar');
    
    if strcmpi(scheme, 'Dark')
        % White text/axes for dark backgrounds
        set(axesList, 'XColor', 'w', 'YColor', 'w', 'ZColor', 'w', 'GridColor', [0.3 0.3 0.3]);
        set(textObjs, 'Color', 'w');
        set(legObjs, 'TextColor', 'w', 'EdgeColor', 'w');
        set(cbarObjs, 'Color', 'w', 'EdgeColor', 'w');
    else % 'Light'
        % Black text/axes for light backgrounds
        set(axesList, 'XColor', 'k', 'YColor', 'k', 'ZColor', 'k', 'GridColor', [0.15 0.15 0.15]);
        set(textObjs, 'Color', 'k');
        set(legObjs, 'TextColor', 'k', 'EdgeColor', 'k');
        set(cbarObjs, 'Color', 'k', 'EdgeColor', 'k');
    end
end

function applyBackground(hFig, bgType, axesList)
    % Apply background fill colors
    hFig.InvertHardcopy = 'off';
    
    legObjs = findall(hFig, 'Type', 'Legend');
    
    if strcmpi(bgType, 'Transparent')
        % For transparent backgrounds, keep solid colors but export will make them transparent
        % Don't use 'none' for axes/legend colors as this can cause text rendering issues
        hFig.Color = [1 1 1];  % White background (will be made transparent)
        set(axesList, 'Color', [1 1 1]);  % White axes background
        set(legObjs, 'Color', [1 1 1]);   % White legend background
    elseif strcmpi(bgType, 'Black')
        hFig.Color = 'k';
        set(axesList, 'Color', 'k');
        set(legObjs, 'Color', 'k');
    else % 'White'
        hFig.Color = 'w';
        set(axesList, 'Color', 'w');
        set(legObjs, 'Color', 'w');
    end
end

function [legends, tiles] = localCaptureTiledLegendLayout(hFig)
    allLegends = findall(hFig, 'Type', 'Legend');
    keep = false(size(allLegends));
    allTiles = cell(size(allLegends));
    for iLegend = 1:numel(allLegends)
        if localLegendUsesTiledLayout(allLegends(iLegend))
            keep(iLegend) = true;
            allTiles{iLegend} = allLegends(iLegend).Layout.Tile;
        end
    end
    legends = allLegends(keep);
    tiles = allTiles(keep);
end

function localRestoreTiledLegendLayout(legends, tiles)
    for iLegend = 1:min(numel(legends), numel(tiles))
        if isvalid(legends(iLegend))
            legends(iLegend).Layout.Tile = tiles{iLegend};
        end
    end
end

function localRestoreObjectFonts(objects, fontSizes)
    if numel(objects) ~= numel(fontSizes)
        return;
    end
    for iObject = 1:numel(objects)
        if isvalid(objects(iObject))
            set(objects(iObject), 'FontSize', fontSizes{iObject});
        end
    end
end

function localFitLegendsInFigure(hFig, minimumFontSize, margin, preserveTiledLayout)
    % Keep legends inside the exported canvas after figure resizing.
    % This avoids clipped legends when export_fig/exportgraphics rasterize the
    % figure at a fixed physical size. The function first shrinks oversized
    % legends down to a floor, then clamps the normalized legend position.
    legendList = findall(hFig, 'Type', 'Legend');
    if isempty(legendList)
        return;
    end
    drawnow;
    for iLegend = 1:numel(legendList)
        leg = legendList(iLegend);
        if ~isvalid(leg)
            continue;
        end
        if preserveTiledLayout && localLegendUsesTiledLayout(leg)
            continue;
        end
        try
            leg.Units = 'normalized';
            drawnow;
            currentFont = leg.FontSize;
            while currentFont > minimumFontSize
                pos = leg.Position;
                fitsWidth = pos(3) <= (1 - 2 * margin);
                fitsHeight = pos(4) <= (1 - 2 * margin);
                insideX = pos(1) >= margin && (pos(1) + pos(3)) <= (1 - margin);
                insideY = pos(2) >= margin && (pos(2) + pos(4)) <= (1 - margin);
                if fitsWidth && fitsHeight && insideX && insideY
                    break;
                end
                currentFont = max(minimumFontSize, currentFont - 1);
                leg.FontSize = currentFont;
                drawnow;
            end

            pos = leg.Position;
            if pos(3) > (1 - 2 * margin)
                pos(3) = 1 - 2 * margin;
            end
            if pos(4) > (1 - 2 * margin)
                pos(4) = 1 - 2 * margin;
            end
            pos(1) = min(max(pos(1), margin), max(margin, 1 - margin - pos(3)));
            pos(2) = min(max(pos(2), margin), max(margin, 1 - margin - pos(4)));
            leg.Position = pos;
        catch ME
            warning('SaveHQFig:LegendAutoFitFailed', ...
                'Could not auto-fit legend %d: %s', iLegend, ME.message);
        end
    end
end

function tf = localLegendUsesTiledLayout(leg)
    tf = false;
    try
        tile = leg.Layout.Tile;
        if isnumeric(tile)
            tf = ~isempty(tile) && all(isfinite(tile(:))) && all(tile(:) >= 1);
        else
            tileText = strtrim(char(string(tile)));
            tf = ~isempty(tileText) && ~strcmpi(tileText, 'none');
        end
    catch
        return;
    end
end

function values = getPropertyCell(objects, propertyName)
    if isempty(objects)
        values = {};
        return;
    end
    values = get(objects, propertyName);
    if ~iscell(values)
        values = {values};
    end
end

function restoreFigure(hFig, state, allFonts, allLines, allMarkerLines)
    if isvalid(hFig)
        hFig.Units = state.Units;
        hFig.Position = state.Position;
        hFig.Color = state.Color;
        hFig.InvertHardcopy = state.InvertHardcopy;
        hFig.PaperPositionMode = state.PaperPositionMode;
        if isfield(state, 'PaperUnits') && isprop(hFig, 'PaperUnits'), hFig.PaperUnits = state.PaperUnits; end
        if isfield(state, 'PaperSize') && isprop(hFig, 'PaperSize'), hFig.PaperSize = state.PaperSize; end
        if length(allFonts) == length(state.Fonts)
            for k=1:length(allFonts)
                if isvalid(allFonts(k)), set(allFonts(k), 'FontSize', state.Fonts{k}); end
            end
        end
        if length(allLines) == length(state.Lines)
            for k=1:length(allLines)
                if isvalid(allLines(k)), set(allLines(k), 'LineWidth', state.Lines{k}); end
            end
        end
        if length(allMarkerLines) == length(state.LineMarkers)
            for k=1:length(allMarkerLines)
                if isvalid(allMarkerLines(k))
                    set(allMarkerLines(k), 'Marker', state.LineMarkers{k});
                    set(allMarkerLines(k), 'MarkerSize', state.LineMarkerSizes{k});
                end
            end
        end
        if isfield(state, 'ClippingAxes') && ...
                length(state.ClippingAxes) == length(state.AxesClipping)
            for k = 1:length(state.ClippingAxes)
                if isvalid(state.ClippingAxes(k))
                    set(state.ClippingAxes(k), 'Clipping', state.AxesClipping{k});
                end
            end
        end
    end
end

function makeBackgroundTransparent(filename, bgColor)
    % Post-process image to make background color transparent
    try
        [img, ~, alpha] = imread(filename);
        
        % Convert bgColor to uint8 range
        bgColorUint8 = uint8(round(bgColor * 255));
        
        % Create alpha channel based on background color
        % Use a small tolerance for matching
        tolerance = 2;
        if isempty(alpha)
            alpha = 255 * ones(size(img, 1), size(img, 2), 'uint8');
        end
        
        % Find pixels that match background color (within tolerance)
        if size(img, 3) == 3
            mask = abs(double(img(:,:,1)) - double(bgColorUint8(1))) <= tolerance & ...
                   abs(double(img(:,:,2)) - double(bgColorUint8(2))) <= tolerance & ...
                   abs(double(img(:,:,3)) - double(bgColorUint8(3))) <= tolerance;
        else
            mask = abs(double(img) - double(mean(bgColorUint8))) <= tolerance;
        end
        
        % Set alpha to 0 for background pixels
        alpha(mask) = 0;
        
        % Write back with alpha channel
        imwrite(img, filename, 'Alpha', double(alpha)/255);
    catch ME
        warning('SaveHQFig:TransparencyPostprocessFailed', ...
            'Failed to make background transparent: %s', ME.message);
    end
end

