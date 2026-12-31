// Put into the game's page by the app: says how much memory the engine holds, so the last word before a crash is kept.
(() => {
  if (location.hostname === 'probe.example' || !window.chrome || !chrome.webview) return;
  let memory = null;
  const find = result => {
    const exports = (result.instance || result).exports || {};
    memory = Object.values(exports).find(v => v instanceof WebAssembly.Memory) || memory;
    return result;
  };
  for (const name of ['instantiate', 'instantiateStreaming']) {
    const real = WebAssembly[name];
    WebAssembly[name] = (...args) => real.apply(WebAssembly, args).then(find);
  }
  const started = performance.now();
  let most = 0;
  setInterval(() => {
    if (memory) most = Math.max(most, memory.buffer.byteLength);
    const script = performance.memory ? Math.round(performance.memory.usedJSHeapSize / 1048576) : '?';
    chrome.webview.postMessage(`Game, ${Math.round((performance.now() - started) / 1000)} s in: engine memory ${Math.round(most / 1048576)} MB, script memory ${script} MB`);
  }, 500);
})();
