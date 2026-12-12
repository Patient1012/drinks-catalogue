# Drinks Catalogue

A simple, offline drinks catalogue for Android and iOS. Keep track of the drinks
you have tried (or want to try), record two independent reviews for each one,
and mark your favourites.

Everything is stored locally in SQLite on the device. There is no backend, no
cloud sync, and no user accounts, so the app works fully offline.

## Features

- **Drinks catalogue** with full create, read, update, and delete support.
- **Rich drink details**: name, brand, category, volume (ml), retailer, price in
  pence, optional photo, date added, and a favourite flag.
- **Search** by name or brand and **filter** by category.
- **Favourites** screen, accessible from the main navigation.
- **Two reviews per drink** (one per reviewer profile). Each review has:
  - a rating from 1 to 5 stars in half-star steps,
  - free-text comments,
  - a "would buy again" flag,
  - a last-updated timestamp.
- **Configurable reviewer names** in Settings (no accounts needed).
- **Reset all data** action that clears the database.
- Material 3 design with light and dark themes.
- Feedback (snack bars and confirmation dialogs) for saves and deletes.

## Screens

The app uses a bottom navigation bar with three destinations:

| Screen | Purpose |
| --- | --- |
| **Drinks** | The main catalogue. Search, filter, sort, add, edit, delete, open details. |
| **Favourites** | Only drinks marked as favourites. |
| **Settings** | Rename the two reviewer profiles, view licences, reset all data. |

Drink details show all stored data, the photo, both reviews, and allow adding or
editing a review for either reviewer.

## Tech stack

- **Flutter / Dart** with a single shared codebase for Android and iOS.
- **SQLite** via `sqflite` for on-device storage.
- **`sqflite_common_ffi`** (dev only) so the database tests can run on a desktop
  test runner using an in-memory database.
- `image_picker` for choosing an optional photo.
- Built-in Material 3 widgets and plain `setState`; no state management package.

## Project structure

```text
lib/
  main.dart                    App entry point and bottom navigation shell
  models/
    drink.dart                 Drink model and map serialisation
    review.dart                Review model, rating validation, helpers
    reviewer.dart              Reviewer profile model
  services/
    database_service.dart      Connection, schema, migrations, reset
    drink_service.dart         Drink CRUD, search, filter, favourites
    review_service.dart        Review upsert/read/delete and reviewer profiles
    photo_service.dart         Copies picked photos into permanent app storage
  screens/
    home_screen.dart           Main drinks catalogue
    drink_details_screen.dart  Detail view, reviews, edit/delete
    add_drink_screen.dart      Add form
    edit_drink_screen.dart     Edit form
    favourites_screen.dart     Favourites list
    settings_screen.dart       Reviewer names, licences, reset
  widgets/
    drink_card.dart            Summary card used in lists
    rating_display.dart        Read-only and interactive star widgets
    review_section.dart        Review display and editor
  theme/
    app_theme.dart             Material 3 light and dark themes
test/
  models/                      Model and serialisation tests
  services/                    Database CRUD and cascade tests
  widgets/                     Rating input tests
```

The UI never runs SQL directly. Screens talk to services, and services talk to
`DatabaseService`. This keeps the data layer isolated so it can be replaced (for
example with a cloud-backed implementation) without rewriting the UI.

## Database schema

The database is created on first launch at
`<app documents directory>/drinks_catalogue.db` with schema version 1.

- **`reviewers`**: `id`, `name`
- **`drinks`**: `id`, `name`, `brand`, `category`, `volume_ml`, `retailer`,
  `price_pence`, `photo_path`, `created_at`, `updated_at`, `is_favourite`
- **`reviews`**: `id`, `drink_id`, `reviewer_id`, `rating`, `comments`,
  `would_buy_again`, `updated_at`

Constraints and behaviour:

- Prices are stored as integer pence; volumes as integer millilitres.
- Ratings are stored as `REAL` and constrained to `1.0`–`5.0`.
- `reviews` has a unique constraint on `(drink_id, reviewer_id)` so each reviewer
  has at most one review per drink.
- Foreign keys use `ON DELETE CASCADE`, so deleting a drink also deletes its
  reviews. Foreign key enforcement is enabled per connection.
- Two default reviewer profiles are inserted when the database is created.

## Getting started

Requirements:

- Flutter 3.50+ / Dart 3.14+ (the project was created with Flutter 3.50.3).
- An Android SDK/emulator or Xcode/iOS simulator for running on a device.

Install dependencies and run:

```bash
flutter pub get
flutter run
```

### Running on Linux desktop

Desktop platforms use `sqflite_common_ffi` automatically, so the same database
code works on Linux, macOS, and Windows.

Flutter's Linux build also needs Ninja and the GTK 3 development headers. On
openSUSE:

```bash
sudo zypper install ninja gtk3-devel
```

On Debian/Ubuntu the equivalents are `ninja-build` and `libgtk-3-dev`. After
installing them, `flutter doctor` should report the Linux toolchain as ready and
`flutter run -d linux` will build and launch the app.

Static analysis and tests:

```bash
dart format .
flutter analyze
flutter test
```

The database tests use an in-memory SQLite database through
`sqflite_common_ffi`, so they do not touch the real device database.

## Adding a new category

Categories currently offered in the add/edit forms are listed in
`_categories` in `add_drink_screen.dart` (and the edit screen). Add a new entry
there. The database stores categories as text, so no migration is needed; the
filter chips show only categories that actually exist in the catalogue.

## Notes and limitations

- Reviewer profiles are name-only and are not user accounts.
- Photos are copied into the app's documents directory when selected, so they
  survive the system clearing temporary files. Deleting or replacing a photo
  removes the old file.
- The app has been analysed and unit/widget tested. A packaged Android/iOS build
  and on-device run require the respective SDK/toolchain, which is not installed
  in every development environment.
