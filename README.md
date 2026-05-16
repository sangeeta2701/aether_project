# Project Aether

A single-screen Flutter app managing a live World Event and high-frequency engagement layer for a global MMORPG.

---

## Architecture Overview

### 1. Global Pulse — Countdown Timer
A `Timer.periodic` fires every **100 ms** and calls `setState` only on the countdown widget subtree, keeping repaints minimal and the display smooth.

### 2. Geo-Raid — Atomic Slot Integrity
`RaidService.joinRaid()` wraps every slot claim in a **Firestore transaction** (`runTransaction`). The transaction reads the current `slots_filled`, checks it against `max_slots`, and only increments (via `FieldValue.increment`) if a slot is free — all atomically. If a concurrent write occurs between the read and write, Firestore retries automatically. This guarantees exactly 15 successful joins out of 50 simultaneous requests, with zero possibility of over-booking.

### 3. Engagement Chat — Cost-Conscious Queries
See cost strategy below.

---

## Firebase Cost-Optimization Strategy (Chat at 10,000 Concurrent Users)

Instead of listening to the entire unbounded `chat_messages` collection — which would charge one document read per message per client on every snapshot — the chat query uses `orderBy('createdAt').limitToLast(50)`, capping each snapshot delivery to exactly **50 document reads per client**. To further reduce costs at scale, the chat collection is sharded into **per-region or per-channel sub-collections** (e.g. `/regions/EU/chat_messages`), so each listener only receives messages relevant to their geographic or thematic shard rather than the global firehose. Finally, messages older than a configurable TTL are purged by a scheduled Cloud Function, keeping the collection size bounded so index-scan costs never grow unbounded over time.

---

## Running the Linter

```bash
dart aether_linter.dart
```

## Running Tests

```bash
flutter test test/raid_concurrency_test.dart
```

## Setup

```bash
flutter pub get
# Configure Firebase: https://firebase.google.com/docs/flutter/setup
flutterfire configure
flutter run
```