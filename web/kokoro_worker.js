/* Kokoro inference runs here so swipe animations stay on the UI thread. */
const localPrefix = new URL(
  "./kokoro/Kokoro-82M-v1.0-ONNX/",
  self.location.href
).href;

function localUrlFor(url) {
  if (typeof url !== "string") return null;
  const markers = [
    "onnx-community/Kokoro-82M-v1.0-ONNX/resolve/main/",
    "Kokoro-82M-v1.0-ONNX/resolve/main/",
  ];
  for (const marker of markers) {
    const at = url.indexOf(marker);
    if (at !== -1) {
      return localPrefix + url.slice(at + marker.length).split("?")[0];
    }
  }
  return null;
}

const originalFetch = self.fetch.bind(self);
self.fetch = function (input, init) {
  const url = typeof input === "string" ? input : input && input.url;
  const local = localUrlFor(url);
  if (local) return originalFetch(local, init);
  return originalFetch(input, init);
};

let tts = null;
let loading = null;
let draining = false;
const highJobs = [];
const lowJobs = [];

async function loadModel() {
  if (tts) return;
  if (loading) return loading;
  loading = (async function () {
    const mod = await import(
      "https://cdn.jsdelivr.net/npm/kokoro-js@1.2.1/dist/kokoro.web.js"
    );
    const KokoroTTS = mod.KokoroTTS;
    // Stay on WASM. WebGPU is optional and this quantized model is already
    // shipped for WASM; a missing GPU adapter must not block the voice.
    tts = await KokoroTTS.from_pretrained(
      "onnx-community/Kokoro-82M-v1.0-ONNX",
      { dtype: "q8", device: "wasm" }
    );
  })();
  try {
    await loading;
  } catch (err) {
    loading = null;
    tts = null;
    throw err;
  }
}

async function handleMessage(event) {
  const data = event.data || {};
  const id = data.id;
  try {
    if (data.type === "load") {
      await loadModel();
      self.postMessage({ id: id, ok: true });
      return;
    }
    if (data.type === "generate") {
      await loadModel();
      const clip = await tts.generate(String(data.text || ""), {
        voice: data.voice || "af_heart",
      });
      const blob = clip.toBlob();
      const wav = await blob.arrayBuffer();
      self.postMessage({ id: id, ok: true, wav: wav }, [wav]);
      return;
    }
    self.postMessage({ id: id, ok: false, error: "Unknown Kokoro worker request" });
  } catch (err) {
    self.postMessage({
      id: id,
      ok: false,
      error: String(err && err.message ? err.message : err),
    });
  }
}

async function drainJobs() {
  if (draining) return;
  draining = true;
  try {
    while (highJobs.length || lowJobs.length) {
      const event = highJobs.length ? highJobs.shift() : lowJobs.shift();
      await handleMessage(event);
    }
  } finally {
    draining = false;
  }
}

self.onmessage = function (event) {
  const data = event.data || {};
  if (data.priority === "low") lowJobs.push(event);
  else highJobs.push(event);
  drainJobs();
};
