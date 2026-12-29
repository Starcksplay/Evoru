# Legal Notice, Attribution & Modifications (GNU GPLv3)

## 1. License
**Evoru** (`com.starcksplay.evoru`) is free and open-source software licensed under the **GNU General Public License, Version 3 (GNU GPLv3)**.
See the full verbatim license text in [LICENSE.md](LICENSE.md).

## 2. Upstream Attribution
Evoru is an independent derivative work (fork) based on **Saber**:
- **Original Project:** Saber — Cross-platform libre handwritten notes app
- **Original Author:** Adil Hanney and the Saber contributors
- **Upstream Repository:** https://github.com/saber-notes/saber
- **Upstream License:** GNU General Public License v3.0

## 3. Non-Affiliation & Trademark Disclaimer
Evoru is an **unofficial, independent fork** maintained by **Starcksplay**.
It is **not affiliated with, endorsed by, sponsored by, or officially connected to** Saber or Adil Hanney.
To avoid confusion with the upstream application, Evoru uses its own distinct application name (**Evoru**) and Android package identifier (`com.starcksplay.evoru`). All third-party product names, logos, and brands (such as Google Drive, Telegram, Android, and Saber) are property of their respective owners.

## 4. Prominent Notice of Modifications (GPLv3 Section 5(a))
Modified by **Starcksplay** (2026) from upstream Saber. Summary of major modifications:
- Rebranded application identity to **Evoru** (`com.starcksplay.evoru`) while preserving `.sbn2` notebook format compatibility.
- Added geometric scratch-to-erase (`lib/components/canvas/gesture_eraser.dart`) with real segment-to-segment intersection, anti-loop protection, configurable sensitivity, and single atomic undo.
- Added editable vector shapes (`lib/components/canvas/editable_shapes.dart`), hold-to-snap shape detection (`lib/components/canvas/shape_ai.dart`), and lightweight vector polyline rendering + cached `fastBounds` for `ShapePen` strokes.
- Added 2-mode eraser (stroke erase & precise segment cutting).
- Added safe Trash bin (`lib/pages/home/trash.dart`, `lib/data/file_manager/trash_service.dart`), atomic saves with `.bak` recovery, and optional Google Drive backup/sync without duplicates.
- Added Android tablet performance optimizations (background isolate loading, off-screen derived cache eviction, remember last page, open last notebook on launch, customizable background patterns).
- Expanded internationalization (`es`, `en`, `he`).

## 5. Third-Party Open-Source Software
Evoru includes third-party open-source packages managed via `pubspec.yaml` (including Flutter, `perfect_freehand`, `flutter_quill`, `bson`, `pdf`, `googleapis`, among others), each subject to their respective open-source licenses.

## 6. Disclaimer of Warranty & Limitation of Liability
In accordance with Sections 15 and 16 of the GNU General Public License v3.0:
This program is distributed in the hope that it will be useful, but **WITHOUT ANY WARRANTY**; without even the implied warranty of **MERCHANTABILITY** or **FITNESS FOR A PARTICULAR PURPOSE**. See [LICENSE.md](LICENSE.md) for more details.
