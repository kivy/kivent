---
title: Games on phones
description: Put your KivEnt game on an Android phone or an iPhone with KivyForge.
---

# Phones

Get your game working on your computer first.

## Android

KivEnt runs on Android, on phones and tablets with a 64-bit ARM processor and on
the emulator. Get your game working on your computer first. This part takes more
experience.

[KivyForge](https://github.com/ElliotGarbus/kivyforge) turns a Kivy project into
an Android app. It is new and still in beta. Start with its
[Android guide](https://elliotgarbus.github.io/kivyforge/get-started/quickstart-android/),
which builds an app without KivEnt.

KivEnt then has to be built for Android too:

1. Open the latest green run of the
   [Android workflow](https://github.com/kivy/kivent/actions/workflows/android.yml?query=branch%3Amaster+is%3Asuccess)
   and download the `android-wheels` files. You need to be signed in to GitHub,
   and they are deleted after 7 days.
2. Unzip them into a `wheels` folder in your project.
3. Point KivyForge at that folder, and list the KivEnt modules you use.

[`.github/android`](https://github.com/kivy/kivent/tree/master/.github/android) is a small, complete app that does this. Our
tests build it and run it in the emulator, so copy its `pyproject.toml` if you
get stuck.

## iOS

**This is experimental.** KivEnt runs on the iPhone and in its simulator, but only
with Kivy 3, which isn't released yet. You need a Mac with an Apple processor and
[Xcode](https://developer.apple.com/xcode/).

KivyForge makes iOS apps too. Start with its
[iOS guide](https://elliotgarbus.github.io/kivyforge/get-started/quickstart-ios/),
which builds an app without KivEnt. Then add KivEnt:

1. Open the latest green run of the
   [Build workflow](https://github.com/kivy/kivent/actions/workflows/build.yml?query=branch%3Amaster+is%3Asuccess)
   and download the `ios-wheels` file. You need to be signed in to GitHub, and it
   is deleted after 7 days.
2. Unzip it into a `wheels` folder in your project.
3. Copy the settings you need from
   [`.github/ios/pyproject.toml`](https://github.com/kivy/kivent/blob/master/.github/ios/pyproject.toml), our own test app.
   It has the right version of Kivy and points KivyForge at that folder.

To run your game on your own iPhone, you also need an Apple account. A free one is
enough for testing.

