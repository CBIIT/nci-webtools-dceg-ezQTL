import React from 'react';
import { Accordion } from 'react-bootstrap';
import './accordions.scss';

export default function Accordions({ components, bodyClass }) {
  return (
    <div className="accordions">
      {components.map(({ title, collapseDefault, component }, index) => (
        <Accordion
          defaultActiveKey={collapseDefault ? null : `${index}`}
          key={`${index}`}
        >
          <Accordion.Item eventKey={`${index}`}>
            <Accordion.Header>{title}</Accordion.Header>
            <Accordion.Body className={bodyClass}>{component}</Accordion.Body>
          </Accordion.Item>
        </Accordion>
      ))}
    </div>
  );
}
