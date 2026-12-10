import React from 'react';
import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import Accordions from './accordions';

const components = [
  { title: 'Open Item', component: <p>Open content</p> },
  {
    title: 'Closed Item',
    collapseDefault: true,
    component: <p>Closed content</p>,
  },
];

describe('Accordions Module', function () {
  test('items are expanded by default unless collapseDefault is set', () => {
    render(<Accordions components={components} />);

    expect(screen.getByRole('button', { name: 'Open Item' })).toHaveAttribute(
      'aria-expanded',
      'true'
    );
    expect(screen.getByRole('button', { name: 'Closed Item' })).toHaveAttribute(
      'aria-expanded',
      'false'
    );
  });

  test('items expand and collapse when their header is clicked', async () => {
    render(<Accordions components={components} />);
    const closed = screen.getByRole('button', { name: 'Closed Item' });

    await userEvent.click(closed);
    await waitFor(() =>
      expect(closed).toHaveAttribute('aria-expanded', 'true')
    );
    expect(screen.getByText('Closed content').closest('.collapse')).toHaveClass(
      'show'
    );

    await userEvent.click(closed);
    await waitFor(() =>
      expect(closed).toHaveAttribute('aria-expanded', 'false')
    );
  });
});
