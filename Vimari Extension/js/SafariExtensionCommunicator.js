var SafariExtensionCommunicator = (function (msgHandler) {
    'use strict'
    var publicAPI = {}

    // Connect the provided message handler to the received messages.
    safari.self.addEventListener("message", msgHandler)

    var sendMessage = function(msgName, userInfo) {
        safari.extension.dispatchMessage(msgName, userInfo)
    }

    publicAPI.requestSettingsUpdate = function() {
        sendMessage("updateSettings", { site: window.location.hostname })
    }
    publicAPI.requestTabForward = function() {
        sendMessage("tabForward")
    }
    publicAPI.requestTabBackward = function() {
        sendMessage("tabBackward")
    }
    publicAPI.requestCloseTab = function () {
        sendMessage("closeTab")
    }
    publicAPI.reportMode = function (insertMode) {
        sendMessage(insertMode ? "insertMode" : "normalMode")
    }

    // Return only the public methods.
    return publicAPI;
});
