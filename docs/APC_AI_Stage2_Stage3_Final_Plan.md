# APC AI Demo – Stage 2 & Stage 3 Final Plan (Implemented)

**Branch:** `feature/ai-assistant`  
**Status:** Stage 2 + Stage 3 implemented on this branch.

See also: `docs/APC_AI_Features_Demo_Plan.md` for the broader demo plan.

## Decisions applied (Q1–Q11)

| # | Decision |
|---|---|
| Q1 | Catalogue = `latestProducts + saleProducts`; `maxCatalogueItems` configurable |
| Q2 | Trade users: list price + `"Trade price on product page"` |
| Q3 | `demo_mock` only when live empty (or force flag); `"Demo data"` label |
| Q4 | App Check enforcement OFF until verified; debug provider `kDebugMode` only |
| Q5 | `AiConfig.modelName` default `gemini-2.5-flash` |
| Q6 | iOS: App Attest with DeviceCheck fallback; debug only in `kDebugMode` |
| Q7 | Home AppBar AI icon entry |
| Q8 | 30-message cap → `"Clear chat to continue"` |
| Q9 | In-memory session only |
| Q10 | Max 4 products in comparison |
| Q11 | Starter chips: Gate motors / Sliding gate opener / Compare two products |

## SDK notes

- Flutter 3.32.8 / Dart 3.8.1
- Upgraded FlutterFire for `firebase_ai` compatibility:
  - `firebase_core` 5.0.0
  - `firebase_analytics` 13.0.0
  - `firebase_crashlytics` 6.0.0
  - `firebase_ai` 5.0.0
  - `firebase_app_check` 0.5.0
- **Known package bug:** `firebase_ai` `live_session.dart` uses `@internal` without importing `meta` (Flutter 3.32 / Dart 3.8). Always install deps with:

```powershell
powershell -ExecutionPolicy Bypass -File tool/flutter_pub_get.ps1
```

Or after a bare `flutter pub get`:

```powershell
powershell -ExecutionPolicy Bypass -File tool/patch_firebase_ai_meta.ps1
```

### High/medium fixes applied
- Catalogue refreshes when `HomepageProvider` updates and on AI screen open / before send
- Compare-time `getProductDetails` hydrate (deduped, max 4, session cache)
- Gemini `GenerativeModel` cached until catalogue prompt section changes
- Chat auto-scroll only when message count / typing changes
- History trim keeps user/assistant pairs on a user-turn boundary


## Files

**Created:** `lib/features/ai_assistant/**`, `test/ai_assistant/**`, `tool/patch_firebase_ai_meta.ps1`  
**Updated:** `pubspec.yaml`, `lib/main.dart`, `lib/ui/screens/home_view/home.dart`, `lib/services/analytics_service.dart`

**Untouched:** cart, checkout, payment, auth, OrderService, API contracts, pricing logic, global MultiProvider, bottom nav tabs.
