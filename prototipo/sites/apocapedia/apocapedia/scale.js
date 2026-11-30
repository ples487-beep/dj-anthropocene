(function () {
  var BASE_W = 1280;

  function fit() {
    var z = window.innerWidth / BASE_W;
    var root = document.documentElement;
    root.style.setProperty("--z", z);
    root.style.zoom = z;
  }

  fit();
  window.addEventListener("resize", fit);
})();