// Added to the suggestion page by gradients.js, to reach that page's own params
// and background. The page itself has no way to be edited.
window.studio = {
  set(values, dark) {
    Object.assign(params, values);
    document.documentElement.classList.toggle("dark", dark);
    recolour();
  },
  newCurve() {
    background?.newArc();
    tintBarsToEdges(background);
  },
};
next.addEventListener("click", () => parent.dispatchEvent(new CustomEvent("hue", { detail: params.h })));
// "I'll do this" would open the home page in the frame.
addEventListener("click", (e) => { if (e.target.closest("#done")) e.stopImmediatePropagation(); }, true);
