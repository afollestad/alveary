(function () {
    var panel = document.getElementById('support-options');
    if (!panel) return;

    var button = document.querySelector('.support-toggle');

    // On iOS, opening a top-layer popover hides page content behind Safari's bottom toolbar.
    var useNative = panel.showPopover && !CSS.supports('-webkit-touch-callout', 'none');

    function setOpen(open) {
        panel.classList.toggle('is-open', open);
        button.setAttribute('aria-expanded', String(open));
    }

    // Touch browsers can delay :active until the tap has already ended.
    function press(event) {
        if (event.pointerType !== 'touch') return;
        var control = event.currentTarget;
        control.classList.add('is-pressed');
        control.addEventListener('lostpointercapture', function () {
            control.classList.remove('is-pressed');
        }, { once: true });
    }

    button.addEventListener('pointerdown', press);
    panel.querySelectorAll('a').forEach(function (link) {
        link.addEventListener('pointerdown', press);
    });

    panel.addEventListener('click', function (event) {
        if (!event.target.closest('a')) return;
        if (useNative) panel.hidePopover();
        else setOpen(false);
        button.focus();
    });

    if (useNative) return;

    button.removeAttribute('popovertarget');
    panel.removeAttribute('popover');
    button.setAttribute('aria-controls', panel.id);
    setOpen(false);
    button.addEventListener('click', function () {
        setOpen(!panel.classList.contains('is-open'));
    });
    document.addEventListener('click', function (event) {
        if (!button.contains(event.target) && !panel.contains(event.target)) setOpen(false);
    });
    document.addEventListener('keydown', function (event) {
        if (event.key !== 'Escape' || !panel.classList.contains('is-open')) return;
        setOpen(false);
        button.focus();
    });
})();
