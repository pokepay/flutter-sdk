# Vendoring the native iOS SDK source

Status: implemented in 2.4.0
Scope: how `pokepay_sdk` gets its iOS native code, and why it changed

## Why

CocoaPods Trunk became read-only on **2026-12-02**. `Pokepay 2.3.0` was the last
version published there and stays resolvable forever, but **no newer version can
ever reach trunk**.

This plugin pinned `s.dependency 'Pokepay', '2.3.0'`. A podspec's `s.dependency`
**cannot name an external source** — `:git` and `:path` raise explicit errors in
CocoaPods (`CocoaPods/Core`, `lib/cocoapods-core/specification/dsl.rb`, `def
dependency`). External sources are a Podfile concept, and the Podfile belongs to
the consuming app, not to us.

So the plugin had no way to reference a native version past 2.3.0 without
pushing a mandatory `ios/Podfile` edit onto every app that depends on us. That
would be a breaking change to a published pub.dev package.

The fix: stop depending on the pod, and compile the native source directly.

## Why a committed copy and not a git submodule

`pokepay_flutter_sdk_internal` solves this with a git submodule at `ios/backend`.
A submodule would in fact publish correctly — **but its failure mode is silent,
and shaped exactly like our CI.**

To be clear about the mechanism, because it is easy to get wrong: `dart pub
publish` does **not** use `git ls-files`. Since 2021 it walks the real
filesystem and applies gitignore semantics itself (`Package.listFiles`, via
`Ignore.listFiles`). Git is consulted only to find the repo root so parent
`.gitignore` files apply. A checked-out submodule's files are ordinary files on
disk, so they are published like any others.

The danger is when the submodule is **not** checked out:

- `actions/checkout` defaults to `submodules: false`, so a CI publish job gets
  an empty `ios/backend/`.
- `git status` stays **clean**, so pub's uncommitted-changes validator says
  nothing.
- The only signal is a **warning** that misattributes the cause to `.gitignore`.
- It is a warning, not an error, so `dart pub publish --force` ships it.

The result would be an archive with an empty `ios/backend/` and a build failure
for every consumer. And our own `ios-build` job could not catch it: it runs
`flutter pub add pokepay_sdk --path "$GITHUB_WORKSPACE"`, consuming the local
working copy, where the submodule is checked out and everything looks fine.

A committed copy cannot fail this way, it is what comparable published plugins
do (`flutter_libserialport`, `flutter_soloud`), and it matches what Flutter's
own documentation describes for bundling native source.

If anyone does move to a submodule later, add `submodules: recursive` to the
publish workflow's checkout **and** a pre-publish guard that fails on an empty
`ios/backend/`. The built-in validation will not stop you.

## What is in the repo

- **`ios/backend/Sources/`** — a verbatim copy of `pokepay/ios-sdk`'s `Sources/`
  at a given tag. 341 Swift files, ~1.4 MB. Produced by `git archive`, so
  untracked junk such as `.DS_Store` is never included.
- **`tool/sync_ios_sdk.sh`** — re-syncs that tree from a tag.
- The vendored tree carries its own version in
  `ios/backend/Sources/Pokepay/SDKVersion.swift`, so there is no separate version
  file to keep in step.

### Podspec

```ruby
s.source_files   = 'Classes/**/*', 'backend/Sources/**/*'
s.exclude_files  = 'backend/Sources/**/*-Bridging-Header.h'
s.dependency 'Flutter'
s.dependency 'APIKit', '~> 5.4.0'
```

- `APIKit` was previously pulled in transitively by the `Pokepay` pod; now we
  declare it ourselves. It is already published to trunk, and existing versions
  keep resolving, so this needs nothing from trunk.
- The bridging header is excluded because the Swift source reaches CommonCrypto
  through `import CommonCrypto`; left in `source_files` it would be treated as a
  public pod header.

### One consequence: the SDK is no longer a separate module

The vendored sources compile into the **plugin's own module** (`pokepay_sdk`).
There is no separate `Pokepay` module any more, so:

- **`import Pokepay` must not appear in `ios/Classes/*.swift`** — it fails with
  "no such module". The symbols are already in scope. `Pokepay.Client` still
  works, because `Pokepay` is a `struct` in the SDK and `Client` is nested in it.
- `AutogenMethodHandlers.swift` is generated, and **the generator still emits
  `import Pokepay`**. It must be updated too, or the next regeneration breaks
  the iOS build. `tool/check_native_links.dart` fails if the import reappears.
- Everything `public` in the SDK is now public API of the plugin pod.
- An app that also depends on the `Pokepay` pod directly would link two copies
  of these symbols.

### Lint

`tool/check_native_links.dart` used to read the native version from
`s.dependency 'Pokepay', '...'`. That line is gone, and the regex would have
silently returned `null` — which the existing code treats as "skip the check",
so the iOS/Android native version comparison would have quietly stopped working.
It now reads `SDKVersion.swift` from the vendored tree and **errors** if it cannot
find it.

## Updating the native SDK

```bash
./tool/sync_ios_sdk.sh 2.4.0 ../ios-sdk
dart tool/check_native_links.dart
```

Then bump `version:` in `pubspec.yaml` and `s.version` in the podspec to match,
add a CHANGELOG entry, and publish.

Review the diff. It is a vendored upstream tree, so the only expected changes are
upstream's — anything else means someone edited the copy, which they should not.

## What this does not solve

This is an **interim measure**. It buys the ability to ship native updates; it
does not move the plugin onto the path Flutter is taking.

- Flutter has made SwiftPM the default since **3.44** (2026-05-18) and says
  CocoaPods support "will eventually be removed entirely".
- Plugins without SwiftPM support receive **lower pub.dev scores**.
- The proper fix is `ios/pokepay_sdk/Package.swift` depending on
  `.package(url: "https://github.com/pokepay/ios-sdk.git", …)`, which needs
  `FlutterFramework` and therefore **Flutter 3.41+**, and 3.44+ for it to be on
  by default for consumers.

That is blocked on upgrading this project's Flutter toolchain, which is its own
piece of work:

| Where | Flutter version |
|---|---|
| `.fvmrc` | 3.7.12 (April 2023) |
| CI (`ci.yml`) | 3.38.3 |
| `pubspec.yaml` minimum | >=2.5.0 (2021) |
| Current stable | 3.50.4 |

The toolchain upgrade is not a version bump: committed `.g.dart` files and
`flutter pub get --enforce-lockfile` weld the project to the toolchain that
generated them, so it means regenerating all codegen and reviewing a large
mechanical diff. `intl: ^0.17.0` will also be forced up.

## Verification notes

Local verification is limited: the newest Flutter on this machine is 3.24.3
(fvm has 2.10.5 / 3.7.12 / 3.19.6), while the committed lockfile was produced by
3.38.3. Running `dart pub publish --dry-run` or `flutter pub get` with an older
toolchain **rewrites `pubspec.lock`**, downgrading `analyzer` — restore it
afterwards if that happens.

The real check is CI's `ios-build` job, which is `workflow_dispatch` only:

```bash
gh workflow run ci.yml --ref <branch>
```

It builds a generated sample app against the plugin with CocoaPods, which is the
only thing that exercises the vendored source end to end.
