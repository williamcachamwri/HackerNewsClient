# HackerNewsClient

> A fork of [IronsideXXVI/Hacker-News](https://github.com/IronsideXXVI/Hacker-News) by Dylan Ironside, released under the same MIT license. All credit for the original client goes to the upstream project.

## What's different in this fork

- **Obsidian interface style**: minimal, editorial, black and white, over a Metal ordered-dither backdrop with gaussian-blurred reading areas.
- Switch between **classic** and **obsidian** any time with ⌥⌘T. The switch plays a dithered radial dissolve from the pointer.
- Collapsible floating sidebar with spring animation.
- Obsidian theming for the story list, post detail, comments, login, settings and reader mode.
- Reader mode with a clean sans typeface, syntax-highlighted code blocks, horizontal scrolling and copy buttons.
- New dithered app icon.

---


A native macOS client for [Hacker News](https://news.ycombinator.com), built with SwiftUI.

![macOS](https://img.shields.io/badge/macOS-14.0%2B-blue)
![Swift](https://img.shields.io/badge/Swift-5-orange)
![License](https://img.shields.io/badge/license-MIT-green)

## Screenshots

### Obsidian

![Obsidian stories](.github/screenshots/obsidian-stories.png)
![Obsidian article](.github/screenshots/obsidian-article.png)

### Classic

![Stories Grid](.github/screenshots/stories-grid.png)
![Article View](.github/screenshots/article-view.png)
![Comments View](.github/screenshots/comments-view.png)
![Discussion View](.github/screenshots/discussion-view.png)

## Install

Download the latest DMG from the [Releases](https://github.com/IronsideXXVI/Hacker-News/releases) page, open it, and drag the app to Applications. That's it — no Xcode or developer tools needed.

Requires **macOS 14.0** or later.

## Building from Source

For developers who want to build and modify the code:

1. Clone the repository
   ```bash
   git clone https://github.com/IronsideXXVI/Hacker-News.git
   ```
2. Open `Hacker News.xcodeproj` in Xcode 26+
3. Build and run (Cmd+R)

Swift packages (Sparkle) will resolve automatically.

## License

[MIT](LICENSE)
