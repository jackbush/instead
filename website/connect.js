// The app's "I've done this" opens this page in Safari, where the extension
// tells the app what access it has (src/extension/report.js). Then the page
// goes back to the app. If the extension isn't on or can't see this page it
// says nothing, so the page goes back anyway after two seconds, and the app
// shows which step is left.
const background = paintBackground(document.getElementById("bg"));
function tintEdges() {
  const { top, bottom } = edgeColours(background);
  tintBars(oklabHex(top), oklabHex(bottom));
}
tintEdges();
addEventListener("resize", tintEdges);
const openApp = document.getElementById("open-app");
cutOut(openApp);

// Once per tab, so a tab that Safari reloads later doesn't open the app again.
if (!sessionStorage.getItem("returned")) {
  const reported = new Promise((resolve) => addEventListener("instead-reported", resolve, { once: true }));
  const timeout = new Promise((resolve) => setTimeout(resolve, 2000));
  Promise.race([reported, timeout]).then(() => {
    sessionStorage.setItem("returned", "1");
    location.href = openApp.href;
  });
}
