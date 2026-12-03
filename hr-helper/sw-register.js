if ("serviceWorker" in navigator) {
  window.addEventListener("load", function () {
    navigator.serviceWorker.register("sw.js").catch(function () {
      // 注册失败不影响跳转功能，仅影响离线缓存
    });
  });
}
