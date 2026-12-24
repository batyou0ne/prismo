# Prismo for Android and iOS

One Expo + React Native + TypeScript codebase for both stores. Publishing steps (Turkish): [YAYIN.md](YAYIN.md).

```
npm install
npm test            # engine rules
npm run typecheck
npm run web         # quickest way to look at a change
npm run android     # needs the Android SDK
npm run ios         # needs Xcode and CocoaPods
```

## Layout

```
App.tsx            navigation, saving, cards, Android back button
src/engine/        all rules, no UI: board, moves, powers, daily puzzle, tower
src/ui/            Game (board and drag), Tower, Tutorial, shared parts
src/feel.ts        sounds and haptics
src/i18n.ts        English and Turkish texts
tools/             scripts that make the images and sounds, and bots that measure balance
store/             Google Play images and the privacy policy
```

`npm run balance` plays the game with bots of different skill. Run it after changing `RULES` in `engine.ts` or `FLOORS` in `tower.ts`.

## What differs from the Swift version

- A Harmony needs 6 gems of one color in a line instead of 8. Eight of one color pays 5×.
- A full meter always offers a power, also right after the held one is used.
- A piece can be turned as far as needed with one Turn.
- The daily puzzle gives everyone the same pieces for the whole game.
- New: tower mode, first-run tutorial, Turkish, symbols on gems, a question before a game is thrown away.
