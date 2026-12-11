import React from 'react';
import './nci-footer.scss';

const defaultTitle = (
  <div className="mb-4">
    <div className="h4 mb-0">National Cancer Institute</div>
    <div className="h6">at the National Institutes of Health</div>
  </div>
);

const defaultColumns = [
  {
    title: 'Contact Information',
    links: [{ title: 'Contact Us', href: 'https://www.cancer.gov/contact' }],
  },
  {
    title: 'More Information',
    links: [
      {
        title: 'About This Website',
        href: 'https://www.cancer.gov/about-website',
      },
      { title: 'Multimedia', href: 'https://www.cancer.gov/multimedia' },
      { title: 'Publications', href: 'https://www.cancer.gov/publications' },
      {
        title: 'Site Map',
        href: 'https://www.cancer.gov/about-website/sitemap',
      },
      {
        title: 'Digital Standards for NCI Websites',
        href: 'https://www.cancer.gov/digital-standards',
      },
    ],
  },
  {
    title: 'Policies',
    links: [
      {
        title: 'Accessibility',
        href: 'https://www.cancer.gov/policies/accessibility',
      },
      {
        title: 'Content Policy',
        href: 'https://www.cancer.gov/policies/comments',
      },
      {
        title: 'Disclaimer',
        href: 'https://www.cancer.gov/policies/disclaimer',
      },
      { title: 'FOIA', href: 'https://www.cancer.gov/policies/foia' },
      {
        title: 'Privacy & Security',
        href: 'https://www.cancer.gov/policies/privacy-security',
      },
      {
        title: 'Reuse & Copyright',
        href: 'https://www.cancer.gov/policies/copyright-reuse',
      },
      {
        title: 'Syndication Services',
        href: 'https://www.cancer.gov/syndication',
      },
      {
        title: 'Website Linking',
        href: 'https://www.cancer.gov/policies/linking',
      },
    ],
  },
];

const defaultFooterLinks = [
  {
    href: 'http://www.hhs.gov/',
    title: 'U.S. Department of Health and Human Services',
  },
  { href: 'http://www.nih.gov/', title: 'National Institutes of Health' },
  { href: 'https://www.cancer.gov/', title: 'National Cancer Institute' },
  { href: 'http://usa.gov/', title: 'USA.gov' },
];

export function NCIFooter({
  className = 'bg-primary-dark text-light py-4',
  style = {},
  title = defaultTitle,
  columns = defaultColumns,
  footerLinks = defaultFooterLinks,
  footerText = <span>NIH ... Turning Discovery Into Health &reg;</span>,
}) {
  return (
    <footer className={className} style={style}>
      <div className="container">
        {title}
        <div className="row mb-4">
          {columns.map((column, columnIndex) => (
            <div key={`footer-column-${columnIndex}`} className="col-md">
              <div className="h5 fw-normal">{column.title.toUpperCase()}</div>
              <ul className="footer-links">
                {column.links.map((link, linkIndex) => (
                  <li key={`footer-column-${columnIndex}-link-${linkIndex}`}>
                    <a href={link.href}>{link.title}</a>
                  </li>
                ))}
              </ul>
            </div>
          ))}
        </div>
      </div>
      <div className="text-center">
        <ul className="footer-links inline">
          {footerLinks.map((link, linkIndex) => (
            <li key={`footer-link-${linkIndex}`}>
              <a href={link.href}>{link.title}</a>
            </li>
          ))}
        </ul>
        {footerText}
      </div>
    </footer>
  );
}
