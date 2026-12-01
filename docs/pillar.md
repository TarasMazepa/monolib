# Pillar

Scoped dependency injection and change notification from `package:monolib_dart/pillar.dart` (with optional Flutter adapters in `package:monolib_flutter/monolib_flutter.dart`).

For full API details, see the dartdoc in:
- [pillar.dart](../monolib-dart/lib/pillar.dart)
- [Pillar](../monolib-dart/lib/src/pillar/pillar.dart)
- [PillarAccessor](../monolib-dart/lib/src/pillar/pillar_accessor.dart)
- [PillarScope](../monolib-dart/lib/src/pillar/pillar_scope.dart)
- [PillarKey](../monolib-dart/lib/src/pillar/pillar_key.dart)
- [toPillarFactory](../monolib-dart/lib/src/pillar/to_pillar_factory.dart)
- [PillarListenable](../monolib-dart/lib/src/pillar/pillar_listenable.dart)
- [OnPillarListenable (Flutter)](../monolib-flutter/lib/src/pillar/on_pillar_listenable.dart)

## Quick Start (Dart CLI)

```dart
import 'package:monolib_dart/pillar.dart';

const globalPillarScope = PillarScope.global();

class Config {
  final String apiUrl;
  Config(this.apiUrl);
}

class ApiClient {
  final Config config;
  ApiClient(this.config);
}

class RunCommand {
  final ApiClient client;
  RunCommand(this.client);

  void execute() => print('Calling ${client.config.apiUrl}');
}

final pillar = Pillar()
  // Pre-built instance (always requires a scope).
  ..register<Config>(
    instance: Config('https://example.com'),
    scope: globalPillarScope,
  )
  // Scoped singleton using constructor tear-off.
  ..register<ApiClient>(
    factory: ApiClient.new.toPillarFactory(),
    scope: globalPillarScope,
  )
  // Transient (no scope -> new instance on every get<RunCommand>()).
  ..register<RunCommand>(
    factory: RunCommand.new.toPillarFactory(),
  );

void main() {
  pillar.get<RunCommand>().execute();
}
```

## Common Patterns

### Registration Modes
- **Scoped singleton (`factory` + `scope`)**: Created lazily once and cached until `discard(scope)` or `replace(...)`.
- **Transient (`factory` without `scope`)**: Created on every `get<T>()`.
- **Pure factory (`pureFactory`)**: For objects with no container dependencies (`() => T`). Add `scope` to cache it, or omit `scope` for transient.
- **Existing instance (`instance` + `scope`)**: Registers an already-constructed value; `scope` is required.

### Constructor Tear-Offs (`toPillarFactory`)
For positional constructors up to 10 parameters, `.toPillarFactory()` avoids manual `(accessor) => ...` boilerplate:

```dart
pillar.register<ApiClient>(
  factory: ApiClient.new.toPillarFactory(),
  scope: globalPillarScope,
);
```

### Disambiguating Same-Type Dependencies (`token` / `PillarKey`)
Use `token` (or `PillarKey.withToken`) when registering multiple instances of the same type:

```dart
pillar.register<String>(
  instance: 'https://api.example.com',
  token: 'baseUrl',
  scope: globalPillarScope,
);

final baseUrl = pillar.get<String>(token: 'baseUrl');
```

### Assisted Injection (Runtime Arguments)
Register a `T Function(P)` factory and resolve it with `assisted<T, P>(parameter)`:

```dart
pillar.register<UserRunner Function(String)>(
  factory: (accessor) => (userId) => UserRunner(accessor.get<ApiClient>(), userId),
);

final runner = pillar.assisted<UserRunner, String>('user_123');
```

### Scopes, `discard`, and `replace`
Child scopes inherit access to parent scopes, while parent-scoped singletons cannot depend on child-scoped ones (enforced at resolution time).

```dart
final sessionPillarScope = globalPillarScope.child('session');

// Clear cached instances in sessionPillarScope (and any descendants) and
// any factories that transitively depended on them:
pillar.discard(sessionPillarScope);

// Or swap an instance and discard dependent caches in one step:
pillar.replace<Session>(instance: newSession, scope: sessionPillarScope);
```

### Change Notifications
Listen to `replace` calls for a scope in pure Dart via `PillarListenable`:

```dart
final listenable = pillar.changeNotifierFor(sessionPillarScope);
listenable.addListener(() => print('Session replaced'));
```

In Flutter, adapt it with `.asListenable` from `package:monolib_flutter/monolib_flutter.dart` for `ListenableBuilder` / `AnimatedBuilder`.
