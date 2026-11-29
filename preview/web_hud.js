import atlasUrl from './controls.svg';

// Godot sends the same atlas draw list it uses in its own CanvasLayer.
export function createHud(canvas, surface, sendPointer) {
  const context = canvas.getContext('2d');
  const atlas = new Image();
  const pointers = new Set();
  let frame;

  function controlsIn(rect) {
    if (!frame) return [];
    const [designWidth, designHeight, controls] = frame[rect.width < rect.height ? 1 : 0];
    const scale = Math.min(rect.width / designWidth, rect.height / designHeight);
    return controls.map(([slot, anchors, offsets, layers]) => {
      const left = anchors[0] * rect.width + offsets[0] * scale;
      const top = anchors[1] * rect.height + offsets[1] * scale;
      const right = anchors[2] * rect.width + offsets[2] * scale;
      const bottom = anchors[3] * rect.height + offsets[3] * scale;
      return {slot, layers, x:(left + right) / 2, y:(top + bottom) / 2,
        radius:Math.min(right - left, bottom - top) / 2};
    });
  }

  function draw() {
    if (!frame || !atlas.naturalWidth) return;
    const rect = canvas.getBoundingClientRect();
    const {width, height} = rect;
    const ratio = Math.min(devicePixelRatio, 2);
    const pixelWidth = Math.round(width * ratio);
    const pixelHeight = Math.round(height * ratio);
    if (canvas.width !== pixelWidth) canvas.width = pixelWidth;
    if (canvas.height !== pixelHeight) canvas.height = pixelHeight;
    context.setTransform(ratio, 0, 0, ratio, 0, 0);
    context.clearRect(0, 0, width, height);
    for (const {x, y, radius, layers} of controlsIn(rect)) {
      for (const [dx, dy, factor, tile, alpha] of layers) {
        const half = radius * factor;
        context.globalAlpha = alpha;
        context.drawImage(atlas, tile * 96, 0, 96, 96,
          x + dx * radius - half, y + dy * radius - half, 2 * half, 2 * half);
      }
    }
  }
  atlas.onload = draw;
  atlas.src = atlasUrl;
  new ResizeObserver(draw).observe(canvas);

  function send(event, phase) {
    const r = canvas.getBoundingClientRect();
    sendPointer([event.pointerId, phase, Math.round(r.width), Math.round(r.height),
      Math.round(event.clientX - r.left), Math.round(event.clientY - r.top), Number(event.pointerType === 'mouse')]);
  }
  surface.addEventListener('pointerdown', event => {
    if (event.button !== 0) return;
    surface.setPointerCapture(event.pointerId);
    pointers.add(event.pointerId);
    send(event, 0);
  });
  surface.addEventListener('pointermove', event => {
    if (pointers.has(event.pointerId)) send(event, 1);
  });
  function finish(event, phase) {
    if (pointers.delete(event.pointerId)) send(event, phase);
  }
  surface.addEventListener('pointerup', event => finish(event, 2));
  surface.addEventListener('pointercancel', event => finish(event, 3));
  surface.addEventListener('lostpointercapture', event => finish(event, 3));
  return {
    setFrame(text) { frame = JSON.parse(text); draw(); },
    controlBounds(slot) {
      const rect = canvas.getBoundingClientRect();
      const item = controlsIn(rect).find(control => control.slot === slot);
      return item && {x:rect.left + item.x, y:rect.top + item.y, radius:item.radius};
    },
    reset() {
      pointers.clear();
      sendPointer([0, -1, 0, 0, 0, 0, 0]);
    }
  };
}
