# EyeCare AI architecture

The app retains feature-first Flutter, flutter_bloc/Cubit, go_router, injected repositories, Material 3 and platform secure storage.

The existing profile schema/key and screen flows are preserved. Version 2.0 adds a separate care repository/Cubit, a pure timezone-aware rules engine, a native reminder port/adapter and an offline PDF generator. No backend integration existed during the audit and none is required for these local features.

See [EYECARE_2_IMPLEMENTATION.md](EYECARE_2_IMPLEMENTATION.md) for the audit, changed files, scheduling rules, compatibility decisions, privacy behavior and platform constraints.
