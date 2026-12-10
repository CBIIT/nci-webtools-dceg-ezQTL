import React from 'react';
import { Provider } from 'react-redux';
import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { getStore } from './services/store';
import { updateQTLsGWAS } from './services/actions';
import { App } from './app';

vi.mock('axios', () => ({
  default: {
    get: vi.fn(() => Promise.resolve({ data: {} })),
    post: vi.fn(() => Promise.resolve({ data: {} })),
  },
}));

describe('App', function () {
  beforeEach(() => {
    window.location.hash = '';
    vi.stubGlobal(
      'fetch',
      vi.fn(() => Promise.resolve({ json: () => Promise.resolve([]) }))
    );
  });

  afterEach(() => {
    vi.unstubAllGlobals();
  });

  async function renderApp() {
    const store = await getStore();
    return render(
      <Provider store={store}>
        <App />
      </Provider>
    );
  }

  test('renders navigation, home route, footer and per-page title', async () => {
    await renderApp();

    for (const name of [
      'Home',
      'Analyses',
      'Public Data Source',
      'Documentation',
    ]) {
      expect(screen.getByRole('link', { name })).toBeInTheDocument();
    }

    await waitFor(() => expect(window.location.hash).toBe('#/home'));
    expect(screen.getAllByAltText('ezQTL Logo').length).toBeGreaterThan(0);
    expect(
      screen.getByText('Division of Cancer Epidemiology and Genetics')
    ).toBeInTheDocument();

    await waitFor(() => expect(document.title).toBe('ezQTL'));
  });

  test('navbar can be toggled', async () => {
    await renderApp();

    const toggle = screen.getByRole('button', { name: /toggle navigation/i });
    const collapse = document.getElementById('app-navbar');
    expect(collapse).not.toHaveClass('show');

    await userEvent.click(toggle);
    await waitFor(() => expect(collapse).toHaveClass('show'));
  });

  test('renders the analyses form (file inputs, accordions, popover, results tabs)', async () => {
    window.location.hash = '#/qtls';
    await renderApp();

    const fileInput = await screen.findByTitle(
      'Association (QTL) Data User File Upload Input'
    );
    expect(fileInput).toHaveAttribute('type', 'file');
    expect(
      screen.getByTitle('GWAS Data User File Upload Input')
    ).toHaveAttribute('type', 'file');

    expect(
      screen.getByRole('button', { name: 'Association Data' })
    ).toHaveAttribute('aria-expanded', 'true');

    await userEvent.click(
      screen.getByRole('button', { name: 'collapse data info' })
    );
    expect(await screen.findByText(/large cis-QTL distance/)).toBeVisible();

    expect(screen.getAllByRole('tab').length).toBeGreaterThan(1);
    await waitFor(() => expect(document.title).toBe('ezQTL - Analyses'));
  });

  test('shows restored file names in the file inputs (e.g. after loading sample data)', async () => {
    window.location.hash = '#/qtls';
    const store = await getStore();
    store.dispatch(
      updateQTLsGWAS({
        associationFile: 'ezQTL_input_qtl.txt',
        gwasFile: 'ezQTL_input_gwas.txt',
        LDFile: 'ezQTL_input_ld.gz',
        submitted: true,
      })
    );
    render(
      <Provider store={store}>
        <App />
      </Provider>
    );

    expect(await screen.findByText('ezQTL_input_qtl.txt')).toBeInTheDocument();
    expect(screen.getByText('ezQTL_input_gwas.txt')).toBeInTheDocument();
    expect(screen.getByText('ezQTL_input_ld.gz')).toBeInTheDocument();
  });

  test('navigates to the documentation route', async () => {
    await renderApp();

    await userEvent.click(screen.getByRole('link', { name: 'Documentation' }));
    await waitFor(() => expect(window.location.hash).toBe('#/documentation'));
    await waitFor(() => expect(document.title).toBe('ezQTL - Documentation'));
  });
});
