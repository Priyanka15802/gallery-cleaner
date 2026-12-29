// The photo that comes out of the camera: the plain picture sign, a sun over
// hills. No people, no place anyone could recognise.
function drawPhoto(c, w, h) {
  c.save();
  c.scale(w / 400, h / 320);
  const sky = c.createLinearGradient(0, 80, 0, 260);
  sky.addColorStop(0, '#8fd6ea');
  sky.addColorStop(1, '#e4f6f8');
  c.fillStyle = sky;
  c.fillRect(0, 0, 400, 320);
  c.fillStyle = '#ef4a6b';
  c.beginPath();
  c.arc(294, 150, 34, 0, 7);
  c.fill();
  c.fillStyle = '#3f93ab';
  c.fill(new Path2D('M170 330L300 206Q312 196 324 206L440 320V330Z'));
  c.fillStyle = '#0d4a60';
  c.fill(new Path2D('M-30 330L128 160Q142 146 156 160L318 330Z'));
  c.restore();
}
