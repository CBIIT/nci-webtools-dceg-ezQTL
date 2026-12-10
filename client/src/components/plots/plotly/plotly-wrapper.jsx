import React, { lazy, Suspense } from 'react';

// plotly.js is by far the largest dependency, so it is loaded on demand
const Plot = lazy(() => import('./plotly-plot'));

export const PlotlyWrapper = (params) => {
  return (
    <Suspense
      fallback={<div className={params.className} style={params.style} />}
    >
      <Plot {...params} />
    </Suspense>
  );
};
