import Plot from 'react-plotly.js';
import './plotly-wrapper.scss';

export default function PlotlyPlot(params) {
  return (
    <Plot
      {...params}
      className={params.className}
      style={params.style}
      data={params.data}
      layout={params.layout}
      config={{ showSendToCloud: false, ...params.config }}
      onClick={params.onClick}
      onHover={params.onHover}
      onRelayout={params.onRelayout}
      onLegendClick={params.onLegendClick}
    />
  );
}
