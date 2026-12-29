(function () {
  let loading = null;
  let ready = false;
  let worker = null;
  let nextId = 1;
  let speakSeq = 0;
  let audioCtx = null;
  let nextStartTime = 0;
  let activeSources = [];
  let playWaiters = [];
  const pending = new Map();
  const clips = new Map();
  const inflight = new Map();
  const cacheLimit = 24;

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

  function clipKey(text, voice) {
    return String(voice || "af_heart") + "\n" + String(text || "");
  }

  function rememberClip(key, wav) {
    if (clips.has(key)) clips.delete(key);
    clips.set(key, wav);
    while (clips.size > cacheLimit) {
      const oldest = clips.keys().next().value;
      clips.delete(oldest);
    }
  }

  function splitSpeakChunks(text) {
    const raw = String(text || "").trim();
    if (!raw) return [];
    const sentences = raw.match(/[^.!?]+[.!?]+|[^.!?]+$/g) || [raw];
    const chunks = [];
    sentences.forEach(function (sentence) {
      const piece = sentence.trim();
      if (!piece) return;
      // Keep short lines whole so the voice stays natural. Split only a
      // long sentence at a comma or semicolon, where a speaker would pause.
      if (piece.length <= 88 || !/[,;:]/.test(piece)) {
        chunks.push(piece);
        return;
      }
      const parts = piece.split(/([,;:])\s+/);
      let current = "";
      for (let i = 0; i < parts.length; i++) {
        const part = parts[i];
        if (!part) continue;
        if (/^[,;:]$/.test(part)) {
          current += part;
          if (current.trim()) chunks.push(current.trim());
          current = "";
          continue;
        }
        current = current ? current + " " + part : part;
      }
      if (current.trim()) chunks.push(current.trim());
    });
    return chunks.length ? chunks : [raw];
  }

  async function ensureClip(text, voice, priority) {
    const key = clipKey(text, voice);
    if (clips.has(key)) return clips.get(key);
    if (inflight.has(key)) return inflight.get(key);
    const pendingClip = callWorker("generate", {
      text: String(text || ""),
      voice: voice || "af_heart",
      priority: priority || "high",
    }).then(function (result) {
      rememberClip(key, result.wav);
      inflight.delete(key);
      return result.wav;
    }).catch(function (err) {
      inflight.delete(key);
      throw err;
    });
    inflight.set(key, pendingClip);
    return pendingClip;
  }

  async function prefetch(text, voice) {
    const line = String(text || "").trim();
    if (!line) return;
    await load();
    const chunks = splitSpeakChunks(line);
    for (let i = 0; i < chunks.length; i++) {
      await ensureClip(chunks[i], voice || "af_heart", "low");
    }
  }

  function resolvePlayWaiters() {
    const waiters = playWaiters;
    playWaiters = [];
    waiters.forEach(function (resolve) {
      resolve();
    });
  }

  function stopPlayback() {
    activeSources.forEach(function (source) {
      try {
        source.stop();
      } catch (_) {}
      try {
        source.disconnect();
      } catch (_) {}
    });
    activeSources = [];
    nextStartTime = 0;
    resolvePlayWaiters();
  }

  function stop() {
    speakSeq++;
    stopPlayback();
  }

  async function ensureContext() {
    const Ctor = window.AudioContext || window.webkitAudioContext;
    if (!Ctor) return null;
    if (!audioCtx) audioCtx = new Ctor();
    if (audioCtx.state === "suspended") {
      try {
        await audioCtx.resume();
      } catch (_) {}
    }
    return audioCtx;
  }

  async function scheduleWav(wav, mySeq) {
    if (mySeq !== speakSeq) return;
    const context = await ensureContext();
    if (!context) {
      await playWavFallback(wav, mySeq);
      return;
    }
    const decoded = await context.decodeAudioData(wav.slice(0));
    if (mySeq !== speakSeq) return;
    const source = context.createBufferSource();
    source.buffer = decoded;
    source.connect(context.destination);
    const startAt = Math.max(context.currentTime + 0.015, nextStartTime || 0);
    source.start(startAt);
    nextStartTime = startAt + decoded.duration;
    activeSources.push(source);
    await new Promise(function (resolve) {
      playWaiters.push(resolve);
      source.onended = function () {
        resolve();
      };
    });
  }

  async function playWavFallback(wav, mySeq) {
    if (mySeq !== speakSeq) return;
    const blob = new Blob([wav], { type: "audio/wav" });
    const url = URL.createObjectURL(blob);
    const audio = new Audio(url);
    try {
      await audio.play();
      await new Promise(function (resolve) {
        playWaiters.push(resolve);
        audio.onended = resolve;
        audio.onerror = resolve;
      });
    } catch (err) {
      if (!(err && err.name === "AbortError")) throw err;
    } finally {
      URL.revokeObjectURL(url);
    }
  }

  async function speak(text, voice) {
    const mySeq = ++speakSeq;
    const line = String(text || "").trim();
    const chosenVoice = voice || "af_heart";
    await load();
    if (mySeq !== speakSeq) return;
    stopPlayback();
    await ensureContext();
    const chunks = splitSpeakChunks(line);
    const playing = [];
    for (let i = 0; i < chunks.length; i++) {
      const wav = await ensureClip(chunks[i], chosenVoice, "high");
      if (mySeq !== speakSeq) return;
      playing.push(scheduleWav(wav, mySeq));
    }
    await Promise.all(playing);
  }

  window.ppKokoro = {
    load: load,
    speak: speak,
    prefetch: prefetch,
    stop: stop,
    isReady: function () {
      return ready;
    },
  };
})();
