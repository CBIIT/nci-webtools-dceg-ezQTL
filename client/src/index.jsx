// react-table v7 dist expects a global regeneratorRuntime (CRA used to provide it)
import 'regenerator-runtime/runtime';
import React from 'react';
import { createRoot } from 'react-dom/client';
import { Provider } from 'react-redux';
import { getStore } from './services/store';
import { App } from './app';

getStore().then((store) => {
  createRoot(document.getElementById('root')).render(
    <Provider store={store}>
      <App />
    </Provider>
  );
});
