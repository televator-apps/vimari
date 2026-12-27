module.exports = {
  testEnvironment: "jsdom",
  setupFiles: [
    "./Vimari Extension/js/mocks.js",
    "./Vimari Extension/json/defaultSettings.json",
    "./Vimari Extension/js/lib/mousetrap.js",
    "./Vimari Extension/js/injected.js"
  ]
};
