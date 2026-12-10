# Family Finance — Russian bank integration plan

## Product scope

The selected scope is read-only account aggregation and analysis for:
- VTB
- Sberbank
- T-Bank
- Alfa-Bank
- Gazprombank
- Other supported Russian banks

Required features: account balances, transaction history, sync status, categorization, duplicate prevention, transfer matching, personal/family views, consent revocation. Payment initiation is explicitly out of scope.

## Availability: do not assume universal access

The Bank of Russia publishes Open API standards for obtaining consent and retrieving individuals' account information. The standards describe account and transaction resources, but publication of a standard is not proof that every bank offers production access to an independent consumer app. Access is subject to participant eligibility, bank-side implementation, agreements, consent and security requirements.

Current evidence checked on 2026-12-10:
- Bank of Russia Open API overview: https://cbr.ru/fintech/api/
- Account-consent standard for individuals: https://wiki.opendatarussia.ru/ru/specifications/accounts/v20/account-consent-pe
- Account-information standard for individuals: https://wiki.opendatarussia.ru/ru/specifications/accounts/v20/account-info-openapi-pe
- T-Bank public T-API documentation says T-API is available to legal entities and individual entrepreneurs; this does not establish consumer personal-account aggregation access: https://developer.tbank.ru/
- VTB developer portal exists, but its public developer offer describes test-mode data as generated/public data. It does not establish live personal-account access for this app: https://developer.vtb.ru/docs

Bank-by-bank status is therefore unverified for production personal-account aggregation until written confirmation, production credentials and successful consent-based tests are obtained. Do not display a bank as connected merely because its logo or a sandbox API exists.

## Integration strategy

1. First investigate whether an eligible licensed/contracted Account Information Service Provider (AISP) can aggregate the selected banks for this use case and territory.
2. In parallel, request written partner/API access conditions from each bank. Confirm consumer (not corporate-only) accounts, balances, transaction history, consent flow, production access, pricing, refresh limits, data retention and revocation.
3. Prefer a single regulated/contracted aggregator only after verifying its legal status, supported banks, data residency, subprocessors, security controls and contract. If unavailable, integrate banks individually only through their official approved interfaces.
4. Keep CSV statement import as a user-controlled fallback. Never scrape internet banking or ask for bank passwords, card PINs, SMS/Push codes or one-time passwords.

## Target architecture

- Android app (Capacitor) and web app are clients only.
- Supabase Auth identifies each family member.
- A server-side integration layer (Supabase Edge Functions or a dedicated backend) performs provider OAuth/consent, token refresh, sync and normalization.
- Provider secrets and refresh tokens are stored server-side only, encrypted with managed secrets/KMS or an equivalent envelope-encryption design. They never enter browser storage, APK assets, logs or Git.
- The mobile client receives only normalized account and transaction data allowed by the member's consent and family-sharing settings.
- Separate each bank connection by the consenting user. A family member's consent must not silently expose their bank data to another member.
- Every connection supports explicit disconnect and consent revocation; revocation also schedules deletion of provider tokens and, according to the retention policy, imported data.
- Use least privilege: account/transaction read scopes only. No payment initiation.

## Normalized data model

- bank_connections: owner user, provider, connection status, granted scopes, consent reference, created/updated/last-sync timestamps; no plaintext tokens.
- bank_accounts: connection, provider account reference, account type, currency, masked display label, current/available balance and last balance timestamp.
- bank_transactions: provider transaction reference, account, booking/value date, amount, currency, merchant/description, direction, status, raw provider category and normalized app category.
- bank_sync_runs: started/finished time, result, error code safe for display, number of imported/updated records.
- Store only the minimum raw metadata needed for reconciliation and support. Never log access tokens or full account identifiers.

## Data correctness rules

- Idempotency key: provider + connection + account + stable provider transaction ID. If the provider has no stable ID, use a documented deterministic fingerprint and flag possible duplicates.
- Pending and booked operations are distinct states; reconcile pending entries instead of importing them as a second purchase.
- Transfers between owned accounts are matched and excluded from income/expense totals.
- Refunds and reversals are linked to original operations when possible.
- Imported operations retain their source and may be reviewed/corrected by the user.
- Categorization is explainable and user-editable; manual edits take precedence over future suggestions.
- Show last successful sync time and stale-data warnings. Never present stale balance as live.

## Security and privacy requirements

- TLS in transit; encryption at rest for provider tokens and sensitive account references.
- Strict Supabase RLS: a user sees their own bank connections; family sharing of derived account/transaction data is explicit and configurable.
- Separate bank-data permissions from general family membership.
- Audit consent creation, refresh, disconnect and data deletion without logging secrets.
- Rate limiting, replay protection, CSRF/state validation, signed webhook verification where applicable.
- No credentials in localStorage, app bundle, GitHub Actions logs or analytics.
- Provide privacy notice, data export and deletion workflow before production rollout.
- Perform threat modeling and independent security review before real-bank pilot.

## Delivery phases and acceptance criteria

### B0 — Feasibility (no live credentials)
- Obtain written access/partner requirements for each target bank and at least one AISP.
- Produce a matrix of consumer-account coverage, production status, consent flow, fees and limitations.
- No bank is marked supported until proven with a production-like consent and data retrieval test.

### B1 — Secure backend foundation
- Deploy server-side provider adapter interface and secret management.
- Add database tables/RLS, audit events, consent lifecycle and data deletion.
- Automated tests prove cross-family and cross-user isolation.

### B2 — First bank pilot
- Select the first bank/provider based on confirmed access, not brand preference.
- Test consent, balances, pagination, transaction history, token refresh, disconnect and revocation.
- Verify duplicate/pending/transfer handling against real authorized test accounts.

### B3 — Family analytics
- Add bank source filters, account ownership controls, categorized bank transactions, manual correction and family-level reports.
- Test two separate users with explicit per-account sharing.

### B4 — Expand coverage
- Add the next bank only after the same acceptance checklist passes.
- CSV import remains available for unsupported institutions.

## Explicit non-goals

- No password/SMS collection, screen scraping, browser automation into bank accounts, or bypassing bank security.
- No payments, transfers, card controls or credit applications.
- No promise that all listed banks are available until verified.
