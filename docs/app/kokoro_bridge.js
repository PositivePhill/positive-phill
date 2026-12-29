(function () {
  let tts = null;
  let audio = null;
  let loading = null;

  async function load() {
    if (tts) return true;
    if (loading) return loading;
    loading = (async function () {
      const mod = await import(
        "https://cdn.jsdelivr.net/npm/kokoro-js@1.2.1/dist/kokoro.web.js"
      );
      const KokoroTTS = mod.KokoroTTS;
      tts = await KokoroTTS.from_pretrained(
        "onnx-community/Kokoro-82M-v1.0-ONNX",
        { dtype: "q8", device: "wasm" }
      );
      return true;
    })();
    try {
      return await loading;
    } catch (err) {
      loading = null;
      tts = null;
      throw err;
    }
  }

  function stop() {
    if (audio) {
      audio.pause();
      audio.src = "";
      audio = null;
    }
  }

  async function speak(text, voice) {
    await load();
    stop();
    const clip = await tts.generate(String(text || ""), {
      voice: voice || "af_heart",
    });
    const blob = clip.toBlob();
    const url = URL.createObjectURL(blob);
    audio = new Audio(url);
    await audio.play();
    await new Promise(function (resolve) {
      audio.onended = resolve;
      audio.onerror = resolve;
    });
    URL.revokeObjectURL(url);
  }

  window.ppKokoro = {
    load: load,
    speak: speak,
    stop: stop,
    isReady: function () {
      return !!tts;
    },
  };
})();
