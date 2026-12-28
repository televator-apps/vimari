const defaults = require('../Vimari Extension/json/defaultSettings.json');

describe('settings received by the content script', () => {
    let receive, closeTab, open, listen;

    beforeAll(() => {
        // Capture the real settings callback and keep the bundled Mousetrap.
        global.SafariExtensionCommunicator = handler => {
            receive = settings => handler({name: 'updateSettingsEvent', message: settings});
            return {
                requestSettingsUpdate() {},
                requestCloseTab() { closeTab(); }
            };
        };
        global.linkHintsModeActivated = false;
        jest.resetModules();
        require('../Vimari Extension/js/injected.js');
    });

    beforeEach(() => {
        closeTab = jest.fn();
        open = jest.spyOn(window, 'open').mockImplementation(() => {});
        listen = jest.spyOn(document, 'addEventListener');
    });

    afterEach(() => {
        Mousetrap.reset();
        for (const args of listen.mock.calls) document.removeEventListener(...args);
        jest.restoreAllMocks();
    });

    function press(key, ctrlKey = false) {
        const event = new KeyboardEvent('keydown', {
            key, which: key.toUpperCase().charCodeAt(0), ctrlKey, bubbles: true, cancelable: true
        });
        document.body.dispatchEvent(event);
        return event.defaultPrevented;
    }

    it('still registers later actions if reload is missing (#298)', () => {
        const bindings = {...defaults.bindings};
        delete bindings.reload;
        receive({...defaults, bindings});
        expect(press('x')).toBe(true);
        expect(closeTab).toHaveBeenCalledTimes(1);
    });

    it('applies shortcut arrays and modifiers, and leaves an unbound key to the page', () => {
        receive({...defaults, modifier: 'ctrl', bindings: {closeTab: ['c', 'v'], reload: []}});
        expect(press('c')).toBe(false);
        expect(press('c', true)).toBe(true);
        expect(press('v', true)).toBe(true);
        expect(closeTab).toHaveBeenCalledTimes(2);
        const site = jest.fn();
        document.body.addEventListener('keydown', site);
        expect(press('r', true)).toBe(false);
        document.body.removeEventListener('keydown', site);
        expect(site).toHaveBeenCalledTimes(1);
    });

    it('uses custom tab shortcuts and URL with valid JSON (#242, #254, #297)', () => {
        receive({...defaults, openTabUrl: 'https://google.com/', excludedUrls: 'https://youtube.com/*',
            bindings: {...defaults.bindings, closeTab: 'd', scrollDownHalfPage: 'v', goBack: '\\', goForward: '|'}});
        expect(press('d')).toBe(true);
        expect(closeTab).toHaveBeenCalledTimes(1);
        expect(press('t')).toBe(true);
        expect(open).toHaveBeenCalledWith('https://google.com/');
        expect(window.isExcludedUrl('https://youtube.com/*', 'https://www.youtube.com/watch')).toBe(true);
    });

    it('ignores broken or empty exclusions without losing valid ones or disabling shortcuts', () => {
        global.HUD = {showForDuration: jest.fn()};
        receive({...defaults, excludedUrls: '[,example.org,'});
        expect(HUD.showForDuration).toHaveBeenCalledWith(expect.stringContaining('pattern 1 in excludedUrls'), 5000);
        expect(press('x')).toBe(true);
        expect(window.isExcludedUrl('[,example.org,', 'https://example.org')).toBe(true);
    });
});
