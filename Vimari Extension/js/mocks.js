var safari = {
    self: {
        tab: {
            dispatchMessage: function () {},
        },
        addEventListener: function () {},
    }
};
window.safari = safari;

window.extensionCommunicatorMock = {
  requestSettingsUpdate: function () {},
  reportMode: jest.fn(),
};
global.SafariExtensionCommunicator = function () {
  return window.extensionCommunicatorMock;
};
