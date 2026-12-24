function ApplyCJFigureStyle(hFig, varargin)
%APPLYCJFIGURESTYLE Apply CJ's preferred publication figure styling.
%
% This function centralizes visual formatting only. Export, file naming, and
% provenance logging should remain in SaveHQFig.
%
% Example:
%   ApplyCJFigureStyle(gcf, 'LineWidth', 1.5, 'Markers', 'off', 'SquareAxes', true);

    p = inputParser;
    addRequired(p, 'hFig', @(x) isgraphics(x, 'figure'));
    addParameter(p, 'ColorScheme', 'White', @(x) ischar(x) || isstring(x));
    addParameter(p, 'LineWidth', 1.5, @(x) isnumeric(x) && isscalar(x) && x > 0);
    addParameter(p, 'AxisLineWidth', 1.0, @(x) isnumeric(x) && isscalar(x) && x > 0);
    addParameter(p, 'FontName', 'Helvetica', @(x) ischar(x) || isstring(x));
    addParameter(p, 'FontSize', 14, @(x) isnumeric(x) && isscalar(x) && x > 0);
    addParameter(p, 'LegendFontSize', 16, @(x) isnumeric(x) && isscalar(x) && x > 0);
    addParameter(p, 'Markers', 'off', @(x) any(validatestring(char(x), {'on', 'off', 'preserve'})));
    addParameter(p, 'MarkerSize', 6, @(x) isnumeric(x) && isscalar(x) && x > 0);
    addParameter(p, 'SquareAxes', false, @islogical);
    addParameter(p, 'Grid', 'on', @(x) any(validatestring(char(x), {'on', 'off'})));
    parse(p, hFig, varargin{:});
    opts = p.Results;

    scheme = validatestring(char(opts.ColorScheme), {'White', 'Light', 'Black', 'Dark'});
    useDark = any(strcmpi(scheme, {'Black', 'Dark'}));
    markersMode = validatestring(char(opts.Markers), {'on', 'off', 'preserve'});

    % MAKE IT CURRENT WITHOUT RAISING IT. figure(hFig) turns Visible on and brings the
    % window to the front as a side effect, silently overriding a 'Visible','off' the
    % caller had set - a batch of 226 figures each popped up while being styled.
    % set(0,'CurrentFigure',...) makes the figure current for the gcf/gca calls below
    % without touching visibility, so an invisible figure stays invisible and a visible
    % one stays visible. Changed 2026-09-08.
    set(0, 'CurrentFigure', hFig);
    hFig.Units = 'inches';
    hFig.InvertHardcopy = 'off';
    if useDark
        hFig.Color = [0 0 0];
        textColor = [1 1 1];
        axesColor = [0 0 0];
        gridColor = [0.25 0.25 0.25];
    else
        hFig.Color = [1 1 1];
        textColor = [0 0 0];
        axesColor = [1 1 1];
        gridColor = [0.8 0.8 0.8];
    end

    axesList = findobj(hFig, 'Type', 'Axes');
    for iAx = 1:numel(axesList)
        ax = axesList(iAx);
        ax.Box = 'on';
        ax.XGrid = opts.Grid;
        ax.YGrid = opts.Grid;
        ax.ZGrid = opts.Grid;
        ax.GridAlpha = 0.3;
        ax.GridColor = gridColor;
        ax.FontName = char(opts.FontName);
        ax.FontSize = opts.FontSize;
        ax.LineWidth = opts.AxisLineWidth;
        ax.LabelFontSizeMultiplier = 1.0;
        ax.TitleFontSizeMultiplier = 1.0;
        ax.XColor = textColor;
        ax.YColor = textColor;
        ax.ZColor = textColor;
        ax.Color = axesColor;
        if opts.SquareAxes
            axis(ax, 'square');
        end
    end

    lineList = findall(hFig, 'Type', 'Line');
    for iLine = 1:numel(lineList)
        lineList(iLine).LineWidth = opts.LineWidth;
        if strcmpi(markersMode, 'off')
            lineList(iLine).Marker = 'none';
        elseif strcmpi(markersMode, 'on') && strcmp(lineList(iLine).Marker, 'none')
            lineList(iLine).Marker = 'o';
        end
        if isprop(lineList(iLine), 'MarkerSize')
            lineList(iLine).MarkerSize = opts.MarkerSize;
        end
    end

    scatterList = findall(hFig, 'Type', 'Scatter');
    for iScatter = 1:numel(scatterList)
        scatterList(iScatter).SizeData = max(scatterList(iScatter).SizeData, 36);
    end

    textList = findall(hFig, 'Type', 'Text');
    for iText = 1:numel(textList)
        textList(iText).FontName = char(opts.FontName);
        textList(iText).FontSize = opts.FontSize;
        textList(iText).Color = textColor;
    end

    legendList = findall(hFig, 'Type', 'Legend');
    for iLegend = 1:numel(legendList)
        legendList(iLegend).FontName = char(opts.FontName);
        legendList(iLegend).FontSize = opts.LegendFontSize;
        legendList(iLegend).LineWidth = opts.AxisLineWidth;
        legendList(iLegend).TextColor = textColor;
        legendList(iLegend).EdgeColor = textColor;
        legendList(iLegend).Color = axesColor;
    end

    colorbarList = findall(hFig, 'Type', 'ColorBar');
    for iColorbar = 1:numel(colorbarList)
        colorbarList(iColorbar).FontName = char(opts.FontName);
        colorbarList(iColorbar).FontSize = opts.FontSize;
        colorbarList(iColorbar).Color = textColor;
    end

    drawnow;
end
