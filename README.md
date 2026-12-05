
# Tuckspace

> Your physical world, digitized.

Tuckspace is an experimental mobile application that reimagines personal inventory management through interactive virtual spaces, 3D object visualization, and a Y2K-inspired user interface.

The project aims to make organizing personal belongings an intuitive, visually engaging, and enjoyable experience rather than a traditional inventory management task.

## Project Status

![Status](https://img.shields.io/badge/status-in%20development-orange)
![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-0175C2?logo=dart)
![Android](https://img.shields.io/badge/Android-3DDC84?logo=android&logoColor=white)

The Flutter home prototype is available for trying the layout and drawer interaction.

## Run the home prototype

Use Flutter 3.50.1 with Dart 3.14, or a newer compatible SDK. From the repository root:

```sh
git pull --ff-only origin main
flutter pub get
flutter devices
flutter run
```

If Flutter lists several devices, run `flutter run -d <device-id>`. Use
`flutter run -d chrome` for a browser preview when Chrome appears in the device list.
Run `flutter analyze` and `flutter test` to check the project.

The home screen uses the Porcelain light and Afterglow dark designs with bundled
Plus Jakarta Sans. Switch between Home and Work or add a sample profile. Use the
separate Settings button to change appearance. Pick a room, drag or pinch the
scene, and use Reset Camera to return to its default view. Edit or long-press the
drawer to rename the room. Tap the drawer to see the focus, opening, and inventory
bubble sequence. Add item saves an entry in the current drawer, and search finds
entries across rooms in the active profile. Added items, new profiles, and room
names are restored when you reopen the app on the same device.

The room reuses the Figma bedroom artwork across all sample rooms. Camera movement
transforms the 2D illustration. The bubbles use timed animation, and room editing
supports renaming. Appearance and the active room selection reset when the app
restarts. Real 3D, furniture placement, item photos, and bubble physics are future work.

## Planned Features

- Hierarchical folders and storage locations
- Personal item management and search
- Customizable interactive 3D rooms
- Interactive furniture and storage containers
- Real-world object scanning
- 360-degree 3D object visualization
- Offline-first data storage
- Y2K and early internet-inspired interface
- Smooth animations and transitions
- Customizable themes and collections

## Proposed Technology Stack

| Technology | Purpose |
|---|---|
| Flutter | Mobile application framework |
| Dart | Primary programming language |
| SQLite | Local database |
| Godot | Experimental 3D rendering engine |
| Blender | 3D asset creation |
| Figma | UI/UX design |
| Git & GitHub | Version control |

## Development Progress

- [x] Development environment setup
- [x] Android emulator configuration
- [x] Initial Flutter application
- [x] GitHub repository setup
- [ ] UI/UX design
- [ ] Core inventory management
- [ ] Interactive virtual rooms
- [ ] 3D object scanning
- [ ] Performance optimization
- [ ] Google Play Store release

See the [development roadmap](ROADMAP.md) for detailed milestones.

## Project documentation

- [Development log](docs/DEVELOPMENT_LOG.md) — chronological progress and evidence.
- [Requirements and scope](docs/REQUIREMENTS.md) — prototype versus planned functionality.
- [Design decisions](docs/DESIGN_DECISIONS.md) — alternatives, reasoning and trade-offs.
- [Architecture](docs/ARCHITECTURE.md) — how the current Flutter prototype works.
- [Learning notes](docs/LEARNING_NOTES.md) — beginner-friendly code walkthroughs and interview preparation.
- [Portfolio and milestone checklist](docs/PORTFOLIO.md) — material for future case studies and LinkedIn updates.

## Project Vision

To bridge the gap between physical belongings and digital spaces by combining practical organization tools with interactive, game-inspired experiences.

## Developer

Developed by [raafirama](https://github.com/raafirama) as an independent personal software development project.
