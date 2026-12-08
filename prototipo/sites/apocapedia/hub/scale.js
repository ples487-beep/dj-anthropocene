(function () {
  var stage = document.createElement("div");
  Array.from(document.body.children).forEach(function (el) {
    if (el.tagName !== "SCRIPT") stage.appendChild(el);
  });
  document.body.appendChild(stage);

  document.documentElement.style.cssText = "margin:0;width:100%;height:100%;overflow:hidden";
  document.body.style.cssText += ";margin:0;width:100%;height:100%;overflow:hidden";
  stage.style.cssText = "position:absolute;top:50%;left:50%;width:max-content;transform-origin:center center";

  function fit() {
    stage.style.transform = "translate(-50%,-50%)";
    var k = Math.min(innerWidth / stage.offsetWidth, innerHeight / stage.offsetHeight, 1);
    stage.style.transform = "translate(-50%,-50%) scale(" + k + ")";
  }

  fit();
  addEventListener("load", fit);
  addEventListener("resize", fit);
})();