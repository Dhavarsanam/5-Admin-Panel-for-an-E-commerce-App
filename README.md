# Lumora Admin — E-commerce Admin Panel (Flutter, frontend only)

A premium, animation-rich admin panel for Android & iOS. All data is mocked in memory
(`lib/data/admin_store.dart`), so the UI is fully interactive without a backend.

## Run

```bash
flutter pub get
flutter run
```

Demo sign-in: pick a role (Administrator / Vendor / Support). Any valid email works,
and the password needs at least 6 characters. You can also use the biometric button.

## Role-based access

| Role          | Sees / can do                                                        |
|---------------|----------------------------------------------------------------------|
| Administrator | Everything, including promotions, team & roles                       |
| Vendor        | Products, inventory, orders (process), analytics                     |
| Support       | Orders (view), customers, inquiries                                  |

Permissions live in `rolePermissions` in `lib/data/models.dart`. The bottom navigation
changes per role, and locked modules shake and explain which role is needed.

## Structure

```
lib/
  core/theme      color tokens, typography, ThemeData
  core/widgets    effects (3D tilt, flip, aurora, shimmer, entry), components, charts, 3D logo
  data            models, mock store (with a live event simulator), auth controller
  features/       auth, shell, dashboard, products, inventory, orders, customers,
                  promotions, analytics, more (profile, settings, team)
```

## Themes

White is the primary (default) theme and Black is the secondary one. Switch with the
sun/moon button on the login screen and dashboard, or under Settings → Appearance.
Neutral colors live in `Palette.light` / `Palette.dark` (`lib/core/theme/app_colors.dart`);
brand and status colors are shared by both themes. The choice resets to White on restart.

Developed by D².

## Images

- Product photos and profile portraits load live from the Unsplash CDN
  (`imageUrl` / `avatarUrl` in the seed data). Each request asks for a size that fits the widget.
- `NetImage` (`lib/core/widgets/net_image.dart`) caches photos on the device and shows a
  shimmer placeholder while they load. If a photo can't load (offline), it falls back to the generated gradient art or initials.
- The product editor can attach a photo from the gallery, the camera, or a built-in stock
  library (`image_picker`). Picked photos are kept in memory as bytes until a backend upload exists.
- Android has the INTERNET permission; iOS has photo-library and camera usage descriptions.

## Connecting a backend

Replace the method bodies in `AdminStore` and `AuthController.signIn` with API calls.
The screens only talk to those two classes.
