Changelog
-------------

### Unreleased

* Require macOS 12 or later, the minimum supported by current Xcode versions
* Fix crash when opening an element without a URL in a new tab, it is now clicked instead
* Recognise inputs in shadow DOM and all contenteditable elements, so typing no longer triggers bindings
* Keep the <kbd>i</kbd> that enters insert mode from triggering website shortcuts, such as "new issue" on GitLab
* Add a toolbar menu to turn Vimari on or off, everywhere or for the current site
* Show an orange toolbar icon in insert mode
* Show link hints on small and heavily rounded elements ([#300](https://github.com/televator-apps/vimari/issues/300))

### 2.1.1

* Rebuild for Apple Silicon
* Fixes excludedUrls handling

### 2.1.0
* Add `transparentBindings` setting that allows the use of non-bound keys in normal mode ([#188](https://github.com/televator-apps/vimari/issues/188)).
* Remove eager link hint triggering [#190](https://github.com/televator-apps/vimari/issues/190)
* Use `window.open` for `openNewTab` action [#189](https://github.com/televator-apps/vimari/issues/189)
* Add user customisation (based on the work of @nieldm [#163](https://github.com/televator-apps/vimari/pull/163)).
* Update Vimari interface to allow users access to their configuration.
* Remove `closeTabReverse` action.
* Normal mode now isolates keybindings from the underlying website, this means that to interact with the underlying website you need to enter insert mode.
* You can enter insert mode by pressing <kbd>i</kbd> and exit the mode by pressing <kbd>esc</kbd>. Activating either mode will display the HUD.
* In insert mode Vimari keybindings are disabled (except for <kbd>esc</kbd> which brings you back to normal mode) allowing you to interact with the underlying website.
* Add `goToFirstInput` action on <kbd>g i</kbd> by default (by [isundaylee](https://github.com/isundaylee)).
* Add smooth scrolling (based on sVim implementation).

### 2.0.3 (2019-09-26)

* Fix newTabHintToggle to use shift+f instead of F
* Implement forward tab and backward tab commands.
* Close tab with x is now implemented. Note that this relies on Safari's default behaviour to choose whether to switch to the left or right tab after closing the current tab.

### 2.0.2 (2019-09-23)

* Release a signed, notarized App and Safari App Extension 
* Reverse link hints, so nearby links have different hints [#77](https://github.com/televator-apps/vimari/issues/77)
* Hide non-matching link hints [#79](https://github.com/televator-apps/vimari/issues/79)
* Show state of extension in main application

### 2.0.0 (14/7/2018)
* vimari now exists as a Safari App Extension, making it compatible with Safari
  version 12

### 1.13.0 (16/8/2018)
* New fresh icon
* Removed shift as default modifier key
* 't' now opens new tab
* HUD now looks nicer
* Open link in new tab now works (bugfix)
* Excluded URL doesn't need to be exact anymore (bugfix)

### 1.2 - 1.12 skipped

### 1.1 (31/07/2011)
* Updated to work with the new version of Safari on lion
* Removed history forward / back
* Changed directory structure to make it more developer friendly

### 1.0 (21/11/2010)
* Changed the way vimari modifier keys work.  ESC key depricated.  Now use CTRL-modifierkey.

### 0.4 (17/11/2010)
* First BETA release !
* Press ESC to enter a permanent state of 'non' insert mode.  Clicking on any input then exits insert mode.  This fixes several issues with google and facebook.

### 0.3 (16/11/2010)
* Moved the extension startup code to be loaded before the browser page.  Events can now be intercepted before they are passed to the browser page.
* Created a manifest file, this allows automatic updates to take place.
* Added insert mode.  If the selected node can accept an input, the extension is disabled.  This functionality still needs some work.
* Ported the HUD from vimium.  The hud displays information along the bottom of the screen.  The hud has been ported but is not used for very much at the moment.

### 0.2 (14/11/2010)
* Pressing ESC now removes focus from any input fields and activates modifiers

### 0.1 (14/11/1020)
* First alpa release of vimari.  Added basic features but still very buggy.
