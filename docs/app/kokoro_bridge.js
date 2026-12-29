(function () {
  let audio = null;
  let loading = null;
  let ready = false;
  let worker = null;
  let nextId = 1;
  let speakSeq = 0;
  let playResolve = null;
  const pending = new Map();

  const localPrefix = new URL(
    "kokoro/Kokoro-82M-v1.0-ONNX/",
    document.baseURI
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

  const originalFetch = window.fetch.bind(window);
  window.fetch = function (input, init) {
    const url = typeof input === "string" ? input : input && input.url;
    const local = localUrlFor(url);
    if (local) return originalFetch(local, init);
    return originalFetch(input, init);
  };

  function ensureWorker() {
    if (worker) return worker;
    worker = new Worker(new URL("kokoro_worker.js", document.baseURI), {
      type: "module",
    });
    worker.onmessage = function (event) {
      const data = event.data || {};
      const waiter = pending.get(data.id);
      if (!waiter) return;
      pending.delete(data.id);
      if (data.ok) waiter.resolve(data);
      else waiter.reject(new Error(data.error || "Kokoro worker failed"));
    };
    worker.onerror = function (event) {
      const err = new Error(event.message || "Kokoro worker error");
      pending.forEach(function (waiter) {
        waiter.reject(err);
      });
      pending.clear();
    };
    return worker;
  }

  function callWorker(type, payload) {
    const id = nextId++;
    return new Promise(function (resolve, reject) {
      pending.set(id, { resolve: resolve, reject: reject });
      ensureWorker().postMessage(Object.assign({ id: id, type: type }, payload || {}));
    });
  }

  async function load() {
    if (ready) return true;
    if (loading) return loading;
    loading = callWorker("load")
      .then(function () {
        ready = true;
        return true;
      })
      .catch(function (err) {
        loading = null;
        ready = false;
        throw err;
      });
    return loading;
  }

  function stopPlayback() {
    if (audio) {
      audio.pause();
      audio.src = "";
      audio = null;
    }
    if (playResolve) {
      const resolve = playResolve;
      playResolve = null;
      resolve();
    }
  }

  function stop() {
    speakSeq++;
    stopPlayback();
  }

  async function speak(text, voice) {
    const mySeq = ++speakSeq;
    await load();
    if (mySeq !== speakSeq) return;
    stopPlayback();
    const result = await callWorker("generate", {
      text: String(text || ""),
      voice: voice || "af_heart",
    });
    if (mySeq !== speakSeq) return;
    const blob = new Blob([result.wav], { type: "audio/wav" });
    const url = URL.createObjectURL(blob);
    audio = new Audio(url);
    try {
      await audio.play();
    } catch (err) {
      URL.revokeObjectURL(url);
      if (err && err.name === "AbortError") return;
      throw err;
    }
    if (mySeq !== speakSeq) {
      URL.revokeObjectURL(url);
      return;
    }
    await new Promise(function (resolve) {
      playResolve = resolve;
      audio.onended = resolve;
      audio.onerror = resolve;
    });
    playResolve = null;
    URL.revokeObjectURL(url);
  }

  window.ppKokoro = {
    load: load,
    speak: speak,
    stop: stop,
    isReady: function () {
      return ready;
    },
  };
})();
