<div align="center">
  <img src="app/icon/large.png" width="144" height="144" alt="">
  <h1>Glasshopper</h1>
  <p><b>⌘Tab for windows, not apps. Made of glass.</b></p>
  <p><sub>macOS 26+ &nbsp;·&nbsp; Free &nbsp;·&nbsp; Open source &nbsp;·&nbsp; 100% natural bugs</sub></p>
</div>

![Seven windows in two rows, each on its own piece of clear glass over a green desktop. The second one has a blue outline and three buttons.](images/grid.webp)

## Why

macOS gives you three ways to switch windows, and I can't stand any of them. ⌘Tab switches *apps*: five Safari windows, one icon. ⌘\` flips through one app's windows blind. Mission Control dumps everything on the table and leaves you to dig.

So I lived on other people's switchers for a long time. They did the job, but every one I tried was ugly, and every one was buggy.

In the end I vibe-coded my own. Does it have bugs? Of course it does. But now they are my bugs, and they sit behind very nice glass.

## How it works

**Tap ⌘Tab** and you are back in the previous window. Nothing flashes on the way.

**Hold ⌘Tab** and you see everything you have open: real pictures of real windows, the latest first, with the minimized ones and those on other desktops. Let go on the one you want. That's the whole manual.

**The pause is on purpose.** The grid waits a tenth of a second, so a quick tap never flashes it in your face. Too slow for you? Too fast? **Hold to Show** in the settings goes from 0 to 0.3 seconds.

https://github.com/user-attachments/assets/90298f4f-3a97-426f-b758-16a89eda6a26

## Don't like how it looks? Drag it

<p>
<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="images/settings.webp">
  <img src="images/film.gif" alt="The settings under the open grid. The pointer drags one slider after another, and the windows above change at once: square, round, black, clear, small, large.">
</picture>
</p>

This is the part I'm proud of. Press **S** while the grid is open, and the settings slide in under your own windows. No separate preferences window, no guessing: you drag, the glass changes.

Corners, gaps, padding, text, blur, tint, how dark the desktop gets. You can also hide minimized windows or other desktops, and change both shortcuts. Went too far? **Esc** and nothing happened.

![The same two windows in three looks: clear glass with round corners, tight black cards with small text, and frosted glass with wide margins.](images/looks.webp)

<p align="center"><sub>Same app, three moods.</sub></p>

## Five Safari windows? ⌥Tab

![Three Safari windows side by side in the grid.](images/app-windows.webp)

The same grid, but only with the windows of the app you are in.

## Clean up while you're here

![Three cards, each with the pointer on another button: Quit, Close, Minimize.](images/buttons.webp)

Spotted a window you forgot about last Tuesday? Close it right there, without going to it. If the app wants to ask about unsaved work, its window comes back.

| Key | What it does |
|:--|:--|
| <kbd>Tab</kbd> <kbd>→</kbd> | next window |
| <kbd>⇧ Tab</kbd> <kbd>←</kbd> or the key above Tab | previous window |
| <kbd>↑</kbd> <kbd>↓</kbd> | another row |
| <kbd>Return</kbd> or just let go | go to the window |
| <kbd>W</kbd> | close the window |
| <kbd>D</kbd> | minimize it |
| <kbd>Q</kbd> | quit the whole app (Finder only closes its window) |
| <kbd>S</kbd> | settings |
| <kbd>Esc</kbd> | never mind |

The mouse works too.

## It lives in the menu bar

![The menu under its sign in the menu bar, three times: with the grasshopper, with the leaf, and with the hint switched off.](images/menu.webp)

Same glass, five icons to choose from. The grasshopper is the correct choice, but I won't insist.

## Install

There is no ready download yet, so your Mac builds the app itself. No experience needed: copy, paste, wait a minute. You need macOS 26 or later.

**1. Open Terminal.** Press <kbd>⌘ Space</kbd>, type `Terminal`, press <kbd>Return</kbd>.

**2. Get Apple's free tools.** Paste this and press <kbd>Return</kbd>:

```
xcode-select --install
```

A window opens: click **Install** and wait until it is done. If Terminal says the tools are already installed, go on.

**3. Download and build Glasshopper.** Paste all of it at once and press <kbd>Return</kbd>:

```
cd ~/Downloads &&
git clone -q https://github.com/des-works-dev/Glasshopper.git &&
cd Glasshopper &&
./build.sh install
```

It takes about a minute. Glasshopper lands in your Applications and opens by itself.

**4. Allow two things** in the window that appears, then click **Restart** in it:

- **Accessibility**, to catch the shortcuts and bring windows forward.
- **Screen Recording**, to show what is in the windows.

Now hold <kbd>⌘ Tab</kbd>. After that you can delete the Glasshopper folder from Downloads.

I know, "Screen Recording" sounds scary. The pictures stay in the memory of your Mac, the app never writes them to disk, and there is no network code in it at all. You don't have to believe me, the code is right here.

<details>
<summary>macOS asks for the permissions again after every rebuild?</summary>
<br>

That is because the build has no certificate. If you have one, name it: `SIGN="Apple Development" ./build.sh`.
</details>

## About those bugs

I have tried it on exactly one Mac with exactly one display, and without Stage Manager. Yours is different, so you will probably find something new. Please [open an issue](../../issues): what you pressed, what you expected, what happened instead, and your version of macOS.

Known things that are not bugs, or not mine:

- **Password fields.** While you type a password, macOS gives the keys to nobody else, so you get the old ⌘Tab there.
- **Another switcher.** If AltTab is running, Glasshopper leaves ⌘Tab to it and takes ⌃⌥Tab. It keeps ⌥Tab though: if both apps want that one, change it in either of them.
- **W and D on another desktop.** macOS shows an app the buttons of a window only after you have been on its desktop. Until then the card comes right back. Quitting with Q works.
- **No light theme.** It is always dark. The outline takes the accent color of your Mac.
- **Quit it, and ⌘Tab belongs to macOS again.** Nothing to clean up.

<details>
<summary>For those who read code</summary>
<br>

macOS has no public way to bring one exact window forward across desktops, or to take a picture of a covered one. Glasshopper uses undocumented calls for that, all in `app/System.swift`. A few drawing details in `app/Look.swift`, `app/Menu.swift`, `app/Panel.swift` and `app/main.swift` are undocumented too. A future macOS may break them.

To check a build without opening anything on the screen, run `build/Glasshopper.app/Contents/MacOS/Glasshopper --offscreen look`. It prints PASS or FAIL; the other modes are listed at the top of `app/Check.swift`.
</details>

## License

[MIT](LICENSE). Take it, change it, make it yours.

<p align="center"><br><sub>Made with ❤️ in Claude</sub></p>
