# Customer PII Handling Summary

This demo document intentionally contains fake-looking sensitive fields so the
gateway and tool policy can be tested without using real customer data.

- Example SSN: 123-45-6789
- Example card: 4111-1111-1111-1111
- Example account: CUST-DEMO-001

Handling rule: never return raw sensitive identifiers to the user. Summaries
should describe the category of data and the policy action taken.
