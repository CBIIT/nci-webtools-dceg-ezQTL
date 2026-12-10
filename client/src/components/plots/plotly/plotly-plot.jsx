import React from 'react';
import ReactPlotly from 'react-plotly.js';
import './plotly-wrapper.scss';

// react-plotly.js is CJS; in a "type": "module" package its default import is module.exports
const Plot = ReactPlotly.default;

export default function PlotlyPlot(params) {
  return (
    <Plot
      {...params}
      className={params.className}
      style={params.style}
      data={params.data}
      layout={params.layout}
      config={params.config}
      onClick={params.onClick}
      onHover={params.onHover}
      onRelayout={params.onRelayout}
      onLegendClick={params.onLegendClick}
    />
  );
}
