const expect = require('expect.js');
const fs = require('fs');
const path = require('path');

describe('link hints on contenteditable text boxes', () => {
    beforeAll(() => {
        // link-hints.js is a classic script, so evaluate it in the global scope.
        const source = fs.readFileSync(path.join(__dirname, '../Vimari Extension/js/link-hints.js'), 'utf8');
        (0, eval)(source);
    });

    afterEach(() => {
        jest.useRealTimers();
        document.body.innerHTML = '';
    });

    it('keeps focus on a contenteditable text box chosen by a hint', () => {
        jest.useFakeTimers();
        const editable = document.createElement('div');
        editable.setAttribute('contenteditable', 'true');
        editable.setAttribute('role', 'textbox');
        editable.setAttribute('tabindex', '0');
        document.body.appendChild(editable);

        const marker = document.createElement('div');
        marker.setAttribute('hintString', 'a');
        marker.clickableItem = editable;
        hintMarkers = [marker];
        hintKeystrokeQueue = ['a'];

        updateLinkHints();
        jest.advanceTimersByTime(1000);

        expect(document.activeElement).to.be(editable);
    });

    it('keeps focus on a hinted element nested inside a contenteditable region', () => {
        jest.useFakeTimers();
        const editable = document.createElement('div');
        editable.setAttribute('contenteditable', 'plaintext-only');
        const child = document.createElement('span');
        child.setAttribute('tabindex', '0');
        editable.appendChild(child);
        document.body.appendChild(editable);

        const marker = document.createElement('div');
        marker.setAttribute('hintString', 'a');
        marker.clickableItem = child;
        hintMarkers = [marker];
        hintKeystrokeQueue = ['a'];

        updateLinkHints();
        jest.advanceTimersByTime(1000);

        expect(document.activeElement).to.be(child);
    });
});
