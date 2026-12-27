# Developers

## Setup

```sh
git clone https://github.com/televator-apps/vimari.git
cd vimari
```

CI runs the JavaScript tests and an unsigned macOS build independently on every push and pull request. You can run either check from the repository root.

### JavaScript tests

Use Node.js 26 and npm. This command installs the locked dependencies with `npm ci` and runs Jest.

```sh
make all test
```

For subsequent runs, use `make test` or `npm test`. Use `make test-watch` to run tests related to changed files and press `a` to run them all. Jest discovers `*.spec.js` and `*.test.js` files under `tests/` and runs them in jsdom with Safari mocks.

The clean install and tests were verified with Node.js 26.15.0 and npm 11.21.3.

### Build the app and extension

Both targets require macOS 12.0 or later. The intended browser baseline is [Safari 15 on macOS Monterey](https://webkit.org/blog/11989/new-webkit-features-in-safari-15/). The build checks do not verify Safari compatibility.

Use the full Xcode installation. If you have multiple versions, set `DEVELOPER_DIR` to the chosen Xcode app’s `Contents/Developer` directory. This CI command builds the app and embedded extension without an Apple developer account.

```sh
xcodebuild -project Vimari.xcodeproj -scheme Vimari -configuration Debug \
  -destination 'generic/platform=macOS' -derivedDataPath DerivedData \
  CODE_SIGNING_ALLOWED=NO build
```

The result is `DerivedData/Build/Products/Debug/Vimari.app`. Both unsigned and development-signed Debug builds were verified on macOS 27.3 with Xcode 27.0 (macOS 27.0 SDK).

### Check a signed build in Safari

1. Open `Vimari.xcodeproj` in Xcode. If needed, [select your signing team](https://help.apple.com/xcode/mac/current/#/dev23aab79b4) for both **Vimari** and **Vimari Extension**. Keep personal signing changes local.
2. Run the **Vimari** scheme on **My Mac** with <kbd>⌘</kbd>+<kbd>R</kbd>.
3. In Safari, enable Vimari under **Settings → Extensions** and allow access to the test site.
4. Load a regular HTTPS page with links, such as [example.com](https://example.com/). With focus outside a text field, press `f` with the default bindings. Check that link hints appear and press Escape to dismiss them.
5. Quit and reopen Safari, then repeat the check. Rebuild and run Vimari, reload the page, and check again. If Vimari disappears, record the macOS, Safari and Xcode versions and which step failed in [#134](https://github.com/televator-apps/vimari/issues/134).

## Contributing

If you'd like to contribute to the development of Vimari you can help us out through several means:

1. Create bug reports for issues you encounter, or look trough existing bug reports and try to reproduce their problems.
2. Try out the latest beta version (if there is one) and report issues back to us.
3. Contribute ideas, if you'd like something to be added to Vimari you can create an issue describing exactly what you have in mind. Together we can help form the idea and get it into Vimari.
4. Contribute code, if you find a bug or issue that you think you can help us solve you are more than welcome to do so.

### Contributing Code

If you want to contribute to Vimari through coding you have to start by selecting an issue to work on. If you'd like to contribute something new, make an issue first to discuss the idea.

You can fork the Vimari source code and make the changes to implement your feature or solve a bug. Once finished you can create a pull request back into the Vimari repository where it can be reviewed.

After a successful review your code will be merged with the master branch and released to Vimari users in the next release. Pretty cool!
