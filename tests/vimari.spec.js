const expect = require('expect.js');

describe('isExcludedUrl', () => {
    const isExcludedUrl = window.isExcludedUrl;

    it('returns true on same exact domain', () => {
        const excludedUrl = 'specific-domain.com';
        const currentUrl = excludedUrl;
        expect(isExcludedUrl(excludedUrl, currentUrl)).to.be.ok();
    });

    it('returns true on duplicate domains', () => {
        const excludedUrls = 'specific-domain.com,specific-domain.com';
        const currentUrl = 'specific-domain.com';
        expect(isExcludedUrl(excludedUrls, currentUrl)).to.be.ok();
    });

    it('returns true if any domain match', () => {
        const excludedUrls = 'different-domain.com,specific-domain.com';
        const currentUrl = 'specific-domain.com';
        expect(isExcludedUrl(excludedUrls, currentUrl)).to.be.ok();
    });

    it('returns true on comma separated domains', () => {
        const excludedUrls = 'specific-domain.com,different-domain.com';
        const currentUrl = 'specific-domain.com';
        expect(isExcludedUrl(excludedUrls, currentUrl)).to.be.ok();
    });

    it('returns false on different domain', () => {
        const excludedUrl = 'www.different-domain.com';
        const currentUrl = 'specific-domain.com';
        expect(isExcludedUrl(excludedUrl, currentUrl)).to.not.be.ok();
    });

    it('returns false if no domains match', () => {
        const excludedUrls = 'www.different-domain.com,www.different-domain-2.com';
        const currentUrl = 'specific-domain.com';
        expect(isExcludedUrl(excludedUrls, currentUrl)).to.not.be.ok();
    });

    it('returns false on space separated domains', () => {
        const excludedUrls = 'specific-domain.com different-domain.com';
        const currentUrl = 'specific-domain.com';
        expect(isExcludedUrl(excludedUrls, currentUrl)).to.not.be.ok();
    });

    it('returns true on string added in front of current URL', () => {
        const excludedUrl = 'specific-domain.com';
        const currentUrl = 'http://specific-domain.com';
        expect(isExcludedUrl(excludedUrl, currentUrl)).to.be.ok();
    });

    it('returns true on string appended to current URL', () => {
        const excludedUrl = 'specific-domain.com';
        const currentUrl = 'specific-domain.com/arbitrary-string';
        expect(isExcludedUrl(excludedUrl, currentUrl)).to.be.ok();
    });

    it('returns true on string added on both sides of current URL', () => {
        const excludedUrl = 'specific-domain.com';
        const currentUrl = 'http://specific-domain.com/arbitrary-string';
        expect(isExcludedUrl(excludedUrl, currentUrl)).to.be.ok();
    });

    it('returns true if current URL is less specific than excluded domain', () => {
        let excludedUrl = 'http://specific-domain.com';
        let currentUrl = 'specific-domain.com';
        expect(isExcludedUrl(excludedUrl, currentUrl)).to.be.ok();

        excludedUrl = 'http://www.specific-domain.com';
        currentUrl = 'specific-domain.com';
        expect(isExcludedUrl(excludedUrl, currentUrl)).to.be.ok();
    });

    it('returns true if current URL with appended string is less specific than excluded domain', () => {
        const excludedUrl = 'http://specific-domain.com';
        const currentUrl = 'specific-domain.com/arbitrary-string';
        expect(isExcludedUrl(excludedUrl, currentUrl)).to.be.ok();
    });

    it('returns true even though cases doesn\'t match', () => {
        let excludedUrl = 'SPECIFIC-DOMAIN.com';
        let currentUrl = 'specific-domain.com';
        expect(isExcludedUrl(excludedUrl, currentUrl)).to.be.ok();

        excludedUrl = 'specific-domain.com';
        currentUrl = 'SPECIFIC-DOMAIN.com';
        expect(isExcludedUrl(excludedUrl, currentUrl)).to.be.ok();
    });
});

describe('stripProtocolAndWww', () => {
    const stripProtocolAndWww = window.stripProtocolAndWww;

    it('strips http', () => {
        const url = 'http://specific-domain.com';
        expect(stripProtocolAndWww(url)).to.equal('specific-domain.com');
    });

    it('strips https', () => {
        const url = 'https://specific-domain.com';
        expect(stripProtocolAndWww(url)).to.equal('specific-domain.com');
    });

    it('strips www', () => {
        const url = 'www.specific-domain.com';
        expect(stripProtocolAndWww(url)).to.equal('specific-domain.com');
    });

    it('strips http and www', () => {
        const url = 'http://www.specific-domain.com';
        expect(stripProtocolAndWww(url)).to.equal('specific-domain.com');
    });

    it('strips https and www', () => {
        const url = 'https://www.specific-domain.com';
        expect(stripProtocolAndWww(url)).to.equal('specific-domain.com');
    });
});

describe('isActiveElementEditable', () => {
    it('finds the focused input inside a shadow DOM', () => {
        const input = document.createElement('input');
        const active = jest.spyOn(document, 'activeElement', 'get');
        active.mockReturnValue({ shadowRoot: { activeElement: input } });
        expect(window.isActiveElementEditable()).to.be(true);
        active.mockReturnValue(document.createElement('div'));
        expect(window.isActiveElementEditable()).to.be(false);
        active.mockRestore();
    });
});

describe('Mousetrap.stopCallback', () => {
    it('uses the real target of retargeted shadow DOM events', () => {
        const host = document.createElement('div');
        const stop = target => Boolean(window.Mousetrap.prototype.stopCallback(
            { composedPath: () => [target, host] }, host, 'j'));
        expect(stop(document.createElement('input'))).to.be(true);
        expect(stop(document.createElement('div'))).to.be(false);
    });
});

describe('simulateClick', () => {
    it('only opens elements with a URL in a new tab', () => {
        const dispatchMessage = jest.fn();
        window.safari.extension = { dispatchMessage };
        const button = document.createElement('button');
        button.click = jest.fn();
        window.simulateClick(button, true);
        expect(button.click.mock.calls.length).to.be(1);
        expect(dispatchMessage.mock.calls.length).to.be(0);

        const link = document.createElement('a');
        link.href = 'https://example.com/';
        window.simulateClick(link, true);
        expect(dispatchMessage.mock.calls[0]).to.eql(['openLinkInTab', { url: 'https://example.com/' }]);
    });
});

describe('isVisible', () => {
    it('accepts a pill-shaped element and probes within its bounds', () => {
        global.currentZoomLevel = 100;
        const pill = document.createElement('button');
        // jsdom does not compute these styles itself.
        const computedStyle = jest.spyOn(window, 'getComputedStyle').mockReturnValue({
            getPropertyValue: name => ({ visibility: 'visible', display: 'block' })[name],
            borderTopLeftRadius: '9999px',
        });
        document.elementFromPoint = jest.fn(() => pill);
        const rect = { left: 10, top: 10, width: 100, height: 30 };
        expect(window.isVisible(pill, rect)).to.be(true);
        expect(document.elementFromPoint.mock.calls[0]).to.eql([25, 25]);
        computedStyle.mockRestore();
    });
});

describe('insert mode', () => {
    it('is entered with i and reported by the visible tab only', () => {
        const visibility = jest.spyOn(document, 'visibilityState', 'get').mockReturnValue('visible');
        const { reportMode } = window.extensionCommunicatorMock;
        global.HUD = { showForDuration: function () {} };
        window.setSettings(require('../Vimari Extension/json/defaultSettings.json'));
        const pressI = () => {
            const event = new Event('keydown', { bubbles: true, cancelable: true });
            Object.assign(event, { which: 73, key: 'i', composedPath: () => [document.body] });
            document.body.dispatchEvent(event);
            return event;
        };
        // The key that enters insert mode is kept from the website, the next one is not.
        expect(pressI().defaultPrevented).to.be(true);
        expect(reportMode.mock.calls.pop()).to.eql([true]);
        expect(pressI().defaultPrevented).to.be(false);

        // Disabling leaves insert mode and gives all keys to the website, enabling works without a reload.
        const settings = require('../Vimari Extension/json/defaultSettings.json');
        const siteListener = jest.fn();
        document.body.addEventListener('keydown', siteListener);
        window.setSettings({ ...settings, enabled: false });
        expect(reportMode.mock.calls.pop()).to.eql([false]);
        expect(pressI().defaultPrevented).to.be(false);
        expect(siteListener.mock.calls.length).to.be(1);
        window.setSettings({ ...settings, enabled: true });
        expect(pressI().defaultPrevented).to.be(true);
        expect(siteListener.mock.calls.length).to.be(1);

        reportMode.mockClear();
        document.dispatchEvent(new Event('visibilitychange'));
        expect(reportMode.mock.calls).to.eql([[true]]);

        visibility.mockReturnValue('hidden');
        document.dispatchEvent(new Event('visibilitychange'));
        expect(reportMode.mock.calls.length).to.be(1);
        visibility.mockRestore();
    });
});
