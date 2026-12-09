// Include phoenix_html to handle method=PUT/DELETE in forms and buttons.
import "phoenix_html";
// Establish Phoenix Socket and LiveView configuration.
import { Socket } from "phoenix";
import { LiveSocket } from "phoenix_live_view";
import { hooks as colocatedHooks } from "phoenix-colocated/line_three_site";
import { EngineHook } from "./hooks/engine.js";
import topbar from "../vendor/topbar";

const csrfToken = document
    .querySelector("meta[name='csrf-token']")
    .getAttribute("content");
const liveSocket = new LiveSocket("/live", Socket, {
    longPollFallbackMs: 2500,
    params: { _csrf_token: csrfToken },
    hooks: { ...colocatedHooks, Engine: EngineHook },
});

// Show progress bar on live navigation and form submits
// Brass, the --brass token in app.css
topbar.config({ barColors: { 0: "#B8924A" }, shadowColor: "rgba(0, 0, 0, .3)" });
window.addEventListener("phx:page-loading-start", (_info) => topbar.show(300));
window.addEventListener("phx:page-loading-stop", (_info) => topbar.hide());

// connect if there are any LiveViews on the page
liveSocket.connect();

// Exposed for console debugging: liveSocket.enableDebug(), enableLatencySim(ms).
window.liveSocket = liveSocket;

// Dev only: server logs in the browser console, and click-to-open in the editor.
if (process.env.NODE_ENV === "development") {
    window.addEventListener(
        "phx:live_reload:attached",
        ({ detail: reloader }) => {
            reloader.enableServerLogs();

            // Hold "c" to open the caller, "d" to open the component definition.
            let keyDown;
            window.addEventListener("keydown", (e) => (keyDown = e.key));
            window.addEventListener("keyup", (_e) => (keyDown = null));
            window.addEventListener(
                "click",
                (e) => {
                    if (keyDown === "c") {
                        e.preventDefault();
                        e.stopImmediatePropagation();
                        reloader.openEditorAtCaller(e.target);
                    } else if (keyDown === "d") {
                        e.preventDefault();
                        e.stopImmediatePropagation();
                        reloader.openEditorAtDef(e.target);
                    }
                },
                true,
            );

            window.liveReloader = reloader;
        },
    );
}
