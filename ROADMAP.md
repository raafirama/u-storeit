# Tuckspace Development Roadmap

## How we work

Design the next small interaction in Figma, build it in Flutter, and try it on the Android emulator. Use what you learn to refine the design and code before taking on the next piece. Keep designs and test cases small enough to revisit in the same iteration.

## Current status

- [x] Approve the moodboard and Y2K visual direction.
- [x] Approve the Home design in Figma.
- [x] Land the initial Flutter Home prototype on `main` ([31729b8](https://github.com/raafirama/u-storeit/commit/31729b8958635f55a93e5fce66b1ed9cbc348fb)). Home refinements and emulator validation are tracked below.
- [x] Land local persistence and inventory bubble editing on `main` ([9736e66](https://github.com/raafirama/u-storeit/commit/9736e66), [0865709](https://github.com/raafirama/u-storeit/commit/0865709)).

The prototype already has light and dark themes, profiles and room selection, a 2D room scene, animated drawers and inventory bubbles, and item add, rename, delete, and profile-scoped search. Room editing currently supports renaming.

## Next iterations, in order

1. **Emulator testing.** Run the current prototype on Android. Check both themes, profile and room switching, camera gestures and reset, drawer opening, item actions, and persistence after restarting. Record layout, touch, and performance issues.
2. **Home refinements.** Fix the highest-impact emulator findings. Recheck layout, tap targets, and drawer and camera interactions against the approved Home design.
3. **Basic inventory data and navigation.** Build on the current local data for profiles, rooms, drawers, and items. Make the room and drawer path clear when navigating from Home or a search result. Verify that moving an item between rooms updates both drawers and search, including after restart.
4. **Inventory bubble viewer.** Refine the existing drawer-to-bubble interaction and handle empty drawers, crowded drawers, and dismissal.
5. **Item inspection, add, and search.** Give an item a detail view with its name and storage location. Test the existing add, rename, delete, and search flows end to end. Add richer fields or photos in a later iteration.
6. **Room editor.** Expand the current rename action into a simple 2D editor for managing rooms and storage locations. Validate the editing flow on Android.
7. **Real 3D rooms.** After validating the 2D editor and inventory flow, evaluate mobile rendering and Flutter integration. Prototype one room with camera controls and one interactive piece of furniture linked to inventory, then measure performance before expanding.

## Today's checklist

- [ ] Launch the latest `main` on an Android emulator using the README instructions.
- [ ] Try the Home → room → drawer → item flow, then add an item, find it with search, and restart to check that it persists.
- [ ] Record the biggest issue you see and pick one Home refinement for the next iteration.

## Later inventory work

- [ ] Add nested folders and richer storage organization.
- [ ] Add item photographs and customization options.
- [ ] Add backup and restore.

## Development setup

- [x] Install Git
- [x] Install Visual Studio Code
- [x] Configure Flutter and Dart
- [x] Configure Android Studio
- [x] Configure Android SDK and NDK
- [x] Set up Android emulator
- [x] Build and run initial application
- [x] Create GitHub repository

## Later — 3D object scanning

- [ ] Research photogrammetry technologies
- [ ] Evaluate scanning APIs and costs
- [ ] Implement GLB model import
- [ ] Implement interactive 3D model viewer
- [ ] Create object capture interface
- [ ] Implement 3D reconstruction integration
- [ ] Optimize generated 3D models
- [ ] Connect scanned models to inventory entries

## Ongoing testing and optimization

- [ ] Unit testing
- [ ] User interface testing
- [ ] Database integrity testing
- [ ] Physical Android device testing
- [ ] Memory and battery optimization
- [ ] Animation performance optimization
- [ ] Accessibility improvements
- [ ] User feedback and bug fixes

## Publication

- [ ] Finalize branding
- [ ] Create application icon
- [ ] Create promotional screenshots
- [ ] Prepare privacy policy
- [ ] Configure production signing
- [ ] Create Google Play developer account
- [ ] Conduct closed testing
- [ ] Publish initial release

## Growth and expansion

- [ ] Gather user feedback
- [ ] Improve user retention
- [ ] Explore optional cloud synchronization
- [ ] Explore premium features
- [ ] Expand furniture and customization library
- [ ] Explore iOS release
- [ ] Reach 100 downloads
- [ ] Reach 1,000 downloads
- [ ] Reach 10,000 downloads
- [ ] Reach 100,000 downloads
- [ ] Reach 1,000,000 downloads

---

This roadmap is subject to change as development progresses.
