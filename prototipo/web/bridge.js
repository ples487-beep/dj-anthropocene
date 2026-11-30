(function () {
  if (window.game) {
    return;
  }

  var handlers = {};
  var state = { act: 1, flags: [], items: [], close_locked: false, navigation_locked: false };
  var pageId = null;

  function slug(text) {
    return (text || "").toLowerCase().replace(/[^a-z0-9]+/g, "_").replace(/^_+|_+$/g, "").slice(0, 32) || "link";
  }

  function defaultPage() {
    var declared = document.documentElement.getAttribute("data-page");
    if (declared) {
      return declared;
    }
    var parts = location.pathname.split("/").filter(Boolean);
    var file = (parts.pop() || "").replace(/\.[^.]*$/, "");
    return slug(file && file !== "index" ? file : parts.pop());
  }

  function emit(type, data) {
    (handlers[type] || []).slice().forEach(function (handler) {
      handler(data);
    });
  }

  var game = {
    state: state,
    ready: false,
    send: function (type, data) {
      window.sendIpcMessage(JSON.stringify({ type: type, data: data === undefined ? null : data }));
    },
    on: function (type, handler) {
      (handlers[type] = handlers[type] || []).push(handler);
      if (type === "state" && game.ready) {
        handler(state);
      }
    },
    has: function (flag) {
      return state.flags.indexOf(flag) !== -1;
    },
    hasItem: function (item) {
      return state.items.indexOf(item) !== -1;
    },
    flag: function (flag, value) {
      game.send("flag", { name: flag, value: value !== false });
    },
    glitch: function (duration, strength) {
      game.send("glitch", { duration: duration || 0.6, strength: strength || 1.0 });
    },
    // Tells the game (and the playtest log) which page is on screen.
    page: function (id) {
      if (id && id !== pageId) {
        pageId = id;
        game.send("page", id);
      }
    }
  };

  window.ipcMessage.addListener(function (raw) {
    var message;
    try {
      message = JSON.parse(raw);
    } catch (error) {
      message = { type: "message", data: raw };
    }
    if (message.type === "state") {
      Object.assign(state, message.data);
      game.ready = true;
    }
    emit(message.type, message.data);
  });

  document.addEventListener("DOMContentLoaded", function () {
    if (pageId === null) {
      game.page(defaultPage());
    }
  });

  document.addEventListener("click", function (event) {
    var link = event.target.closest ? event.target.closest("a") : null;
    if (!link) {
      return;
    }
    var href = link.getAttribute("href");
    game.send("link", { id: link.id || slug(link.textContent), href: href ? link.href : "" });
    if (href !== null && state.navigation_locked) {
      event.preventDefault();
      event.stopPropagation();
      game.send("link_blocked", link.href);
    }
  }, true);

  window.game = game;
})();
