# APC Flutter App – AI Features Demo: Final Plan

**Branch:** `feature/ai-assistant`
**Scope:** Client demo only. Koi custom backend nahi, koi naya API endpoint nahi, existing ecommerce flow unchanged.
**Stack:** Firebase AI Logic + Gemini Developer API (`firebase_ai`), Firebase App Check (`firebase_app_check`), Provider.
**Status:** Plan approved (3 adjustments merged). Next: Stage 2 + Stage 3 (not started).

---

## 1. Audit Summary

| Check | Finding |
|---|---|
| Firebase init | `lib/main.dart:26` `Firebase.initializeApp()`, no `firebase_options.dart`. Config `google-services.json` (project `automotionplus-app`, `com.apc.automotionplus`) + `GoogleService-Info.plist` se. |
| Firebase deps | `firebase_core ^4.1.0`, `firebase_analytics ^12`, `firebase_crashlytics ^5` |
| AI / App Check | `firebase_ai` aur `firebase_app_check` add nahi hain. Code mein use nahi hue. |
| SDK | `sdk: ^3.8.1`. Installed Flutter version `flutter --version` se verify karna baaki hai. |
| Android | `minSdk 23`, `compileSdk 36` (ok) |
| State | `provider`. Naya package nahi. |
| Product data | `LatestProduct` (`homepage_model.dart`), `ProductService.getProductDetails(id)` |
| Catalogue list | Dedicated "all products" API nahi. `HomepageProvider` + loaded listings se catalogue. |
| Price role | `UserRoleService.isTraderUser()` (Retail vs Trade) |
| Navigation | `DetailView(productId)`. Bottom nav 5 tabs unchanged. |

---

## 2. Firebase Console Checklist (manual, Stage 1)

- [ ] Project `automotionplus-app` → **AI Logic** → Get started → **Gemini Developer API**
- [ ] **App Check** register: Android (Play Integrity), iOS (App Attest / DeviceCheck)
- [ ] Debug token register (sirf local dev)
- [ ] Verify hone tak App Check enforcement OFF
- [ ] Koi API key / secret Flutter source mein hardcode nahi

---

## 3. Architecture

```text
lib/features/ai_assistant/
  config/
    ai_config.dart
  domain/
    entities/
      chat_message.dart
      ai_reply.dart
      product_ref.dart
      comparison_table.dart
    repositories/ai_assistant_repository.dart
  data/
    models/
      ai_reply_dto.dart            # DTO + response Schema
    services/
      gemini_service.dart
      ai_catalogue_provider.dart   # APC models -> compact catalogue + in-memory index
      comparison_builder.dart      # deterministic spec rows (Dart)
      demo_mock_catalogue.dart     # isolated fallback
    repositories/
      ai_assistant_repository_impl.dart
  presentation/
    screens/
      ai_assistant_screen.dart
    widgets/
      chat_bubble_widget.dart
      typing_indicator_widget.dart
      suggestion_chips_widget.dart
      product_recommendation_card.dart
      comparison_card_widget.dart
      disclosure_banner_widget.dart
```

**Decisions**
- Module apna `ChangeNotifierProvider` screen ke andar rakhega. Global `MultiProvider` unchanged.
- Entry: Home app bar ya drawer. Bottom nav unchanged.
- `FirebaseAI.googleAI(appCheck: FirebaseAppCheck.instance)`, model `gemini-2.5-flash` (`AiConfig` se, configurable).
- Structured output (`responseMimeType: 'application/json'` + `Schema`). Catalogue `systemInstruction` mein.
- Gemini 2.5 Flash mein structured output aur function calling ek call mein nahi chalte, isliye structured output.

---

## 4. Response Schema (fixed, no dynamic keys)

```json
{
  "reply": "string",
  "recommendations": [
    { "productId": 1, "whyItFits": "string" }
  ],
  "followUps": ["string"],
  "comparison": {
    "productIds": [1, 2],
    "useCases": ["string"],
    "pros": [{ "productId": 1, "items": ["string"] }],
    "cons": [{ "productId": 1, "items": ["string"] }]
  }
}
```

- `recommendations` = `Schema.array` of `Schema.object(productId: integer, whyItFits: string)`.
- Unknown `productId` local validation mein drop.
- Gemini comparison mein **spec values nahi** likhega, sirf IDs aur narrative.

---

## 5. Grounding, Hydration & Cost Controls

### Cache-first card hydration (no N+1)
1. Cards pehle in-memory catalogue index (`HomepageProvider` + loaded listings) se render, bina network call.
2. `getProductDetails(id)` sirf tab call hoga jab:
   - product cache mein na ho (ek baar fetch, session cache), ya
   - user `DetailView` kholta hai.
3. Retail/Trade price local resolve (`isTraderUser()` ek baar read).

### Deterministic comparison
- Spec rows `comparison_builder.dart` mein local hydrated product data se bante hain.
- Missing field → `"Information not available"`.
- Jis product ke specs cache mein nahi, uski details sirf Compare click par fetch.

### `AiConfig`
| Key | Value |
|---|---|
| `modelName` | `gemini-2.5-flash` (configurable; Firebase AI Logic mein availability verify) |
| `requestTimeout` | `Duration(seconds: 20)` |
| `maxMessagesPerSession` | 30 (cap ke baad input disable + "Clear chat to continue") |
| `maxCatalogueItems` | configurable (token budget) |
| `temperature` | optional / nullable, routed model versions par safe |
| App Check provider | debug sirf `kDebugMode`; release mein Play Integrity / App Attest |

### Fallback
- API fail / timeout → error bubble + Retry.
- `demo_mock` sirf demo fallback, cart/checkout se isolated.

---

## 6. Safety Rules (systemInstruction)

- Wiring / voltage instructions invent nahi karna
- Safety sensors ya photocells bypass ki salah nahi
- Catalogue specs ke bina compatibility claim nahi
- Price, warranty, stock, delivery invent nahi karna
- Info na ho to clearly bolna
- Safety-critical ya uncertain sawal par APC technical support recommend
- Gemini general knowledge ko official APC docs ki tarah present nahi karna
- Persistent banner: **"You are chatting with an AI assistant."**

---

## 7. Features

| Feature | Priority | Details |
|---|---|---|
| A – Shopping Assistant chat | P1 | APC branding, bubbles, typing indicator, starter + follow-up chips, clear chat, error/retry, disclosure banner, message cap |
| B – Inline product cards | P2 | Image, name, live Retail/Trade price, short description, "why it fits", View Product → `DetailView` |
| C – Compare products | P3 | 2+ products, use cases, pros/cons (Gemini) + spec rows (Dart) |

---

## 8. Stages

### Stage 1 – Setup (manual)
- Firebase Console checklist (section 2)
- `flutter --version` verify

### Stage 2 – AI Foundation
1. `flutter pub add firebase_ai firebase_app_check`
2. `AiConfig` + App Check activate in `main.dart` (debug provider `kDebugMode` only)
3. Entities, DTO + Schema, parser
4. `AiCatalogueProvider` (compact catalogue + in-memory index) + system instruction
5. `GeminiService` (20s timeout) + repository
6. `comparison_builder.dart`
7. Unit tests: parser, ID validation, cache-first hydration, comparison fallback

### Stage 3 – UI
1. `ai_assistant_screen` (bubbles, typing, chips, clear, retry, banner, message cap)
2. Product card + `DetailView` navigation
3. Comparison card
4. Home app bar/drawer entry point
5. Tablet layout (`AppLayout.constrainWidth`)
6. Widget tests + `flutter analyze`

### Stage 4 – QA
- Phone + tablet (portrait + landscape)
- Airplane mode / timeout / retry
- Safety prompts (wiring, bypass, compatibility, price)
- Release build mein App Check debug provider active **nahi**
- Cart / checkout / auth regression check

---

## 9. Testing

**Unit:** parser (valid/malformed/empty), unknown ID drop, cache-first hydration (no extra calls when cached), comparison "Information not available", Retail vs Trade price.
**Widget:** banner, chips, typing indicator, error + retry, clear chat, message cap, card tap → `DetailView`.
**Manual:** see Stage 4.

---

## 10. Risks

| Risk | Mitigation |
|---|---|
| Free tier rate limits | Demo only, retry + friendly error, message cap |
| Catalogue bada → token limit | `maxCatalogueItems`, top-N / category trim |
| App Check debug token missing | Console checklist, enforcement baad mein |
| iOS App Attest | Apple developer setup alag |
| Hallucination | ID validation, local hydration, deterministic specs, guardrails |
| PII leakage | User personal data prompt mein nahi |
| Slow responses | 20s timeout + retry |

---

## 11. Non-Goals

- Custom backend ya naye API endpoints
- Existing API contracts mein badlaav
- Cart / checkout / auth flow mein change
- Production-grade AI
- Gemini API key app mein rakhna
- Gemini se spec values likhwana
