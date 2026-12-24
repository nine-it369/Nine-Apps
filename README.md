# nine_apps

A new Flutter project.

## Private packages (once per laptop)

`nine_ui_app` comes from the private registry `pkg.nine.co.id`.

1. Connect Tailscale with subnet routes enabled ("Use Tailscale subnets").
2. Get a Forgejo token with scope `read:package` from the platform owner.
3. Run `dart pub token add https://pkg.nine.co.id/api/packages/nine/pub` and paste the token when asked. Never commit it.
4. Run `flutter pub get`.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
