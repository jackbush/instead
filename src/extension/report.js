// Safari only, on the website's connect page (build.sh): has the worker tell
// the app what access the extension has, then lets the page know it can go
// back to the app (website/connect.js).
(globalThis.browser ?? globalThis.chrome).runtime.sendMessage({ type: "report" })
  .then((reported) => { if (reported) dispatchEvent(new Event("instead-reported")); }, () => {});
