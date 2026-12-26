// Reloads the page when the dev server restarts, which it does on every change.
// scripts/dev.mjs adds this to each page it serves, with the id of the server
// that served it.
(() => {
  if (top !== self) return; // the page around a frame reloads it too
  const { server } = document.currentScript.dataset;
  let events, retry;
  function connect() {
    disconnect();
    // A browser allows six connections to a server, so tabs in the background
    // give theirs up and catch up when they're looked at.
    if (document.hidden) return;
    events = new EventSource("/dev/server");
    events.onmessage = ({ data }) => { if (data !== server) location.reload(); };
    events.onerror = () => { disconnect(); retry = setTimeout(connect, 250); };
  }
  function disconnect() {
    clearTimeout(retry);
    events?.close();
  }
  document.addEventListener("visibilitychange", connect);
  connect();
})();
