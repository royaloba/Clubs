# R2-11 — Flutter performance and offline architecture for a Redmi 13C

**Scope.** Helio G85, 4 GB RAM, Mali-G52 MC2, 720×1600, Android 13, metered data. Repo state: Flutter 3.47.5 / Dart 3.13.4, 54 tests passing, `flutter analyze` red on three unused imports in `lib/screens/mark_work_screen.dart`; a release size build died with the Gradle daemon, so no size number is claimed — only the commands.

## 1. Rendering on a Mali-G52

### 1.1 Impeller vs Skia: decide on the phone

Impeller compiles shaders at build time and ships them with the engine, removing the first-run shader-compilation jank Skia produces at runtime; Flutter's FAQ records abandoned warm-up schemes that reached "some as high as 6 seconds" first frames. ([Impeller](https://docs.flutter.dev/perf/impeller), [engine FAQ](https://github.com/flutter/flutter/blob/main/docs/engine/impeller/docs/faq.md))

On Android the engine picks Vulkan at API 29+ when the device exposes Vulkan 1.1 and the external-memory extensions, otherwise OpenGL ES, with Skia as the preview fallback. A Helio G85/Mali-G52 on Android 13 normally takes Vulkan, but Mali drivers vary: Flutter has shipped Mali external-texture leaks ([#188161](https://github.com/flutter/flutter/issues/188161)), Vulkan crashes ([#187237](https://github.com/flutter/flutter/issues/187237)), corrupt pipeline caches ([#172624](https://github.com/flutter/flutter/issues/172624)) and an Exynos block ([#171992](https://github.com/flutter/flutter/issues/171992)). No public Mali-G52 benchmark exists; measure, do not repeat.

In 3.47.5 `--enable-impeller` is hidden from `flutter run --help` but works with `-v`. The log decides:

```powershell
adb logcat -s flutter | Select-String "Impeller|Skia|Vulkan|OpenGLES"
```

`Using the Impeller rendering backend (Vulkan|OpenGLES)` means Impeller; `Skia` means Skia. To force a backend for an A/B run:

```xml
<meta-data android:name="io.flutter.embedding.android.EnableImpeller" android:value="false" />
```

Keep Impeller unless a reproducible visual defect or measured regression says otherwise.

### 1.2 Frame budget

60 Hz is 16.67 ms; the 13C panel is commonly 90 Hz, so confirm with `adb shell dumpsys display` — at 90 Hz the budget is 11.1 ms. UI (build/layout/paint) and raster (GPU) must each fit. Log p90/p99, not averages, in profile mode ([FrameTiming](https://api.flutter.dev/flutter/scheduler/FrameTiming-class.html)):

```dart
SchedulerBinding.instance.addTimingsCallback((ts) {
  for (final t in ts) {
    debugPrint('build=${t.buildDuration.inMicroseconds} '
        'raster=${t.rasterDuration.inMicroseconds}');
  }
});
```

### 1.3 Rules that matter here

**Scope rebuilds.** `_MessageBubble` calls `context.watch<AppState>()` (line 501), so all 200 bubbles rebuild on any message, material or `_thinking` change; the composer watches just for `isDark` (line 833). Watch once at the screen, pass `isMe`/`isDark`, key by `ValueKey(msg.id)`. `const` does not help — a const child still rebuilds when its parent rebuilds with new inputs — and a boundary isolates painting, not building.

**RepaintBoundary.** `ListView.builder` already wraps each child (`addRepaintBoundaries: true`); the outer boundary around the whole list adds a viewport layer that repaints anyway. Boundary only independently animated subtrees — typing dots, a streaming bubble, video — never 200 rows, because layers cost memory and compositing. ([RepaintBoundary](https://api.flutter.dev/flutter/widgets/RepaintBoundary-class.html))

**ListView.builder vs SliverList.** `ListView` wraps a `SliverList`; `.builder` builds only visible children, `ListView(children:)` builds all. Use `CustomScrollView` + `SliverList` plus a `SliverToBoxAdapter` shelf: no `i == 0` arithmetic, lazy shelf. `itemExtent` only fits fixed-height rows, so skip it on bubbles. `scrollCacheExtent` replaced `cacheExtent` after 3.41 ([API](https://api.flutter.dev/flutter/rendering/ScrollCacheExtent-class.html)); 120 logical pixels is under one bubble and flashes blank on a fling — start at `ScrollCacheExtent.viewport(0.5)` and measure.

**No `Opacity`/`BackdropFilter`/gratuitous `ClipRRect`.** The docs call `Opacity` values other than 0/1 "relatively expensive" (intermediate buffer) and `BackdropFilter` "relatively expensive, especially if the filter is non-local, such as a blur". Use `color.withValues(alpha:)`, `FadeTransition`, `ImageFiltered`; never a backdrop blur in a list. A rounded `BoxDecoration` needs no child clip, so `ClipRRect` is only for real overflow.

**AnimatedBuilder scope.** `_Dots` rebuilds three `Container`s every frame; a `CustomPainter` with `repaint: _c`, or a static `child`, paints without rebuilding. Same for `Skeleton`: one controller per screen, not per placeholder.

**Text layout.** `_RichBody` splits on `\n`, builds `Column`/`Row`/`Expanded` and re-runs a `RegExp` every rebuild — dozens of text layouts per frame for a four-paragraph lesson. Parse once to `List<TextSpan>`, cache by `(id, textScale)`, render one `Text.rich` with `• ` prefixes. No `IntrinsicHeight`/`IntrinsicWidth` in rows.

**Text scaling.** `main.dart` clamps 0.9–1.3, silently defeating the OS setting; Android 14 added non-linear scaling. Test 1.0/1.5/2.0 and reflow with `Wrap`/`Flexible` instead of capping the user. ([text scaling](https://docs.flutter.dev/ui/accessibility-and-internationalization/text-scaling), [Android 14](https://developer.android.com/about/versions/14/features#non-linear-font-scaling))

**Images.** `Avatar` hardcodes `cacheWidth: size * 3`; use `MediaQuery.devicePixelRatioOf(context)` — 2.0 DPR must not decode 3× pixels. `Image.network` has no disk cache, so avatars vanish offline — prefer `cached_network_image` with `memCacheWidth`/`maxWidthDiskCache` and no fade on low-end. `ImageCache` defaults to 1000 images / 100 MiB ([API](https://api.flutter.dev/flutter/painting/ImageCache-class.html)); 48–64 MiB is a fair low-end start. Use `MediaQuery.sizeOf`, never `of`, per item.

## 2. App size: get under 20 MB without guessing

The build already has the three big levers — `isMinifyEnabled`, `isShrinkResources`, `localeFilters += listOf("en")`. Keep them and add a CI gate:

```powershell
flutter build apk --release --split-per-abi
flutter build apk --analyze-size --target-platform android-arm64
Get-ChildItem build\app\outputs\flutter-apk\app-arm64-v8a-release.apk |
  ForEach-Object { if ($_.Length -gt 20MB) { throw "APK over 20 MB" } }
```

`--split-per-abi` emits per-ABI APKs; the Play AAB already splits by ABI, density and language. Never ship a universal APK. R8 is on; check `proguard-rules.pro` for reflection users (gotrue, secure storage) and test release, not debug. ([app size](https://docs.flutter.dev/perf/app-size), [R8](https://developer.android.com/build/shrink-code))

Icon tree shaking is on by default — do not disable it to "fix" a missing icon. Dart AOT tree-shakes code. Deferred components are Android-only, need an AAB and Play Core, and add startup complexity; not worth it at 20 MB ([docs](https://docs.flutter.dev/perf/deferred-components)). Font subsetting is the cheap win: six files (two Bricolage, four Figtree, ~310 KB) subset to Latin, ₦ (U+20A6) and punctuation with `pyftsubset`, three weights ([fonttools](https://github.com/fonttools/fonttools)). Convert content images to WebP/AVIF and drop unused `@2x`/`@3x`; Flutter does not optimise assets. Every new plugin — Sentry, Firebase, a DB, an on-device LLM — must pass the size gate.

## 3. Startup: first frame before network

`WidgetsFlutterBinding.ensureInitialized()` is cheap and required before `SystemChrome` and plugins; keep it. The expensive pattern is `await` before `runApp`. `ConnectivityService()..init()` is already fire-and-forget, but once Supabase is wired do not put `await Supabase.initialize(...)` ahead of the first frame: it touches local storage and recovers the session, which can take hundreds of milliseconds here. ([Supabase init](https://supabase.com/docs/reference/dart/initializing))

```dart
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Bootstrap());
}

// _BootstrapState.initState:
WidgetsBinding.instance.addPostFrameCallback((_) async {
  await Future.wait([LocalDb.open(), Prefs.load()]);
  await Supabase.initialize(url: url, anonKey: key);
  if (mounted) setState(() => _ready = true);
});
```

Render the shell from the last cached snapshot immediately; with none, render `Skeleton`/`ClubCardSkeleton` (add a chat variant), never a blank screen. Lazy-init TTS, file picker, image picker and analytics on first use. Measure with `flutter run --profile --trace-startup` (`--cache-startup-profile` for repeats, `--trace-to-file` for Perfetto proto), then read DevTools. ([startup](https://docs.flutter.dev/perf/startup), [DevTools](https://docs.flutter.dev/tools/devtools/performance))

Set a measured budget — e.g. p90 cold start under 2.5 s — and gate regressions; it is a target, not a guarantee.

## 4. Chat and lists: 200+ messages without 200 widgets

**Reverse the list.** Chat is bottom-anchored: `reverse: true`, newest at index 0, `jumpTo(0)` on send. That removes the `_scrollToEnd`/`animateTo(maxScrollExtent)` race with the keyboard and makes inserts cheap. If the user has scrolled up, show a "new messages" pill instead of yanking them down. ([ListView.reverse](https://api.flutter.dev/flutter/widgets/ScrollView/reverse.html))

**Paginate.** Load 30 messages with `.order('created_at', ascending: false).range(0, 29)`, then `.range(30, 59)` at the top. Keep a 200-message window in memory; older rows stay in SQLite. ([Supabase range](https://supabase.com/docs/reference/dart/range))

**Local DB + optimistic send.** Write locally first with a `client_id` UUID, `status = 'sending'`, and an outbox row in the same transaction; the UI shows it at once. On ack, swap status and server id; on failure, mark `failed` and offer retry. A unique `(club_id, client_id)` server-side makes retries idempotent. ([Stripe idempotency](https://stripe.com/docs/api/idempotent_requests), [uuid](https://pub.dev/packages/uuid))

**Realtime dedupe.** Subscribe to `postgres_changes` inserts and upsert by `client_id`/`id`; never append blindly. Realtime can deliver out of order, so sort by server `created_at` then `id`. ([Realtime](https://supabase.com/docs/guides/realtime/postgres-changes))

**Images and voice.** Upload a 512–720 px WebP thumbnail with the original; render the thumbnail, fetch the original only on tap or Wi-Fi. Stream voice progressively (`just_audio`'s `LockCachingAudioSource` or equivalent) and draw the waveform from amplitude samples. ([cached_network_image](https://pub.dev/packages/cached_network_image), [just_audio](https://pub.dev/packages/just_audio))

**Markdown, emoji, keyboard.** Cache parsed markdown per message; never regex or `jsonDecode` the body per build. Keep `resizeToAvoidBottomInset`, read `MediaQuery.viewInsetsOf(context).bottom` for the composer, and prefer `ClampingScrollPhysics` on Android.

## 5. Offline-first: local DB, outbox, conflict rules

`ConnectivityService` has a boolean and a `last_sync` string; `update()` is never called and there is no local store. That is a demo, not offline-first. The smallest credible design is SQLite plus an outbox.

| Option | Fit | Notes |
|---|---|---|
| **Drift** (SQLite) | **Recommended** | Typed SQL, migrations, reactive queries, isolates; best for messages + outbox ([docs](https://drift.simonbinder.eu/), [pub](https://pub.dev/packages/drift)) |
| Isar | Fast NoSQL | Good reads; verify v4 maintenance before adopting ([pub](https://pub.dev/packages/isar)) |
| ObjectBox | Fast, native | Native size; sync is commercial ([pub](https://pub.dev/packages/objectbox)) |

```sql
create table messages (
  id text primary key,              -- server id, or local uuid until ack
  client_id text not null unique,   -- idempotency key
  club_id text not null,
  sender_id text not null,
  body text not null,
  created_at integer not null,      -- server ms, not device clock
  status text not null,             -- sending|sent|failed
  attachments text
);
create index messages_club_time on messages(club_id, created_at desc);

create table outbox (
  id text primary key,
  entity text not null,
  op text not null,
  payload text not null,
  attempts integer not null default 0,
  next_attempt_at integer not null
);
```

The sync loop is single-writer: take the oldest due row, send with `client_id`; 2xx deletes, 4xx dead-letters, 5xx/network increments attempts and sets `next_attempt_at = now + backoff + jitter` (0.5, 1, 2, 4 s, cap 5). Dead letters surface as "Retry", never silent loss.

**Conflicts.** Teacher marks and published lessons are server-authoritative — the teacher's mark is the mark of record, so a stale client never overwrites it. Chat is append-only; edits are LWW on server `updated_at`; deletes are tombstones. Use server time, not `DateTime.now()`, or a wrong clock reorders messages.

**Background sync.** `workmanager` periodic work has a 15-minute Android minimum plus OS throttling; use an expedited one-off for user retry and a periodic `NetworkType.connected` task for the outbox. Do not promise instant delivery. ([workmanager](https://pub.dev/packages/workmanager), [WorkManager](https://developer.android.com/develop/background-work/background-tasks/persistent/getting-started))

**Connectivity is not reachability.** `connectivity_plus` reports the interface, not a captive portal or a dead base station; debounce a 3-second health probe before declaring online. ([connectivity_plus](https://pub.dev/packages/connectivity_plus))

**Supabase has no offline query cache.** `supabase_flutter` persists the session, but `.select()` offline throws. The local DB is the source of truth and Supabase the sync target. PowerSync/ElectricSQL add a dependency and server component; for one chat table and one outbox the custom queue is smaller. ([supabase_flutter](https://pub.dev/packages/supabase_flutter), [PowerSync](https://www.powersync.com/))

## 6. AI streaming on a bad connection

For one-way token streaming SSE beats WebSocket: plain HTTP, proxy-friendly, `Last-Event-ID` resume. Use WebSocket only for bidirectional audio or typing signals. ([MDN SSE](https://developer.mozilla.org/en-US/docs/Web/API/Server-sent_events/Using_server-sent_events))

```dart
final req = http.Request('POST', uri)
  ..headers['Accept'] = 'text/event-stream'
  ..headers['Authorization'] = 'Bearer $token'
  ..body = jsonEncode({'club_id': clubId, 'message': text, 'mode': mode.name});

final res = await client.send(req).timeout(const Duration(seconds: 8));
if (res.statusCode != 200) throw AiUnavailable();
final lines = res.stream
    .transform(utf8.decoder)
    .transform(const LineSplitter())
    .timeout(const Duration(seconds: 15)); // idle timeout

await for (final line in lines) {
  if (!line.startsWith('data:')) continue;
  final data = line.substring(5).trim();
  if (data == '[DONE]') break;
  final delta = jsonDecode(data)['delta'] as String?;
  if (delta != null) onDelta(delta);
}
```

Timeouts: 5–8 s to headers, 10–15 s idle, 60 s total. Retry only before the first token — after partial text a blind retry duplicates content; to resume, send the last event id and make the server idempotent. Jittered backoff, two attempts, then non-streamed. ([http](https://pub.dev/packages/http), [dio](https://pub.dev/packages/dio))

**Never parse partial JSON per token.** For structured lessons stream progress events (`stage`, `title`, a complete `step`) and parse only complete top-level objects with a brace-depth scanner; for chat stream text deltas and parse metadata once. That avoids O(n²) `jsonDecode`.

Cap output: ~300 tokens chat, ~900 Tutor, ~700 Assess/Imagine. Keep the 12,000-character material clip, add a per-club summary for long threads, and cache by `(material_id, mode, prompt_version)`.

**Fallback ladder.** SSE → non-streamed POST (20 s) → cached lesson → "try again when you have signal". On-device generation is not a 4 GB default: a 1B int4 model is hundreds of MB against 2–3 GB free. Use it for classification/routing only (`model_router.dart`'s `local-rules`), or behind an explicit Wi-Fi download with a free-space check. ([flutter_gemma](https://pub.dev/packages/flutter_gemma))

## 7. Testing and measurement

- `flutter test` for unit/widget; `flutter analyze` must be clean — fix the three warnings first.
- `integration_test` on the Redmi, not an emulator: `flutter test integration_test -d <device>`, using `IntegrationTestWidgetsFlutterBinding` and `watchPerformance`/`traceAction` for a scripted 250-message scroll and send. ([integration_test](https://docs.flutter.dev/testing/integration-tests))
- Golden tests for the bubble at 1.0/1.5/2.0, light and dark; goldens are font-sensitive, so bundle the real fonts and update deliberately. ([goldens](https://docs.flutter.dev/cookbook/testing/widget/golden))
- DevTools Performance for UI/raster charts, p90/p99 and "Rasterized first useful frame"; `showPerformanceOverlay` is a visual aid, not a number.
- One crash reporter for size — Firebase Performance for cold start/chat open/first token, Sentry or Crashlytics for crashes and ANRs — with PII scrubbed in `beforeSend`. ([firebase_performance](https://pub.dev/packages/firebase_performance), [sentry_flutter](https://pub.dev/packages/sentry_flutter))
- Matrix: Redmi 13C physical, a 2 GB Android Go device, API 24, 720p, 90 Hz, 3G with 1% loss, 2 GB free, battery saver, dark mode, text scale 2.0; Firebase Test Lab for the rest. ([Test Lab](https://firebase.google.com/docs/test-lab))

## 8. Prioritized optimization checklist

| # | Change | Expected gain | How to measure |
|---|---|---|---|
| 1 | Scope `AppState` rebuilds in chat/composer | High: fewer builds per send/typing tick | `FrameTiming.buildDuration` p90; rebuild counts |
| 2 | Reverse list + 30-message pagination | High: constant memory, no scroll race | Cold open, scroll p99, RSS after 250 messages |
| 3 | SQLite + outbox + optimistic send | High: offline sends survive kill/reconnect | Airplane-mode send, force-stop, reconnect, duplicate check |
| 4 | Cache parsed markdown per message | Medium: less UI-thread text layout | Build time for a 4-paragraph AI bubble |
| 5 | DPR-aware decode + disk cache | Medium: lower RSS, fewer decode frames | `dumpsys meminfo`, raster p99 while scrolling avatars |
| 6 | Remove textScaler clamp; reflow at 2.0 | Accessibility: no clipped text | Golden at 1.0/1.5/2.0; TalkBack pass |
| 7 | Defer Supabase/DB/TTS past first frame | Medium: faster first frame | `--trace-startup`, p90 cold start, 10 runs |
| 8 | SSE + timeouts + non-stream fallback | High: sooner first token, fewer dead turns | Time-to-first-token, failure rate on 3G |
| 9 | Size gate + font subset + WebP | Medium: stay under 20 MB | `--analyze-size`, APK bytes in CI |
| 10 | Perf harness in CI (250 messages, 3G) | High: prevents regressions | p90/p99 thresholds fail the build |
| 11 | WorkManager outbox drain | Medium: background delivery | Kill app, reconnect, check server row |
| 12 | Connectivity probe + debounce | Medium: fewer false "online" states | Toggle Wi-Fi/captive portal, log transitions |

## 9. Do not do

- No `BackdropFilter`, glassmorphism or blur in lists; on a Mali-G52 at 720×1600 it is the most expensive pixel you can buy.
- No `InkSparkle`; `InkRipple` is already right.
- No text-scale clamp to make a layout fit; fix the layout.
- No `shrinkWrap: true` + `NeverScrollableScrollPhysics` for a long list inside another scrollable.
- No `jsonDecode` of the whole SSE buffer per token; no POST retry after partial output without an idempotency key.
- No treating `connectivity_plus` "Wi-Fi" as "Supabase reachable"; no WorkManager interval under 15 minutes.
- No universal APK, bundled Noto Color Emoji, or new DB/LLM that fails the size gate.
- No huge `scrollCacheExtent` "for smoothness"; it trades RAM for a problem you may not have.
- No flagship-Pixel benchmark deciding a Mali-G52 question.

## Sources

Flutter: [Impeller](https://docs.flutter.dev/perf/impeller) · [best practices](https://docs.flutter.dev/perf/best-practices) · [rendering](https://docs.flutter.dev/perf/rendering-performance) · [engine FAQ](https://github.com/flutter/flutter/blob/main/docs/engine/impeller/docs/faq.md) · [Android backend](https://github.com/flutter/flutter/blob/main/docs/engine/impeller/docs/android.md) · [perf dashboard](https://flutter-flutter-perf.skia.org/) · [RepaintBoundary](https://api.flutter.dev/flutter/widgets/RepaintBoundary-class.html) · [Opacity](https://api.flutter.dev/flutter/widgets/Opacity-class.html) · [BackdropFilter](https://api.flutter.dev/flutter/widgets/BackdropFilter-class.html) · [ListView.builder](https://api.flutter.dev/flutter/widgets/ListView/builder.html) · [SliverList](https://api.flutter.dev/flutter/widgets/SliverList-class.html) · [ScrollCacheExtent](https://api.flutter.dev/flutter/rendering/ScrollCacheExtent-class.html) · [AnimatedBuilder](https://api.flutter.dev/flutter/widgets/AnimatedBuilder-class.html) · [ImageCache](https://api.flutter.dev/flutter/painting/ImageCache-class.html) · [FrameTiming](https://api.flutter.dev/flutter/scheduler/FrameTiming-class.html) · [text scaling](https://docs.flutter.dev/ui/accessibility-and-internationalization/text-scaling)

Size/startup/testing: [app size](https://docs.flutter.dev/perf/app-size) · [deferred components](https://docs.flutter.dev/perf/deferred-components) · [startup](https://docs.flutter.dev/perf/startup) · [DevTools performance](https://docs.flutter.dev/tools/devtools/performance) · [DevTools app size](https://docs.flutter.dev/tools/devtools/app-size) · [integration tests](https://docs.flutter.dev/testing/integration-tests) · [goldens](https://docs.flutter.dev/cookbook/testing/widget/golden) · [Flutter 3.47 notes](https://docs.flutter.dev/release/release-notes/release-notes-3.47.0) · [R8](https://developer.android.com/build/shrink-code) · [APK splits](https://developer.android.com/studio/build/configure-apk-splits) · [fonttools](https://github.com/fonttools/fonttools)

Packages/backend: [drift](https://pub.dev/packages/drift) · [drift docs](https://drift.simonbinder.eu/) · [isar](https://pub.dev/packages/isar) · [objectbox](https://pub.dev/packages/objectbox) · [sqflite](https://pub.dev/packages/sqflite) · [workmanager](https://pub.dev/packages/workmanager) · [connectivity_plus](https://pub.dev/packages/connectivity_plus) · [cached_network_image](https://pub.dev/packages/cached_network_image) · [just_audio](https://pub.dev/packages/just_audio) · [http](https://pub.dev/packages/http) · [dio](https://pub.dev/packages/dio) · [uuid](https://pub.dev/packages/uuid) · [supabase_flutter](https://pub.dev/packages/supabase_flutter) · [Supabase range](https://supabase.com/docs/reference/dart/range) · [Realtime](https://supabase.com/docs/guides/realtime/postgres-changes) · [Supabase init](https://supabase.com/docs/reference/dart/initializing) · [PowerSync](https://www.powersync.com/) · [MDN SSE](https://developer.mozilla.org/en-US/docs/Web/API/Server-sent_events/Using_server-sent_events) · [Stripe idempotency](https://stripe.com/docs/api/idempotent_requests) · [flutter_gemma](https://pub.dev/packages/flutter_gemma) · [firebase_performance](https://pub.dev/packages/firebase_performance) · [sentry_flutter](https://pub.dev/packages/sentry_flutter) · [Test Lab](https://firebase.google.com/docs/test-lab) · [Android 14 scaling](https://developer.android.com/about/versions/14/features#non-linear-font-scaling) · [WorkManager](https://developer.android.com/develop/background-work/background-tasks/persistent/getting-started)

Flutter issues: [#188161](https://github.com/flutter/flutter/issues/188161) · [#187237](https://github.com/flutter/flutter/issues/187237) · [#172624](https://github.com/flutter/flutter/issues/172624) · [#171992](https://github.com/flutter/flutter/issues/171992) · [#181315](https://github.com/flutter/flutter/issues/181315)

## 10 changes to make to this repo now

1. **`lib/screens/chat_screen.dart` — scope rebuilds.** Remove per-bubble `context.watch<AppState>()`; pass `isMe`/`isDark`, key bubbles by `ValueKey(msg.id)`, and delete the outer `RepaintBoundary` (ListView already adds per-child boundaries).
2. **`lib/screens/chat_screen.dart` — bottom-anchor.** Replace `_scrollToEnd()`/`animateTo(maxScrollExtent)` with `reverse: true` + `jumpTo(0)`, move the material shelf to a `CustomScrollView` sliver, and add 30-message pagination at the top.
3. **`lib/screens/chat_screen.dart` — cache `_RichBody`.** Parse once into `List<TextSpan>` keyed by message id + text scale; replace per-line `Row`/`Expanded` with one `Text.rich` and `• ` prefixes.
4. **`lib/state/app_state.dart` + new `lib/data/local/chat_store.dart` — Drift.** Tables for `messages`/`outbox`; `addMessage` writes locally with a `client_id` UUID and `status = 'sending'`, then enqueues; keep a 200-message window and page older rows from SQLite.
5. **`lib/services/connectivity_service.dart` — wire the signal.** Replace unused `update()` with a `connectivity_plus` stream + debounced reachability probe; expose online/slow/offline and trigger `SyncQueue.flush()` on reconnect.
6. **`lib/services/performance_profile.dart` + `lib/main.dart` — fix the profile.** `configure()` is called with no arguments, so `_lowEnd` is always false; feed real RAM/DPR/refresh rate, set `imageCache.maximumSizeBytes` to 48–64 MiB on low-end, and remove the `textScaler.clamp(0.9, 1.3)`.
7. **`lib/main.dart` — defer boot.** Render `HomeShell`/skeleton from the cached snapshot first; then init Supabase, Drift and preferences in parallel after the first frame; lazy-init TTS/file/image pickers.
8. **`lib/services/ai_service.dart` + `lib/services/clubes_repository.dart` — stream with fallback.** SSE with 8 s header/15 s idle timeouts, retry only before first token, `client_id` idempotency, complete-object JSON parsing, per-mode `max_tokens`, non-streamed fallback to cached lesson.
9. **`lib/core/widgets/clubes_widgets.dart` — avatars/skeletons.** DPR-aware `cacheWidth`, `cached_network_image` with `memCacheWidth`/`maxWidthDiskCache` and no fade on low-end, one shared `AnimationController` per screen's skeletons.
10. **`android/app/build.gradle.kts` + `test/` — gates.** Keep R8/shrink/locale filters; fail CI if arm64 release APK > 20 MB; run `--analyze-size`; add an `integration_test` that scrolls 250 messages and records p90/p99 `FrameTiming`; fix the 3 analyzer warnings so `flutter analyze` is clean.
