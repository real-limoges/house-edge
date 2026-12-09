import { Engine } from "../engine.js";

export const EngineHook = {
    async mounted() {
        this.chapter = this.el.dataset.chapter;

        // Registered before await. Each hook receives every push, keeping only its own
        this.handleEvent("sweep:progress", ({ chapter, fraction }) => {
            if (chapter === this.chapter)
                this.emit("engine:progress", { fraction });
        });
        this.handleEvent("sweep:result", (payload) => {
            if (payload.chapter === this.chapter)
                this.emit("engine:sweep", payload);
        });

        // No data-run means it's parlays (no WASM code)
        if (!this.el.dataset.run) return;

        const engine = await Engine.load("/engine.wasm");
        if (!this.el.isConnected) return;
        this.engine = engine;
        this.run(JSON.parse(this.el.dataset.run));
    },

    // I put the seed in slots 9 and 10 (remember it's split up)
    run({ config, trials, checkpoints }) {
        const result = this.engine.run(
            Float64Array.from(config),
            trials,
            checkpoints,
        );
        this.emit("engine:result", result);
        return result;
    },

    emit(name, detail) {
        this.el.dispatchEvent(new CustomEvent(name, { detail }));
    },

    destroyed() {
        this.engine = null;
    },
};
