// Minimal P3D smoke test: create a context, draw a 3D box, save a PNG, exit.
void settings() {
  size(1080, 864, P3D);
  smooth(4);
}

void setup() {
  noLoop();
}

void draw() {
  println("GL renderer: " + ((processing.opengl.PGraphicsOpenGL) g).pgl.getString(processing.opengl.PGL.RENDERER));
  println("GL version : " + ((processing.opengl.PGraphicsOpenGL) g).pgl.getString(processing.opengl.PGL.VERSION));
  background(20);
  lights();
  translate(width / 2.0, height / 2.0, 0);
  rotateY(PI / 4);
  rotateX(PI / 6);
  noStroke();
  fill(255, 100, 30);
  box(300);
  save("/out/smoke.png");
  println("SMOKE_OK");
  exit();
}
