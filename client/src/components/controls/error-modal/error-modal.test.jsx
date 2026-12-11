import React from 'react';
import { createStore } from 'redux';
import { Provider } from 'react-redux';
import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { ErrorModal } from './error-modal';
import { rootReducer } from '../../../services/reducers';

describe('ErrorModal Module', function () {
  test('ErrorModal renders correctly', () => {
    const errorState = { visible: true, message: 'Sample Message' };
    const store = createStore((e) => e, { errorModal: errorState });

    // render error modal using provided store
    render(
      <Provider store={store}>
        <ErrorModal />
      </Provider>
    );

    // expect error modal to be visible
    expect(screen.getByTestId('ErrorModal')).toBeVisible();

    // expect error modal to contain supplied message
    expect(screen.getByTestId('ErrorModalMessage')).toHaveTextContent(
      errorState.message
    );
  });

  test('ErrorModal closes when the close button is clicked', async () => {
    const store = createStore(rootReducer, {
      errorModal: { visible: true, message: 'Sample Message' },
    });

    render(
      <Provider store={store}>
        <ErrorModal />
      </Provider>
    );

    expect(screen.getByTestId('ErrorModalMessage')).toBeInTheDocument();
    await userEvent.click(screen.getByText('Close'));

    expect(store.getState().errorModal.visible).toBe(false);
    await waitFor(() =>
      expect(screen.queryByTestId('ErrorModalMessage')).not.toBeInTheDocument()
    );
  });
});
