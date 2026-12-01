'use strict';
(() => {
  const send = value => window.chrome?.webview
    ? window.chrome.webview.postMessage(value)
    : window.AoniaFingerprint.complete(value);
  let used = false;
  window.matchPlayback = async encoded => {
    if (used) return;
    used = true;
    try {
      const bytes = Uint8Array.from(atob(encoded), character => character.charCodeAt(0));
      const sampleCount = 15 * 8000;
      if (bytes.length !== sampleCount * 2) throw new RangeError('PCM length');
      const view = new DataView(bytes.buffer);
      const samples = new Float32Array(sampleCount);
      let peak = 0;
      for (let index = 0; index < samples.length; ++index) {
        samples[index] = view.getInt16(index * 2, true) / 32768;
        peak = Math.max(peak, Math.abs(samples[index]));
      }
      send(peak < .001 ? '!silence' : await GenerateFP(samples));
    } catch { send('!fingerprint'); }
  };
  window.chrome?.webview?.addEventListener('message', event => window.matchPlayback(event.data));
  send('!ready');
})();
