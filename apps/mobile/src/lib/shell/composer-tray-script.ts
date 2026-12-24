import { NATIVE_BRIDGE_GLOBAL } from "@bb/mobile-bridge";

const ATTACH_TIMEOUT_MS = 20000;
const PAINT_TIMEOUT_MS = 3000;

export function buildComposerTrayScript(): string {
  return `
(function () {
  if (window.${NATIVE_BRIDGE_GLOBAL}.composerTray) return;
  var BOX = "[data-promptbox]";
  var PLUS = BOX + ' button[aria-label="Prompt actions"]';
  var box = null;
  var passthrough = false;
  var isOpen = false;

  var post = function (message) {
    window.ReactNativeWebView.postMessage(JSON.stringify(message));
  };
  var currentBox = function () {
    if (box && box.isConnected) return box;
    return Array.from(document.querySelectorAll(BOX)).find(function (element) {
      return element.getClientRects().length > 0;
    }) || null;
  };
  var fileInput = function () {
    var element = currentBox();
    return element ? element.querySelector('input[type="file"]') : null;
  };
  var painted = function () {
    return new Promise(function (resolve) {
      requestAnimationFrame(function () { requestAnimationFrame(resolve); });
    });
  };
  var removeButtons = function () {
    var element = currentBox();
    return element
      ? Array.from(element.querySelectorAll('button[aria-label^="Remove "]'))
      : [];
  };
  var labels = function () {
    return removeButtons().map(function (button) {
      return button.getAttribute("aria-label");
    });
  };
  var attachedName = function (before) {
    var element = currentBox();
    if (!element) return null;
    var summary = element.querySelector("[data-promptbox-attachments]");
    if (summary) return summary.getAttribute("role") === "img" ? "" : null;
    var button = removeButtons().find(function (candidate) {
      return before.indexOf(candidate.getAttribute("aria-label")) < 0;
    });
    if (!button) return null;
    var image = button.parentElement.querySelector("img");
    if (image && !image.complete) return null;
    return button.getAttribute("aria-label").slice("Remove ".length);
  };

  document.addEventListener("click", function (event) {
    if (event.target instanceof Element && event.target.matches(BOX + ' input[type="file"]')) {
      box = event.target.closest(BOX);
      event.preventDefault();
      if (!isOpen) post({ type: "composer-tray", action: "toggle" });
      return;
    }
    var plus = event.target instanceof Element && event.target.closest(PLUS);
    if (!plus || passthrough) return;
    box = plus.closest(BOX);
    if (!fileInput()) return;
    event.preventDefault();
    event.stopImmediatePropagation();
    post({ type: "composer-tray", action: "toggle" });
  }, true);

  document.addEventListener("pointerdown", function (event) {
    if (!isOpen || !(event.target instanceof Element) || event.target.closest(BOX)) return;
    post({ type: "composer-tray", action: "close" });
  }, true);

  var lastSent = -1000;
  var sent = function () {
    if (performance.now() - lastSent < 500) return;
    lastSent = performance.now();
    post({ type: "haptic", kind: "impact-light" });
    if (isOpen) post({ type: "composer-tray", action: "close" });
  };
  document.addEventListener("submit", function (event) {
    if (event.target instanceof Element && event.target.matches(BOX)) sent();
  }, true);
  document.addEventListener("pointerup", function (event) {
    if (event.pointerType !== "touch" || !(event.target instanceof Element)) return;
    var button = event.target.closest(BOX + " button[data-promptbox-submit-action]");
    if (!button || button.disabled) return;
    if (button.contains(document.elementFromPoint(event.clientX, event.clientY))) sent();
  }, true);

  var watchPaint = async function () {
    var deadline = performance.now() + ${PAINT_TIMEOUT_MS};
    while (!fileInput() && performance.now() < deadline) await painted();
    await painted();
    post({ type: "composer-tray", action: "painted" });
  };
  watchPaint();

  window.${NATIVE_BRIDGE_GLOBAL}.composerTray = {
    isReady: function () { return fileInput() !== null; },
    setOpen: function (open) {
      isOpen = open;
      if (open && document.activeElement instanceof HTMLElement) document.activeElement.blur();
    },
    more: function () {
      var element = currentBox();
      var plus = element && element.querySelector('button[aria-label="Prompt actions"]');
      if (!plus) return;
      passthrough = true;
      plus.click();
      passthrough = false;
    },
    attach: async function (name, type, data) {
      var input = fileInput();
      if (!input) return null;
      var before = labels();
      var bytes = Uint8Array.from(atob(data), function (c) { return c.charCodeAt(0); });
      var files = new DataTransfer();
      files.items.add(new File([bytes], name, { type: type }));
      input.files = files.files;
      input.dispatchEvent(new Event("change", { bubbles: true }));
      var deadline = performance.now() + ${ATTACH_TIMEOUT_MS};
      while (performance.now() < deadline) {
        await painted();
        var attached = attachedName(before);
        if (attached !== null) { await painted(); return attached; }
      }
      return null;
    },
    remove: function (name) {
      var button = removeButtons().find(function (candidate) {
        return candidate.getAttribute("aria-label") === "Remove " + name;
      });
      if (button) button.click();
    }
  };
})();
true;
`;
}
