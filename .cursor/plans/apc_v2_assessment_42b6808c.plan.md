---
name: APC V2 Assessment
overview: Write a read-only discovery report (APC_V2_Discovery_and_Assessment.md) grounded in verified repository evidence for the Automotion Plus Flutter ecommerce app, covering architecture, security, CX, backend/API, and practical AI opportunities—without modifying application source code.
todos:
  - id: write-assessment-md
    content: Create APC_V2_Discovery_and_Assessment.md with all required sections, evidence citations, Confirmed/Assumed labels, and no secrets pasted
    status: pending
  - id: summarize-for-review
    content: After the report is written, summarise top findings and V2 recommendations in chat for stakeholder review
    status: pending
isProject: false
---

# APC V2 Discovery and Assessment Deliverable

## What will be produced

After approval, create one markdown report at the workspace root:

**[APC_V2_Discovery_and_Assessment.md](APC_V2_Discovery_and_Assessment.md)**

Constraints: no app source changes, no package installs, no dependency upgrades, no implementation. Label every item as **Confirmed**, **Assumed**, **Recommendation**, or **Open question**. Reference secrets by file path only—never paste credential values.

---

## Product context (confirmed)

- Flutter ecommerce client for Automotion Plus (`com.apc.automotionplus`), version `2.0.8+45`
- Live API base: `https://www.automotionplus.com.au/api` in [lib/core/network/api_endpoints.dart](lib/core/network/api_endpoints.dart)
- Retail + trade accounts, kits/upgrades/addons, PDF manuals, CyberSource/PayPal/wallets
- Provider (Auth + Homepage), `http` ApiClient, SharedPreferences, Firebase Analytics/Crashlytics, imperative Navigator

```mermaid
flowchart LR
  UI[UI Screens] --> Prov[Auth Homepage Providers]
  UI --> Svc[data services]
  Prov --> Repo[thin repositories]
  Repo --> Svc
  Svc --> Api[ApiClient]
  Api --> BE[Production API]
  Svc --> Prefs[SharedPreferences]
  Pay[PaymentService] --> PayPal[PayPal REST on device]
  Pay --> Api
```

---

## Report sections to write

### 1. Executive summary

V1 delivers a working catalog-cart-checkout-payment-orders journey. V2 should prioritize payment secret handling, secure session storage, maintainable architecture, and selected CX—not a full backend rewrite and not AI for marketing only.

### 2. Feature inventory

Map shells (Home/Search/Cart/Contact/Profile), auth, category tree, product detail, checkout/payment, orders, manuals, trader signup. Note stubs: wishlist, hidden social login, unused trader dashboard, YouTube-only videos. Cite paths under `lib/ui/screens/`.

### 3. Architecture assessment

Uneven layering (only Auth/Homepage repositories); ~13 dead `* copy*.dart` files; orphan screens; local `setState` for cart/payment; Flutter remains suitable for V2.

### 4. Verified technical findings

Each finding: file/class, current impl, risk, impact, improvement, priority, Confirmed/Needs validation.

**P0 confirmed:**

- PayPal secrets in [assets/paypal_config.json](assets/paypal_config.json); client OAuth in [PaymentService](lib/data/services/payment_service.dart)
- Tokens, payment secrets, checkout password in SharedPreferences via [StorageService](lib/services/storage_service.dart)
- Card request `debugPrint` logging in payment service
- No refresh token; no global 401 session clear

**P1:** comment-toggled base URL; `requireAuth` without fail-closed; guest+auth pattern needs backend validation; only template [test/widget_test.dart](test/widget_test.dart); stale docs vs live API

**P2-P3:** home nested GridView performance; incomplete repositories; categories cache without TTL; dead copies; doc drift

### 5. CX opportunities

Filter [PENDING_FEATURES.md](PENDING_FEATURES.md) and [FUTURE_ENHANCEMENTS.md](FUTURE_ENHANCEMENTS.md) to APC-relevant items: payment QA, wishlist, push/cart recovery, search filters, addresses, reorder, tracking. Do not adopt the full 38-item FUTURE list as V2 scope.

### 6. Backend/API observations

Endpoint inventory from `ApiEndpoints`. Targeted recommendations only: PayPal server-side; stop shipping `secret_key` to the app; tokenized/hosted card preference; session expiry contract. No full rewrite.

### 7. Recommended V2 architecture (committed)

- Keep Flutter
- Feature-first Clean Architecture under `features/<feature>/{presentation,domain,data}` plus `core/`
- Keep Provider; add Cart/Checkout notifiers; add DI (`get_it` or equivalent)
- Typed repositories for cart/order/payment; ApiClient with dart-define base URL, 401 handler, redacted logs
- Secure storage for tokens; never persist payment secrets or checkout passwords
- Typed routing when deep links/push land; delete dead copies; meaningful tests; Codemagic Android workflow

### 8. Product preserve / improve / redesign

Preserve core commerce + trade pricing + manuals. Improve search, wishlist, trader post-login UX, payment security. Redesign secret-dependent payment client flows.

### 9. AI opportunities (practical)

- Manuals Q&A (RAG over `/user/manuals` PDFs) — high support value; needs citations/safeguards
- Search assist — prefer API autocomplete/filters first; LLM only if gaps remain
- Recommendations — start deterministic FBT/category; ML later
- Support triage with human handoff
- Reject weak-fit AI (voice/image search, crypto, trader ML marketplace) without evidence

### 10. Initial priorities

1. Stabilize and secure (secrets, storage, 401, logs, payment E2E)
2. Architecture foundation (modules, Cart provider, DI, env, tests)
3. CX conversion (wishlist, filters, addresses, reorder, push)
4. AI/support after content pipeline exists

### 11. Client questions and next steps

Staging API, live payment methods, wishlist contract status, social credentials, manuals audience, Android CI, privacy/consent, V2 budget. Next: stakeholder review → P0 security workshop → scope-frozen client proposal → implementation only after approval.

---

## After plan approval

1. Write the full assessment markdown with citations.
2. Summarise top findings in chat.
3. Stop—no code changes.