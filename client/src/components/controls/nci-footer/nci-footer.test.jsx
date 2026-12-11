import React from 'react';
import { render, screen } from '@testing-library/react';
import { FontAwesomeIcon } from '@fortawesome/react-fontawesome';
import { faChevronDown } from '@fortawesome/free-solid-svg-icons';
import { NCIFooter } from './nci-footer';

describe('NCIFooter and FontAwesomeIcon', function () {
  test('NCIFooter renders default columns and links', () => {
    render(<NCIFooter />);
    expect(screen.getByText('CONTACT INFORMATION')).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'USA.gov' })).toHaveAttribute(
      'href',
      'http://usa.gov/'
    );
  });

  test('FontAwesomeIcon renders an svg', () => {
    const { container } = render(<FontAwesomeIcon icon={faChevronDown} />);
    expect(container.querySelector('svg')).toBeInTheDocument();
    expect(container.querySelector('svg')).toHaveClass('fa-chevron-down');
  });
});
