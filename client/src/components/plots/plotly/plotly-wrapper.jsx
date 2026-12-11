import React, { lazy, Suspense } from 'react';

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
