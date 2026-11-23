public class OavpShape {

  OavpShape() {}

  public void flatbox(float x, float y, float z, float boxWidth, float boxHeight, float boxLength, color visibleColor, color shadeColor) {
    float offsetX = x - (boxWidth/2);
    float offsetY = y - (boxHeight/2);
    float offsetZ = z - (boxLength/2);

    float[] a = { offsetX, offsetY, offsetZ };
    float[] b = { offsetX + boxWidth, offsetY, offsetZ };
    float[] c = { offsetX + boxWidth, offsetY, offsetZ + boxLength };
    float[] d = { offsetX, offsetY, offsetZ + boxLength };
    float[] e = { offsetX, offsetY + boxHeight, offsetZ };
    float[] f = { offsetX + boxWidth, offsetY + boxHeight, offsetZ };
    float[] g = { offsetX + boxWidth, offsetY + boxHeight, offsetZ + boxLength };
    float[] h = { offsetX, offsetY + boxHeight, offsetZ + boxLength };

    // Face 1
    beginShape();
    vertex(a[0] * SCALE_FACTOR, a[1] * SCALE_FACTOR, a[2] * SCALE_FACTOR);
    vertex(b[0] * SCALE_FACTOR, b[1] * SCALE_FACTOR, b[2] * SCALE_FACTOR);
    vertex(c[0] * SCALE_FACTOR, c[1] * SCALE_FACTOR, c[2] * SCALE_FACTOR);
    vertex(d[0] * SCALE_FACTOR, d[1] * SCALE_FACTOR, d[2] * SCALE_FACTOR);
    endShape(CLOSE);

    // Face 2
    beginShape();
    vertex(e[0] * SCALE_FACTOR, e[1] * SCALE_FACTOR, e[2] * SCALE_FACTOR);
    vertex(f[0] * SCALE_FACTOR, f[1] * SCALE_FACTOR, f[2] * SCALE_FACTOR);
    vertex(g[0] * SCALE_FACTOR, g[1] * SCALE_FACTOR, g[2] * SCALE_FACTOR);
    vertex(h[0] * SCALE_FACTOR, h[1] * SCALE_FACTOR, h[2] * SCALE_FACTOR);
    endShape(CLOSE);

    pushStyle();
    fill(visibleColor);

    // Face 3
    beginShape();
    vertex(h[0] * SCALE_FACTOR, h[1] * SCALE_FACTOR, h[2] * SCALE_FACTOR);
    vertex(g[0] * SCALE_FACTOR, g[1] * SCALE_FACTOR, g[2] * SCALE_FACTOR);
    vertex(c[0] * SCALE_FACTOR, c[1] * SCALE_FACTOR, c[2] * SCALE_FACTOR);
    vertex(d[0] * SCALE_FACTOR, d[1] * SCALE_FACTOR, d[2] * SCALE_FACTOR);
    endShape(CLOSE);

    // Face 4
    beginShape();
    vertex(h[0] * SCALE_FACTOR, h[1] * SCALE_FACTOR, h[2] * SCALE_FACTOR);
    vertex(e[0] * SCALE_FACTOR, e[1] * SCALE_FACTOR, e[2] * SCALE_FACTOR);
    vertex(a[0] * SCALE_FACTOR, a[1] * SCALE_FACTOR, a[2] * SCALE_FACTOR);
    vertex(d[0] * SCALE_FACTOR, d[1] * SCALE_FACTOR, d[2] * SCALE_FACTOR);
    endShape(CLOSE);

    fill(shadeColor);

    // Face 5
    beginShape();
    vertex(e[0] * SCALE_FACTOR, e[1] * SCALE_FACTOR, e[2] * SCALE_FACTOR);
    vertex(f[0] * SCALE_FACTOR, f[1] * SCALE_FACTOR, f[2] * SCALE_FACTOR);
    vertex(b[0] * SCALE_FACTOR, b[1] * SCALE_FACTOR, b[2] * SCALE_FACTOR);
    vertex(a[0] * SCALE_FACTOR, a[1] * SCALE_FACTOR, a[2] * SCALE_FACTOR);
    endShape(CLOSE);

    // Face 6
    beginShape();
    vertex(g[0] * SCALE_FACTOR, g[1] * SCALE_FACTOR, g[2] * SCALE_FACTOR);
    vertex(f[0] * SCALE_FACTOR, f[1] * SCALE_FACTOR, f[2] * SCALE_FACTOR);
    vertex(b[0] * SCALE_FACTOR, b[1] * SCALE_FACTOR, b[2] * SCALE_FACTOR);
    vertex(c[0] * SCALE_FACTOR, c[1] * SCALE_FACTOR, c[2] * SCALE_FACTOR);
    endShape(CLOSE);
    popStyle();
  }

  public void flatbox2(float x0, float y0, float z0, float inputW, float inputH, float inputL, color visibleColor, color shadeColor) {
    float x = x0 - (inputW/2);
    float y = y0 - (inputH/2);
    float z = z0 - (inputL/2);

    float boxWidth = x + inputW;
    float boxHeight = y + inputH;
    float boxLength = z + inputL;

    float[] a = { x,        y,         z };
    float[] b = { boxWidth, y,         z };
    float[] c = { x,        boxHeight, z };
    float[] d = { boxWidth, boxHeight, z };

    float[] e = { x,        y,         boxLength };
    float[] f = { boxWidth, y,         boxLength };
    float[] g = { x,        boxHeight, boxLength };
    float[] h = { boxWidth, boxHeight, boxLength };

    pushStyle();
    fill(visibleColor);
    stroke(shadeColor);

    // Face 3
    beginShape();
    vertex(e[0] * SCALE_FACTOR, e[1] * SCALE_FACTOR, e[2] * SCALE_FACTOR);
    vertex(f[0] * SCALE_FACTOR, f[1] * SCALE_FACTOR, f[2] * SCALE_FACTOR);
    vertex(h[0] * SCALE_FACTOR, h[1] * SCALE_FACTOR, h[2] * SCALE_FACTOR);
    vertex(g[0] * SCALE_FACTOR, g[1] * SCALE_FACTOR, g[2] * SCALE_FACTOR);
    endShape(CLOSE);

    fill(shadeColor);
    stroke(visibleColor);

    // Face 1
    beginShape();
    vertex(a[0] * SCALE_FACTOR, a[1] * SCALE_FACTOR, a[2] * SCALE_FACTOR);
    vertex(b[0] * SCALE_FACTOR, b[1] * SCALE_FACTOR, b[2] * SCALE_FACTOR);
    vertex(f[0] * SCALE_FACTOR, f[1] * SCALE_FACTOR, f[2] * SCALE_FACTOR);
    vertex(e[0] * SCALE_FACTOR, e[1] * SCALE_FACTOR, e[2] * SCALE_FACTOR);
    endShape(CLOSE);

    // Face 2
    beginShape();
    vertex(c[0] * SCALE_FACTOR, c[1] * SCALE_FACTOR, c[2] * SCALE_FACTOR);
    vertex(d[0] * SCALE_FACTOR, d[1] * SCALE_FACTOR, d[2] * SCALE_FACTOR);
    vertex(h[0] * SCALE_FACTOR, h[1] * SCALE_FACTOR, h[2] * SCALE_FACTOR);
    vertex(g[0] * SCALE_FACTOR, g[1] * SCALE_FACTOR, g[2] * SCALE_FACTOR);
    endShape(CLOSE);

    // Face 4
    beginShape();
    vertex(a[0] * SCALE_FACTOR, a[1] * SCALE_FACTOR, a[2] * SCALE_FACTOR);
    vertex(e[0] * SCALE_FACTOR, e[1] * SCALE_FACTOR, e[2] * SCALE_FACTOR);
    vertex(g[0] * SCALE_FACTOR, g[1] * SCALE_FACTOR, g[2] * SCALE_FACTOR);
    vertex(c[0] * SCALE_FACTOR, c[1] * SCALE_FACTOR, c[2] * SCALE_FACTOR);
    endShape(CLOSE);


    // Face 5
    beginShape();
    vertex(a[0] * SCALE_FACTOR, a[1] * SCALE_FACTOR, a[2] * SCALE_FACTOR);
    vertex(b[0] * SCALE_FACTOR, b[1] * SCALE_FACTOR, b[2] * SCALE_FACTOR);
    vertex(d[0] * SCALE_FACTOR, d[1] * SCALE_FACTOR, d[2] * SCALE_FACTOR);
    vertex(c[0] * SCALE_FACTOR, c[1] * SCALE_FACTOR, c[2] * SCALE_FACTOR);
    endShape(CLOSE);

    // Face 6
    beginShape();
    vertex(b[0] * SCALE_FACTOR, b[1] * SCALE_FACTOR, b[2] * SCALE_FACTOR);
    vertex(f[0] * SCALE_FACTOR, f[1] * SCALE_FACTOR, f[2] * SCALE_FACTOR);
    vertex(h[0] * SCALE_FACTOR, h[1] * SCALE_FACTOR, h[2] * SCALE_FACTOR);
    vertex(d[0] * SCALE_FACTOR, d[1] * SCALE_FACTOR, d[2] * SCALE_FACTOR);
    endShape(CLOSE);

    popStyle();
  }

  public void squareBasePyramid(float x, float y, float z, float w, float h, float l, color visibleColor, color shadeColor) {
    PVector a = new PVector(x - w/2, y + h/2, z + l/2);
    PVector b = new PVector(x + w/2, y + h/2, z + l/2);
    PVector c = new PVector(x + w/2, y + h/2, z - l/2);
    PVector d = new PVector(x - w/2, y + h/2, z - l/2);
    PVector e = new PVector(x      , y - h/2, z      );

    pushStyle();
    fill(shadeColor);
    stroke(visibleColor);

    // Face 1
    beginShape();
    vertex(a.x * SCALE_FACTOR, a.y * SCALE_FACTOR, a.z * SCALE_FACTOR);
    vertex(b.x * SCALE_FACTOR, b.y * SCALE_FACTOR, b.z * SCALE_FACTOR);
    vertex(e.x * SCALE_FACTOR, e.y * SCALE_FACTOR, e.z * SCALE_FACTOR);
    endShape(CLOSE);

    // Face 2
    beginShape();
    vertex(b.x * SCALE_FACTOR, b.y * SCALE_FACTOR, b.z * SCALE_FACTOR);
    vertex(c.x * SCALE_FACTOR, c.y * SCALE_FACTOR, c.z * SCALE_FACTOR);
    vertex(e.x * SCALE_FACTOR, e.y * SCALE_FACTOR, e.z * SCALE_FACTOR);
    endShape(CLOSE);

    // Face 3
    beginShape();
    vertex(c.x * SCALE_FACTOR, c.y * SCALE_FACTOR, c.z * SCALE_FACTOR);
    vertex(d.x * SCALE_FACTOR, d.y * SCALE_FACTOR, d.z * SCALE_FACTOR);
    vertex(e.x * SCALE_FACTOR, e.y * SCALE_FACTOR, e.z * SCALE_FACTOR);
    endShape(CLOSE);

    // Face 4
    beginShape();
    vertex(d.x * SCALE_FACTOR, d.y * SCALE_FACTOR, d.z * SCALE_FACTOR);
    vertex(a.x * SCALE_FACTOR, a.y * SCALE_FACTOR, a.z * SCALE_FACTOR);
    vertex(e.x * SCALE_FACTOR, e.y * SCALE_FACTOR, e.z * SCALE_FACTOR);
    endShape(CLOSE);

    // Face 5
    beginShape();
    vertex(a.x * SCALE_FACTOR, a.y * SCALE_FACTOR, a.z * SCALE_FACTOR);
    vertex(b.x * SCALE_FACTOR, b.y * SCALE_FACTOR, b.z * SCALE_FACTOR);
    vertex(c.x * SCALE_FACTOR, c.y * SCALE_FACTOR, c.z * SCALE_FACTOR);
    vertex(d.x * SCALE_FACTOR, d.y * SCALE_FACTOR, d.z * SCALE_FACTOR);
    endShape(CLOSE);

    popStyle();
  }

  public void chevron(float x, float y, float w, float h) {
    pushStyle();
    noFill();
    beginShape();

    vertex((x - w/2) * SCALE_FACTOR, (y + h/2) * SCALE_FACTOR);
    vertex(x * SCALE_FACTOR, (y - h/2) * SCALE_FACTOR);
    vertex((x + w/2) * SCALE_FACTOR, (y + h/2) * SCALE_FACTOR);

    endShape();
    popStyle();
  }

  public void hill(float x, float y, float w, float h, float scale, float displacement, float[] terrain) {
    float distance = w / terrain.length;
    beginShape();
    vertex(x * SCALE_FACTOR, terrain[terrain.length - 1] * scale + displacement * SCALE_FACTOR);
    vertex(x * SCALE_FACTOR, h * SCALE_FACTOR);
    vertex(w * SCALE_FACTOR, h * SCALE_FACTOR);
    for (int i = 0; i < terrain.length; i++) {
      vertex((w - (i * distance) * SCALE_FACTOR), (terrain[i] * scale + displacement) * SCALE_FACTOR);
    }
    vertex(x * SCALE_FACTOR, (terrain[terrain.length - 1] * scale + displacement) * SCALE_FACTOR);
    endShape();
  }

  public void hill(float x, float y, float w, float h, float scale, float displacement, float[] terrain, float position) {
    float distance = w / terrain.length;
    beginShape();
    vertex(x * SCALE_FACTOR, (terrain[0] * scale + displacement) * SCALE_FACTOR);
    for (int i = 0; i < terrain.length; i++) {
      float xPos = (1 + i - floorPosDiff(position)) * distance;
      float yPos = terrain[i] * scale + displacement;
      vertex(xPos * SCALE_FACTOR, yPos * SCALE_FACTOR);
    }
    vertex(w * SCALE_FACTOR, (terrain[terrain.length - 1] * scale + displacement) * SCALE_FACTOR);
    vertex(w * SCALE_FACTOR, h * SCALE_FACTOR);
    vertex(x * SCALE_FACTOR, h * SCALE_FACTOR);
    vertex(x * SCALE_FACTOR, (terrain[0] * scale + displacement) * SCALE_FACTOR);
    endShape();
  }

  public void cloud(float x, float y, float w, float h, float scale, float displacement, float[] terrain, float position) {
    float distance = w / terrain.length;

    // Calculate terrain points (same as hill method)
    float[] terrainX = new float[terrain.length];
    float[] terrainY = new float[terrain.length];
    for (int i = 0; i < terrain.length; i++) {
      terrainX[i] = (1 + i - floorPosDiff(position)) * distance * SCALE_FACTOR;
      terrainY[i] = (terrain[i] * scale + displacement) * SCALE_FACTOR;
    }

    beginShape();

    // Draw the top terrain line (noise function)
    for (int i = 0; i < terrain.length; i++) {
      vertex(terrainX[i], terrainY[i]);
    }

    // Connect the last point back to the first point with a straight line
    vertex(terrainX[0], terrainY[0]);

    endShape(CLOSE);
  }

  public void trees(float x, float y, float w, float h, float scale, float displacement, float[][] values, float position) {
    float distance = w / values[0].length;
    for (int i = 0; i < values[0].length; i++) {
      float xPos = (1 + i - floorPosDiff(position)) * distance;
      float yPos = values[0][i] * scale + displacement;
      switch(int(values[1][i])) {
        case 1:
          line(xPos * SCALE_FACTOR, yPos * SCALE_FACTOR, xPos * SCALE_FACTOR, (yPos - 20) * SCALE_FACTOR);
          pushMatrix();
          translate(0, 0, 2 * SCALE_FACTOR);
          ellipse(xPos * SCALE_FACTOR, (yPos - 20) * SCALE_FACTOR, 10 * SCALE_FACTOR, 10 * SCALE_FACTOR);
          popMatrix();
          break;
        case 2:
          line(xPos * SCALE_FACTOR, yPos * SCALE_FACTOR, xPos * SCALE_FACTOR, (yPos - 40) * SCALE_FACTOR);
          pushMatrix();
          translate(0, 0, 2);
          ellipse(xPos * SCALE_FACTOR, (yPos - 40) * SCALE_FACTOR, 20 * SCALE_FACTOR, 20 * SCALE_FACTOR);
          popMatrix();
          break;
        case 3:
          line(xPos * SCALE_FACTOR, yPos * SCALE_FACTOR, xPos * SCALE_FACTOR, (yPos - 60) * SCALE_FACTOR);
          pushMatrix();
          translate(0, 0, 2 * SCALE_FACTOR);
          ellipse(xPos * SCALE_FACTOR, (yPos - 60) * SCALE_FACTOR, 30 * SCALE_FACTOR, 30 * SCALE_FACTOR);
          popMatrix();
          break;
        default:
          break;
      }
    }
    endShape();
  }

  public void dots(float x, float y, float w, float h, float scale, float displacement, float[] terrain) {
    float distance = w / terrain.length;
    beginShape(POINTS);
    for (int i = 0; i < terrain.length; i++) {
      vertex((w - (i * distance) * SCALE_FACTOR), (terrain[i] * scale + displacement) * SCALE_FACTOR);
    }
    endShape();
  }

  public void trapezoid(float x, float y, float w, float h, float displacementA, float displacementB) {
    pushStyle();
    fill(palette.flat.black);
    beginShape();
    vertex(x * SCALE_FACTOR, (y + displacementA) * SCALE_FACTOR);
    vertex(x * SCALE_FACTOR, (y + h) * SCALE_FACTOR);
    vertex((x + w) * SCALE_FACTOR, (y + h) * SCALE_FACTOR);
    vertex((x + w) * SCALE_FACTOR, (y + displacementB) * SCALE_FACTOR);
    vertex(x * SCALE_FACTOR, (y + displacementA) * SCALE_FACTOR);
    endShape(CLOSE);
    popStyle();
  }

  public void cylinder(float x, float y, float h, float radius, int numCircles) {
    float distance = h / numCircles;
    for (int i = 0; i < numCircles; i++) {
      float mult = cos(radians(map(i, 0, numCircles, 0, 360)));
      ellipse(x * SCALE_FACTOR, (y + (i * distance) * SCALE_FACTOR), ((radius / 2) + (radius / 2) * mult) * SCALE_FACTOR, (distance * 1.25) * SCALE_FACTOR);
    }
  }

  public void curvedLine(
    float xStart, float yStart,
    float xEnd,   float yEnd,
    float x1,     float y1,
    float tightness
  ) {
    curveTightness(tightness);
    beginShape();
    curveVertex(xStart * SCALE_FACTOR, yStart * SCALE_FACTOR);
    curveVertex(xStart * SCALE_FACTOR, yStart * SCALE_FACTOR);
    curveVertex(x1 * SCALE_FACTOR, y1 * SCALE_FACTOR);
    curveVertex(xEnd * SCALE_FACTOR, yEnd * SCALE_FACTOR);
    curveVertex(xEnd * SCALE_FACTOR, yEnd * SCALE_FACTOR);
    endShape();
  }

  public void curvedLine(
    float xStart, float yStart,
    float xEnd,   float yEnd,
    float x1,     float y1,
    float x2,     float y2,
    float tightness
  ) {
    curveTightness(tightness);
    beginShape();
    curveVertex(xStart * SCALE_FACTOR, yStart * SCALE_FACTOR);
    curveVertex(xStart * SCALE_FACTOR, yStart * SCALE_FACTOR);
    curveVertex(x1 * SCALE_FACTOR, y1 * SCALE_FACTOR);
    curveVertex(x2 * SCALE_FACTOR, y2 * SCALE_FACTOR);
    curveVertex(xEnd * SCALE_FACTOR, yEnd * SCALE_FACTOR);
    curveVertex(xEnd * SCALE_FACTOR, yEnd * SCALE_FACTOR);
    endShape();
  }

  public void goldenRectangle(float x, float y, float size) {
    float h = size;
    float w = size * PHI;

    rectMode(CENTER);
    rect(x * SCALE_FACTOR, y * SCALE_FACTOR, w * SCALE_FACTOR, h * SCALE_FACTOR);
    rectMode(CORNER);
  }

  public void goldenSpiral(float x, float y, float size) {
    float scale = 0.125;
    float unitSize = size * scale;

    float currentX = x + unitSize * 2.5;
    float currentY = y + unitSize;

    rectMode(CORNER);

    rect(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * SCALE_FACTOR, unitSize * SCALE_FACTOR); // A
    currentX -= unitSize;
    rect(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * SCALE_FACTOR, unitSize * SCALE_FACTOR); // B
    currentY += unitSize;
    rect(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * 2 * SCALE_FACTOR, unitSize * 2 * SCALE_FACTOR); // C
    currentX += unitSize * 2;
    currentY -= unitSize;
    rect(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * 3 * SCALE_FACTOR, unitSize * 3 * SCALE_FACTOR); // D
    currentX -= unitSize * 2;
    currentY -= unitSize * 5;
    rect(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * 5 * SCALE_FACTOR, unitSize * 5 * SCALE_FACTOR); // E
    currentX -= unitSize * 8;
    rect(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * 8 * SCALE_FACTOR, unitSize * 8 * SCALE_FACTOR); // F

    rectMode(CORNER);
  }

  public void goldenSpiralCircles(float x, float y, float size) {
    float scale = 0.125;
    float unitSize = size * scale;

    float currentX = x + unitSize * 2.5;
    float currentY = y + unitSize;

    rectMode(CORNER);
    ellipseMode(CORNER);

    rect(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * SCALE_FACTOR, unitSize * SCALE_FACTOR); // A
    ellipse(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * SCALE_FACTOR, unitSize * SCALE_FACTOR); // A
    currentX -= unitSize;
    rect(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * SCALE_FACTOR, unitSize * SCALE_FACTOR); // B
    ellipse(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * SCALE_FACTOR, unitSize * SCALE_FACTOR); // B
    currentY += unitSize;
    rect(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * 2 * SCALE_FACTOR, unitSize * 2 * SCALE_FACTOR); // C
    ellipse(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * 2 * SCALE_FACTOR, unitSize * 2 * SCALE_FACTOR); // C
    currentX += unitSize * 2;
    currentY -= unitSize;
    rect(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * 3 * SCALE_FACTOR, unitSize * 3 * SCALE_FACTOR); // D
    ellipse(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * 3 * SCALE_FACTOR, unitSize * 3 * SCALE_FACTOR); // D
    currentX -= unitSize * 2;
    currentY -= unitSize * 5;
    rect(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * 5 * SCALE_FACTOR, unitSize * 5 * SCALE_FACTOR); // E
    ellipse(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * 5 * SCALE_FACTOR, unitSize * 5 * SCALE_FACTOR); // E
    currentX -= unitSize * 8;
    rect(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * 8 * SCALE_FACTOR, unitSize * 8 * SCALE_FACTOR); // F
    ellipse(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * 8 * SCALE_FACTOR, unitSize * 8 * SCALE_FACTOR); // F

    rectMode(CORNER);
    ellipseMode(RADIUS);
  }

  public void goldenSpiralCurves(float x, float y, float size) {
    float scale = 0.125;
    float unitSize = size * scale;

    float currentX = x + unitSize * 2.5;
    float currentY = y + unitSize;

    rectMode(CORNER);
    ellipseMode(CENTER);

    rect(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * SCALE_FACTOR, unitSize * SCALE_FACTOR); // A
    arc(currentX * SCALE_FACTOR, (currentY + unitSize) * SCALE_FACTOR, unitSize * 2 * SCALE_FACTOR, unitSize * 2 * SCALE_FACTOR, PI * 1.5 * SCALE_FACTOR, PI * 2 * SCALE_FACTOR);
    currentX -= unitSize;
    rect(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * SCALE_FACTOR, unitSize * SCALE_FACTOR); // B
    arc((currentX + unitSize) * SCALE_FACTOR, (currentY + unitSize) * SCALE_FACTOR, (unitSize * 2) * SCALE_FACTOR, (unitSize * 2) * SCALE_FACTOR, PI * SCALE_FACTOR, PI * 1.5 * SCALE_FACTOR);
    currentY += unitSize;
    rect(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * 2 * SCALE_FACTOR, unitSize * 2 * SCALE_FACTOR); // C
    arc((currentX + unitSize * 2) * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * 4 * SCALE_FACTOR, unitSize * 4 * SCALE_FACTOR, PI * 0.5 * SCALE_FACTOR, PI * SCALE_FACTOR);
    currentX += unitSize * 2;
    currentY -= unitSize;
    rect(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * 3 * SCALE_FACTOR, unitSize * 3 * SCALE_FACTOR); // D
    arc(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * 6 * SCALE_FACTOR, unitSize * 6 * SCALE_FACTOR, 0, PI * 0.5 * SCALE_FACTOR);
    currentX -= unitSize * 2;
    currentY -= unitSize * 5;
    rect(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * 5 * SCALE_FACTOR, unitSize * 5 * SCALE_FACTOR); // E
    arc(currentX * SCALE_FACTOR, (currentY + unitSize * 5) * SCALE_FACTOR, unitSize * 10 * SCALE_FACTOR, unitSize * 10 * SCALE_FACTOR, PI * 1.5 * SCALE_FACTOR, PI * 2 * SCALE_FACTOR);
    currentX -= unitSize * 8;
    rect(currentX * SCALE_FACTOR, currentY * SCALE_FACTOR, unitSize * 8 * SCALE_FACTOR, unitSize * 8 * SCALE_FACTOR); // F
    arc((currentX + unitSize * 8) * SCALE_FACTOR, (currentY + unitSize * 8) * SCALE_FACTOR, unitSize * 16 * SCALE_FACTOR, unitSize * 16 * SCALE_FACTOR, PI * SCALE_FACTOR, PI * 1.5 * SCALE_FACTOR);

    rectMode(CORNER);
    ellipseMode(RADIUS);
  }

  public void ruleOfThirds(float x, float y, float size) {
    float unitSize = size / 8;

    float h = size;
    float w = size * PHI;

    float offsetX = x - w/2;
    float offsetY = y - h/2;

    float thirdH = h / 3;
    float thirdW = w / 3;

    rectMode(CENTER);
    ellipseMode(CENTER);

    rect(x, y, w, h);

    line(offsetX * SCALE_FACTOR, (offsetY + thirdH) * SCALE_FACTOR, (offsetX + w) * SCALE_FACTOR, (offsetY + thirdH) * SCALE_FACTOR);
    line(offsetX * SCALE_FACTOR, (offsetY + thirdH * 2) * SCALE_FACTOR, (offsetX + w) * SCALE_FACTOR, (offsetY + thirdH * 2) * SCALE_FACTOR);
    line((offsetX + thirdW) * SCALE_FACTOR, offsetY * SCALE_FACTOR, (offsetX + thirdW) * SCALE_FACTOR, (offsetY + h) * SCALE_FACTOR);
    line((offsetX + thirdW * 2) * SCALE_FACTOR, offsetY * SCALE_FACTOR, (offsetX + thirdW * 2) * SCALE_FACTOR, (offsetY + h) * SCALE_FACTOR);

    ellipse((offsetX + thirdW) * SCALE_FACTOR, (offsetY + thirdH) * SCALE_FACTOR, unitSize * 0.41 * SCALE_FACTOR, unitSize * 0.41 * SCALE_FACTOR);
    ellipse((offsetX + thirdW * 2) * SCALE_FACTOR, (offsetY + thirdH) * SCALE_FACTOR, unitSize * 0.20 * SCALE_FACTOR, unitSize * 0.20 * SCALE_FACTOR);
    ellipse((offsetX + thirdW) * SCALE_FACTOR, (offsetY + thirdH * 2) * SCALE_FACTOR, unitSize * 0.25 * SCALE_FACTOR, unitSize * 0.25 * SCALE_FACTOR);
    ellipse((offsetX + thirdW * 2) * SCALE_FACTOR, (offsetY + thirdH * 2) * SCALE_FACTOR, unitSize * 0.14 * SCALE_FACTOR, unitSize * 0.14 * SCALE_FACTOR);

    rectMode(CORNER);
    ellipseMode(RADIUS);
  }

  public void phiGrid(float x, float y, float size) {
    float h = size;
    float w = size * PHI;

    float unitSizeH = h / 8;
    float unitSizeW = w / 13;

    float offsetX = x - w/2;
    float offsetY = y - h/2;

    rectMode(CENTER);
    ellipseMode(CENTER);

    rect(x, y, w, h);

    line(offsetX * SCALE_FACTOR, (offsetY + unitSizeH * 3) * SCALE_FACTOR, (offsetX + w) * SCALE_FACTOR, (offsetY + unitSizeH * 3) * SCALE_FACTOR);
    line(offsetX * SCALE_FACTOR, (offsetY + unitSizeH * 5) * SCALE_FACTOR, (offsetX + w) * SCALE_FACTOR, (offsetY + unitSizeH * 5) * SCALE_FACTOR);
    line((offsetX + unitSizeW * 5) * SCALE_FACTOR, offsetY * SCALE_FACTOR, (offsetX + unitSizeW * 5) * SCALE_FACTOR, (offsetY + h) * SCALE_FACTOR);
    line((offsetX + unitSizeW * 8) * SCALE_FACTOR, offsetY * SCALE_FACTOR, (offsetX + unitSizeW * 8) * SCALE_FACTOR, (offsetY + h) * SCALE_FACTOR);

    rectMode(CORNER);
    ellipseMode(RADIUS);
  }

  public void orbitalCircle(
    float x,             float y,
    float orbitalPlaneX, float orbitalPlaneY,
    float position,
    float circleRadius
  ) {
    float orbitalPosition = position / TWO_PI;
    float satelliteX = x + cos(orbitalPosition) * orbitalPlaneX;
    float satelliteY = y + sin(orbitalPosition) * orbitalPlaneY;

    ellipseMode(CENTER);
    ellipse(satelliteX * SCALE_FACTOR, satelliteY * SCALE_FACTOR, circleRadius * SCALE_FACTOR, circleRadius * SCALE_FACTOR);
    ellipseMode(RADIUS);
  }

  public void vegetationA1(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);
    float uniqMultiplier = size * uniqueness;

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    // Bottom Triangle
    beginShape();
    vertex((o.x - (2 * size) + uniqMultiplier) * SCALE_FACTOR, (o.y - (1 * size) - trunkHeight) * SCALE_FACTOR, o.z * SCALE_FACTOR);
    vertex(o.x * SCALE_FACTOR, (o.y - (2 * size) - trunkHeight) * SCALE_FACTOR, o.z * SCALE_FACTOR);
    vertex((o.x + (2 * size) - uniqMultiplier) * SCALE_FACTOR, (o.y - (1 * size) - trunkHeight) * SCALE_FACTOR, o.z * SCALE_FACTOR);
    vertex((o.x - (2 * size) + uniqMultiplier) * SCALE_FACTOR, (o.y - (1 * size) - trunkHeight) * SCALE_FACTOR, o.z * SCALE_FACTOR);
    endShape();

    // Middle Triangle
    beginShape();
    vertex((o.x - (2 * size)) * SCALE_FACTOR, (o.y - (2 * size) - trunkHeight) * SCALE_FACTOR, o.z * SCALE_FACTOR);
    vertex(o.x * SCALE_FACTOR, (o.y - (4 * size) - trunkHeight) * SCALE_FACTOR, o.z * SCALE_FACTOR);
    vertex((o.x + (2 * size)) * SCALE_FACTOR, (o.y - (2 * size) - trunkHeight) * SCALE_FACTOR, o.z * SCALE_FACTOR);
    vertex((o.x - (2 * size)) * SCALE_FACTOR, (o.y - (2 * size) - trunkHeight) * SCALE_FACTOR, o.z * SCALE_FACTOR);
    endShape();

    // Top Triangle
    beginShape();
    vertex((o.x - (2 * size) + uniqMultiplier) * SCALE_FACTOR, (o.y - (4 * size) - trunkHeight) * SCALE_FACTOR, o.z * SCALE_FACTOR);
    vertex(o.x * SCALE_FACTOR, (o.y - (7 * size) - trunkHeight) * SCALE_FACTOR, o.z * SCALE_FACTOR);
    vertex((o.x + (2 * size) - uniqMultiplier) * SCALE_FACTOR, (o.y - (4 * size) - trunkHeight) * SCALE_FACTOR, o.z * SCALE_FACTOR);
    vertex((o.x - (2 * size) + uniqMultiplier) * SCALE_FACTOR, (o.y - (4 * size) - trunkHeight) * SCALE_FACTOR, o.z * SCALE_FACTOR);
    endShape();
  }

  public void vegetationA2(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);
    float uniqMultiplier = size * map(uniqueness, 0, 1, -1, 1);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    // Bottom Triangle
    beginShape();
    vertex(o.x - (2 * size), o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size), o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size), o.y - (1 * size) - trunkHeight, o.z);
    endShape();

    // Middle Triangle
    beginShape();
    vertex(o.x - (2 * size), o.y - (1 * size)                  - trunkHeight, o.z - 1);
    vertex(o.x,              o.y - (4 * size) + uniqMultiplier - trunkHeight, o.z - 1);
    vertex(o.x + (2 * size), o.y - (1 * size)                  - trunkHeight, o.z - 1);
    vertex(o.x - (2 * size), o.y - (1 * size)                  - trunkHeight, o.z - 1);
    endShape();

    // Top Triangle
    beginShape();
    vertex(o.x - (2 * size), o.y - (1 * size) - trunkHeight, o.z - 2);
    vertex(o.x,              o.y - (7 * size) - trunkHeight, o.z - 2);
    vertex(o.x + (2 * size), o.y - (1 * size) - trunkHeight, o.z - 2);
    vertex(o.x - (2 * size), o.y - (1 * size) - trunkHeight, o.z - 2);
    endShape();
  }

  public void vegetationA3(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);
    float uniqMultiplier = size * abs(map(uniqueness, 0, 1, -1, 1));

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    // Bottom Triangle
    beginShape();
    vertex(o.x - (2 * size) + uniqMultiplier, o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x,                               o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size) - uniqMultiplier, o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size) + uniqMultiplier, o.y - (1 * size) - trunkHeight, o.z);
    endShape();

    // Top Triangle
    beginShape();
    vertex(o.x - (2 * size), o.y - (2 * size)                  - trunkHeight, o.z + 1);
    vertex(o.x,              o.y - (7 * size) + uniqMultiplier - trunkHeight, o.z + 1);
    vertex(o.x + (2 * size), o.y - (2 * size)                  - trunkHeight, o.z + 1);
    vertex(o.x - (2 * size), o.y - (2 * size)                  - trunkHeight, o.z + 1);
    endShape();
  }

  public void vegetationA4(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);
    float uniqMultiplier = size * abs(map(uniqueness, 0, 1, -1, 1));

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    // First Triangle
    beginShape();
    vertex(o.x - (2 * size) + uniqMultiplier, o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x,                               o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size) - uniqMultiplier, o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size) + uniqMultiplier, o.y - (1 * size) - trunkHeight, o.z);
    endShape();

    // Second Triangle
    beginShape();
    vertex(o.x - (1 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (2 * size) - trunkHeight, o.z);
    endShape();

    // Third Triangle
    beginShape();
    vertex(o.x - (1 * size) - uniqMultiplier, o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x,                               o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size) + uniqMultiplier, o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size) - uniqMultiplier, o.y - (3 * size) - trunkHeight, o.z);
    endShape();

    // Fourth Triangle
    beginShape();
    vertex(o.x - (1 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (7 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (4 * size) - trunkHeight, o.z);
    endShape();
  }

  public void vegetationA5(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);
    float uniqMultiplier = size * abs(map(uniqueness, 0, 1, -1, 1));

    // First Trunk
    line(o.x, o.y, o.x, o.y - size);

    // Bottom Triangle
    beginShape();
    vertex(o.x - (2 * size) + uniqMultiplier, o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x,                               o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size) - uniqMultiplier, o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size) + uniqMultiplier, o.y - (1 * size) - trunkHeight, o.z);
    endShape();

    // Second Trunk
    line(o.x, o.y - (3 * size) - trunkHeight, o.x, o.y - (4 * size) - trunkHeight);

    // Top Triangle
    beginShape();
    vertex(o.x - (2 * size) + uniqMultiplier, o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x,                               o.y - (7 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size) - uniqMultiplier, o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size) + uniqMultiplier, o.y - (4 * size) - trunkHeight, o.z);
    endShape();
  }

  public void vegetationB1(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    // First Triangle
    beginShape();
    vertex(o.x - (2 * size), o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size), o.y - (1 * size) - trunkHeight, o.z);
    endShape();

    // Second Triangle
    beginShape();
    vertex(o.x,              o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size), o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (1 * size) - trunkHeight, o.z);
    endShape();

    // Third Triangle
    beginShape();
    vertex(o.x - (1 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (2 * size) - trunkHeight, o.z);
    endShape();

    // Fourth Triangle
    beginShape();
    vertex(o.x - (2 * size), o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size), o.y - (3 * size) - trunkHeight, o.z);
    endShape();

    // Fifth Triangle
    beginShape();
    vertex(o.x,              o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size), o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (3 * size) - trunkHeight, o.z);
    endShape();

    // Sixth Triangle
    beginShape();
    vertex(o.x - (1 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (4 * size) - trunkHeight, o.z);
    endShape();

    // Seventh Triangle
    beginShape();
    vertex(o.x - (2 * size), o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size), o.y - (5 * size) - trunkHeight, o.z);
    endShape();

    // Eigth Triangle
    beginShape();
    vertex(o.x,              o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size), o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (5 * size) - trunkHeight, o.z);
    endShape();

    // Ninth Triangle
    beginShape();
    vertex(o.x - (1 * size), o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (7 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (6 * size) - trunkHeight, o.z);
    endShape();
  }

  public void vegetationB2(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    // First Triangle
    beginShape();
    vertex(o.x - (2 * size), o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size), o.y - (1 * size) - trunkHeight, o.z);
    endShape();

    // Second Triangle
    beginShape();
    vertex(o.x,              o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size), o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (1 * size) - trunkHeight, o.z);
    endShape();

    // Third Triangle
    beginShape();
    vertex(o.x - (2 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size), o.y - (2 * size) - trunkHeight, o.z);
    endShape();

    // Fourth Triangle
    beginShape();
    vertex(o.x,              o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (2 * size) - trunkHeight, o.z);
    endShape();

    // Fifth Triangle
    beginShape();
    vertex(o.x - (2 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (7 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size), o.y - (4 * size) - trunkHeight, o.z);
    endShape();

    // Sixth Triangle
    beginShape();
    vertex(o.x,              o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (7 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (4 * size) - trunkHeight, o.z);
    endShape();
  }

  public void vegetationB3(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    // First Triangle
    beginShape();
    vertex(o.x - (1 * size), o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (1 * size) - trunkHeight, o.z);
    endShape();

    // Second Triangle
    beginShape();
    vertex(o.x - (2 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size), o.y - (2 * size) - trunkHeight, o.z);
    endShape();

    // Third Triangle
    beginShape();
    vertex(o.x,              o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (2 * size) - trunkHeight, o.z);
    endShape();

    // Fourth Triangle
    beginShape();
    vertex(o.x - (2 * size), o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size), o.y - (3 * size) - trunkHeight, o.z);
    endShape();

    // Fifth Triangle
    beginShape();
    vertex(o.x,              o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size), o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (3 * size) - trunkHeight, o.z);
    endShape();

    // Sixth Triangle
    beginShape();
    vertex(o.x - (1 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (4 * size) - trunkHeight, o.z);
    endShape();

    // Seventh Triangle
    beginShape();
    vertex(o.x - (2 * size), o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size), o.y - (5 * size) - trunkHeight, o.z);
    endShape();

    // Eigth Triangle
    beginShape();
    vertex(o.x,              o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size), o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (5 * size) - trunkHeight, o.z);
    endShape();

    // Sixth Triangle
    beginShape();
    vertex(o.x - (1 * size), o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (7 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (6 * size) - trunkHeight, o.z);
    endShape();
  }

  public void vegetationB4(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    // First Triangle
    beginShape();
    vertex(o.x - (1 * size), o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x             , o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (1 * size) - trunkHeight, o.z);
    endShape();

    // Second Triangle
    beginShape();
    vertex(o.x             , o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x             , o.y - (2 * size) - trunkHeight, o.z);
    endShape();

    // Third Triangle
    beginShape();
    vertex(o.x - (1 * size), o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x             , o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (3 * size) - trunkHeight, o.z);
    endShape();

    // Fourth Triangle
    beginShape();
    vertex(o.x - (2 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x             , o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size), o.y - (4 * size) - trunkHeight, o.z);
    endShape();

    // Fifth Triangle
    beginShape();
    vertex(o.x - (1 * size), o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x             , o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (5 * size) - trunkHeight, o.z);
    endShape();

    // Sixth Triangle
    beginShape();
    vertex(o.x             , o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (7 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size), o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x             , o.y - (6 * size) - trunkHeight, o.z);
    endShape();
  }

  public void vegetationB5(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    // First Triangle
    beginShape();
    vertex(o.x - (1 * size), o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x             , o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (1 * size) - trunkHeight, o.z);
    endShape();

    // Second Triangle
    beginShape();
    vertex(o.x - (1 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x             , o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (2 * size) - trunkHeight, o.z);
    endShape();

    // Third Triangle
    beginShape();
    vertex(o.x - (2 * size), o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x             , o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size), o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size), o.y - (3 * size) - trunkHeight, o.z);
    endShape();

    // Fourth Triangle
    beginShape();
    vertex(o.x - (2 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x             , o.y - (7 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size), o.y - (4 * size) - trunkHeight, o.z);
    endShape();
  }

  public void vegetationC1(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    // First Diamond
    beginShape();
    vertex(o.x,              o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (1 * size) - trunkHeight, o.z);
    endShape();

    // Second Diamond
    beginShape();
    vertex(o.x,              o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (2 * size) - trunkHeight, o.z);
    endShape();

    // Third Diamond
    beginShape();
    vertex(o.x,              o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (7 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (5 * size) - trunkHeight, o.z);
    endShape();
  }

  public void vegetationC2(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    // First Diamond
    beginShape();
    vertex(o.x,              o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (1 * size) - trunkHeight, o.z);
    endShape();

    // Second Diamond
    beginShape();
    vertex(o.x - (1 * size), o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x             , o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (3 * size) - trunkHeight, o.z);
    endShape();

    // Middle Trunk
    line(o.x, o.y - (3 * size) - trunkHeight, o.x, o.y - (5 * size) - trunkHeight);

    // Third Diamond
    beginShape();
    vertex(o.x + (1 * size), o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x             , o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (3 * size) - trunkHeight, o.z);
    endShape();

    // Fourth Diamond
    beginShape();
    vertex(o.x,              o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (7 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (5 * size) - trunkHeight, o.z);
    endShape();
  }

  public void vegetationC3(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    // First Diamond
    beginShape();
    vertex(o.x,              o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (1 * size) - trunkHeight, o.z);
    endShape();

    // Second Trunk
    line(
      o.x - (1 * size),
      o.y - (2 * size) - trunkHeight,
      o.x - (1 * size),
      o.y - (3 * size) - trunkHeight
    );

    // Third Trunk
    line(
      o.x + (1 * size),
      o.y - (2 * size) - trunkHeight,
      o.x + (1 * size),
      o.y - (3 * size) - trunkHeight
    );

    // Second Diamond
    beginShape();
    vertex(o.x - (1 * size), o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x             , o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (3 * size) - trunkHeight, o.z);
    endShape();

    // Third Diamond
    beginShape();
    vertex(o.x             , o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x             , o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x             , o.y - (3 * size) - trunkHeight, o.z);
    endShape();

    // Fourth Diamond
    beginShape();
    vertex(o.x + (1 * size), o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size), o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x             , o.y - (4 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (3 * size) - trunkHeight, o.z);
    endShape();

    // Fifth Diamond
    beginShape();
    vertex(o.x - (1 * size), o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size), o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (7 * size) - trunkHeight, o.z);
    vertex(o.x             , o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (5 * size) - trunkHeight, o.z);
    endShape();

    // Sixth Diamond
    beginShape();
    vertex(o.x + (1 * size), o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size), o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (7 * size) - trunkHeight, o.z);
    vertex(o.x             , o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (5 * size) - trunkHeight, o.z);
    endShape();
  }

  public void vegetationC4(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    // First Diamond
    beginShape();
    vertex(o.x,              o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (2 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (1 * size) - trunkHeight, o.z);
    endShape();

    // Second Diamond
    beginShape();
    vertex(o.x,              o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size), o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (7 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size), o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (3 * size) - trunkHeight, o.z);
    endShape();
  }

  public void vegetationC5(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    // First Diamond
    beginShape();
    vertex(o.x,              o.y - (1 * size) - trunkHeight, o.z);
    vertex(o.x - (2 * size), o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x + (2 * size), o.y - (3 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (1 * size) - trunkHeight, o.z);
    endShape();

    // Second Diamond
    beginShape();
    vertex(o.x,              o.y - (5 * size) - trunkHeight, o.z);
    vertex(o.x - (1 * size), o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (7 * size) - trunkHeight, o.z);
    vertex(o.x + (1 * size), o.y - (6 * size) - trunkHeight, o.z);
    vertex(o.x,              o.y - (5 * size) - trunkHeight, o.z);
    endShape();
  }

  public void vegetationD1(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    rectMode(CORNER);
    // First Rectangle
    rect(o.x - (1 * size), o.y - (2 * size) - trunkHeight, 1 * size, 1 * size);
    // Second Rectangle
    rect(o.x             , o.y - (3 * size) - trunkHeight, 1 * size, 1 * size);
    // Third Rectangle
    rect(o.x + (1 * size), o.y - (4 * size) - trunkHeight, 1 * size, 1 * size);
    // Fourth Rectangle
    rect(o.x             , o.y - (5 * size) - trunkHeight, 1 * size, 1 * size);
    // Fifth Rectangle
    rect(o.x - (1 * size), o.y - (6 * size) - trunkHeight, 1 * size, 1 * size);
    // Sixth Rectangle
    rect(o.x - (2 * size), o.y - (7 * size) - trunkHeight, 1 * size, 1 * size);
    rectMode(CORNER);
  }

  public void vegetationD2(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    rectMode(CORNER);
    // First Rectangle
    rect(o.x             , o.y - (2 * size) - trunkHeight, 1 * size, 1 * size);
    // Second Rectangle
    rect(o.x - (2 * size), o.y - (4 * size) - trunkHeight, 2 * size, 2 * size);
    // Third Rectangle
    rect(o.x             , o.y - (7 * size) - trunkHeight, 2 * size, 3 * size);
    rectMode(CORNER);
  }

  public void vegetationD3(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    // Second Trunk
    line(o.x, o.y - (2 * size) - trunkHeight, o.x, o.y - (3 * size) - trunkHeight);

    // Third Trunk
    line(o.x, o.y - (4 * size) - trunkHeight, o.x, o.y - (5 * size) - trunkHeight);

    rectMode(CORNER);
    // First Rectangle
    rect(o.x - (2 * size), o.y - (2 * size) - trunkHeight, 4 * size, 1 * size);
    // Second Rectangle
    rect(o.x - (1 * size), o.y - (4 * size) - trunkHeight, 2 * size, 1 * size);
    // Third Rectangle
    rect(o.x             , o.y - (6 * size) - trunkHeight, 1 * size, 1 * size);
    // Fourth Rectangle
    rect(o.x - (1 * size), o.y - (7 * size) - trunkHeight, 1 * size, 1 * size);
    rectMode(CORNER);
  }

  public void vegetationD4(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    // Second Trunk
    line(o.x - (1 * size), o.y - (2 * size) - trunkHeight, o.x - (1 * size), o.y - (3 * size) - trunkHeight);
    // Third Trunk
    line(o.x             , o.y - (3 * size) - trunkHeight, o.x             , o.y - (4 * size) - trunkHeight);
    // Fourth Trunk
    line(o.x + (1 * size), o.y - (3 * size) - trunkHeight, o.x + (1 * size), o.y - (4 * size) - trunkHeight);
    // Fifth Trunk
    line(o.x - (1 * size), o.y - (5 * size) - trunkHeight, o.x - (1 * size), o.y - (6 * size) - trunkHeight);
    // Sixth Trunk
    line(o.x + (1 * size), o.y - (5 * size) - trunkHeight, o.x + (1 * size), o.y - (6 * size) - trunkHeight);

    rectMode(CORNER);
    // First Rectangle
    rect(o.x - (1 * size), o.y - (2 * size) - trunkHeight, 1 * size, 1 * size);
    // Second Rectangle
    rect(o.x             , o.y - (3 * size) - trunkHeight, 1 * size, 1 * size);
    // Third Rectangle
    rect(o.x - (2 * size), o.y - (4 * size) - trunkHeight, 1 * size, 1 * size);
    // Fourth Rectangle
    rect(o.x - (1 * size), o.y - (5 * size) - trunkHeight, 1 * size, 1 * size);
    // Fifth Rectangle
    rect(o.x + (1 * size), o.y - (5 * size) - trunkHeight, 1 * size, 1 * size);
    // Six Rectangle
    rect(o.x - (2 * size), o.y - (7 * size) - trunkHeight, 1 * size, 1 * size);
    // Seventh Rectangle
    rect(o.x             , o.y - (7 * size) - trunkHeight, 1 * size, 1 * size);
    rectMode(CORNER);
  }

  public void vegetationD5(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    // Second Trunk
    line(o.x, o.y - (3 * size) - trunkHeight, o.x, o.y - (4 * size) - trunkHeight);

    rectMode(CORNER);
    // First Rectangle
    rect(o.x             , o.y - (2 * size) - trunkHeight, 2 * size, 1 * size);
    // Second Rectangle
    rect(o.x - (2 * size), o.y - (3 * size) - trunkHeight, 2 * size, 1 * size);
    // Third Rectangle
    rect(o.x             , o.y - (5 * size) - trunkHeight, 2 * size, 1 * size);
    // Fourth Rectangle
    rect(o.x - (2 * size), o.y - (6 * size) - trunkHeight, 2 * size, 1 * size);
    // Fifth Rectangle
    rect(o.x             , o.y - (7 * size) - trunkHeight, 1 * size, 1 * size);
    rectMode(CORNER);
  }

  public void vegetationE1(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - (6 * size) - trunkHeight);

    ellipseMode(CORNER);
    // First Semi-Circle
    arc(o.x             , o.y - (2 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    // Second Semi-Circle
    arc(o.x - (2 * size), o.y - (3 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    // Third Semi-Circle
    arc(o.x             , o.y - (4 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    // Fourth Semi-Circle
    arc(o.x - (2 * size), o.y - (5 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    // Fifth Semi-Circle
    arc(o.x             , o.y - (6 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    // Sixth Semi-Circle
    arc(o.x - (2 * size), o.y - (7 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    ellipseMode(RADIUS);
  }

  public void vegetationE2(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    ellipseMode(CORNER);
    // First Semi-Circle
    arc(o.x - (2 * size), o.y - (2 * size) - trunkHeight, 4 * size, 2 * size, PI, TWO_PI, CHORD);
    // Second Semi-Circle
    arc(o.x - (2 * size), o.y - (4 * size) - trunkHeight, 4 * size, 4 * size, PI, TWO_PI, CHORD);
    // Third Semi-Circle
    arc(o.x - (2 * size), o.y - (7 * size) - trunkHeight, 4 * size, 6 * size, PI, TWO_PI, CHORD);
    ellipseMode(RADIUS);
  }

  public void vegetationE3(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    // Second Trunk
    line(o.x - (1 * size), o.y - (1 * size) - trunkHeight, o.x - (1 * size), o.y - (2 * size) - trunkHeight);
    // Third Trunk
    line(o.x + (1 * size), o.y - (1 * size) - trunkHeight, o.x + (1 * size), o.y - (2 * size) - trunkHeight);
    // Fourth Trunk
    line(o.x             , o.y - (2 * size) - trunkHeight, o.x             , o.y - (3 * size) - trunkHeight);
    // Fifth Trunk
    line(o.x - (1 * size), o.y - (3 * size) - trunkHeight, o.x - (1 * size), o.y - (4 * size) - trunkHeight);
    // Sixth Trunk
    line(o.x + (1 * size), o.y - (3 * size) - trunkHeight, o.x + (1 * size), o.y - (4 * size) - trunkHeight);
    // Seventh Trunk
    line(o.x             , o.y - (4 * size) - trunkHeight, o.x             , o.y - (5 * size) - trunkHeight);
    // Eight Trunk
    line(o.x - (1 * size), o.y - (5 * size) - trunkHeight, o.x - (1 * size), o.y - (6 * size) - trunkHeight);
    // Ninth Trunk
    line(o.x + (1 * size), o.y - (5 * size) - trunkHeight, o.x + (1 * size), o.y - (6 * size) - trunkHeight);

    ellipseMode(CORNER);
    // First Semi-Circle
    arc(o.x - (1 * size), o.y - (2 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    // Second Semi-Circle
    arc(o.x - (2 * size), o.y - (3 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    // Third Semi-Circle
    arc(o.x             , o.y - (3 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    // Fourth Semi-Circle
    arc(o.x - (1 * size), o.y - (4 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    // Fifth Semi-Circle
    arc(o.x - (2 * size), o.y - (5 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    // Sixth Semi-Circle
    arc(o.x             , o.y - (5 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    // Seventh Semi-Circle
    arc(o.x - (1 * size), o.y - (6 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    // Eigth Semi-Circle
    arc(o.x - (2 * size), o.y - (7 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    // Ninth Semi-Circle
    arc(o.x             , o.y - (7 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    ellipseMode(RADIUS);
  }

  public void vegetationE4(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    ellipseMode(CORNER);
    // First Semi-Circle
    arc(o.x - (1 * size), o.y - (2 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    // Second Semi-Circle
    arc(o.x - (2 * size), o.y - (3 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    // Third Semi-Circle
    arc(o.x - (1 * size), o.y - (4 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    // Fourth Semi-Circle
    arc(o.x             , o.y - (5 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    // Fifth Semi-Circle
    arc(o.x - (1 * size), o.y - (6 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    // Sixth Semi-Circle
    arc(o.x - (2 * size), o.y - (7 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    ellipseMode(RADIUS);
  }

  public void vegetationE5(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    ellipseMode(CORNER);
    // First Semi-Circle
    arc(o.x - (2 * size), o.y - (2 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    // Second Semi-Circle
    arc(o.x             , o.y - (2 * size) - trunkHeight, 2 * size, 2 * size, PI, TWO_PI, CHORD);
    // Third Semi-Circle
    arc(o.x - (2 * size), o.y - (4 * size) - trunkHeight, 2 * size, 4 * size, PI, TWO_PI, CHORD);
    // Fourth Semi-Circle
    arc(o.x             , o.y - (4 * size) - trunkHeight, 2 * size, 4 * size, PI, TWO_PI, CHORD);
    // Fifth Semi-Circle
    arc(o.x - (2 * size), o.y - (7 * size) - trunkHeight, 2 * size, 6 * size, PI, TWO_PI, CHORD);
    // Sixth Semi-Circle
    arc(o.x             , o.y - (7 * size) - trunkHeight, 2 * size, 6 * size, PI, TWO_PI, CHORD);
    ellipseMode(RADIUS);
  }

  public void vegetationF1(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    ellipseMode(CORNER);
    // First Circle
    ellipse(o.x - (1 * size), o.y - (3 * size) - trunkHeight, 2 * size, 2 * size);
    // Second Circle
    ellipse(o.x - (2 * size), o.y - (7 * size) - trunkHeight, 4 * size, 4 * size);
    ellipseMode(RADIUS);
  }

  public void vegetationF2(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - (6 * size) - trunkHeight);

    ellipseMode(CORNER);
    // First Circle
    ellipse(o.x - (1 * size), o.y - (2 * size) - trunkHeight, 1 * size, 1 * size);
    // Second Circle
    ellipse(o.x - (2 * size), o.y - (3 * size) - trunkHeight, 1 * size, 1 * size);
    // Third Circle
    ellipse(o.x             , o.y - (3 * size) - trunkHeight, 1 * size, 1 * size);
    // Fourth Circle
    ellipse(o.x + (1 * size), o.y - (4 * size) - trunkHeight, 1 * size, 1 * size);
    // Fifth Circle
    ellipse(o.x - (1 * size), o.y - (5 * size) - trunkHeight, 1 * size, 1 * size);
    // Sixth Circle
    ellipse(o.x - (2 * size), o.y - (6 * size) - trunkHeight, 1 * size, 1 * size);
    // Seventh Circle
    ellipse(o.x             , o.y - (6 * size) - trunkHeight, 1 * size, 1 * size);
    // Eigth Circle
    ellipse(o.x + (1 * size), o.y - (7 * size) - trunkHeight, 1 * size, 1 * size);
    ellipseMode(RADIUS);
  }

  public void vegetationF3(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    ellipseMode(CORNER);
    // First Circle
    ellipse(o.x - (1 * (size / 2)), o.y - (2 * size) - trunkHeight, 1 * size, 1 * size);
    // Second Circle
    ellipse(o.x - (1 * size), o.y - (7 * size) - trunkHeight, 2 * size, 6 * size);
    ellipseMode(RADIUS);
  }

  public void vegetationF4(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - (5 * size) - trunkHeight);

    pushMatrix();
    translate(0, 0, -1);
    ellipseMode(CORNER);
    // First Circle
    ellipse(o.x - (2 * size), o.y - (3 * size) - trunkHeight, 2 * size, 2 * size);
    // Second Circle
    ellipse(o.x             , o.y - (4 * size) - trunkHeight, 2 * size, 2 * size);
    // Third Circle
    ellipse(o.x - (2 * size), o.y - (5 * size) - trunkHeight, 2 * size, 2 * size);
    // Fourth Circle
    ellipse(o.x             , o.y - (6 * size) - trunkHeight, 2 * size, 2 * size);
    // Fifth Circle
    ellipse(o.x - (2 * size), o.y - (7 * size) - trunkHeight, 2 * size, 2 * size);
    ellipseMode(RADIUS);
    popMatrix();

    // Second Trunk
    line(o.x, o.y - (1 * size) - trunkHeight, o.x - (1 * size), o.y - (2 * size) - trunkHeight);
    // Third Trunk
    line(o.x, o.y - (2 * size) - trunkHeight, o.x + (1 * size), o.y - (3 * size) - trunkHeight);
    // Fourth Trunk
    line(o.x, o.y - (3 * size) - trunkHeight, o.x - (1 * size), o.y - (4 * size) - trunkHeight);
    // Fifth Trunk
    line(o.x, o.y - (4 * size) - trunkHeight, o.x + (1 * size), o.y - (5 * size) - trunkHeight);
    // Sixth Trunk
    line(o.x, o.y - (5 * size) - trunkHeight, o.x - (1 * size), o.y - (6 * size) - trunkHeight);
  }

  public void vegetationF5(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    ellipseMode(CORNER);
    // First Circle
    ellipse(o.x - (1 * size), o.y - (3 * size) - trunkHeight, 2 * size, 2 * size);
    // Second Circle
    ellipse(o.x - (1 * size), o.y - (5 * size) - trunkHeight, 2 * size, 2 * size);
    // Third Circle
    ellipse(o.x - (1 * size), o.y - (7 * size) - trunkHeight, 2 * size, 2 * size);
    ellipseMode(RADIUS);
  }

  public void vegetationG1(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - (5 * size) - trunkHeight);

    pushMatrix();
    translate(0, 0, -1);
    ellipseMode(CORNER);
    // First Semi-Circle
    arc(o.x - (2 * size), o.y - (3 * size) - trunkHeight, 2 * size, 2 * size, PI - HALF_PI, TWO_PI - HALF_PI, CHORD);
    // Second Semi-Circle
    arc(o.x             , o.y - (4 * size) - trunkHeight, 2 * size, 2 * size, PI + HALF_PI, TWO_PI + HALF_PI, CHORD);
    // Third Semi-Circle
    arc(o.x - (2 * size), o.y - (5 * size) - trunkHeight, 2 * size, 2 * size, PI - HALF_PI, TWO_PI - HALF_PI, CHORD);
    // Fourth Semi-Circle
    arc(o.x             , o.y - (6 * size) - trunkHeight, 2 * size, 2 * size, PI + HALF_PI, TWO_PI + HALF_PI, CHORD);
    // Fifth Semi-Circle
    arc(o.x - (2 * size), o.y - (7 * size) - trunkHeight, 2 * size, 2 * size, PI - HALF_PI, TWO_PI - HALF_PI, CHORD);
    ellipseMode(RADIUS);
    popMatrix();

    // Second Trunk
    line(o.x, o.y - (1 * size) - trunkHeight, o.x - (1 * size), o.y - (2 * size) - trunkHeight);
    // Third Trunk
    line(o.x, o.y - (2 * size) - trunkHeight, o.x + (1 * size), o.y - (3 * size) - trunkHeight);
    // Fourth Trunk
    line(o.x, o.y - (3 * size) - trunkHeight, o.x - (1 * size), o.y - (4 * size) - trunkHeight);
    // Fifth Trunk
    line(o.x, o.y - (4 * size) - trunkHeight, o.x + (1 * size), o.y - (5 * size) - trunkHeight);
    // Sixth Trunk
    line(o.x, o.y - (5 * size) - trunkHeight, o.x - (1 * size), o.y - (6 * size) - trunkHeight);
  }

  public void vegetationG2(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    ellipseMode(CORNER);
    // First Semi-Circle
    arc(o.x - (1 * size), o.y - (3 * size) - trunkHeight, 2 * size, 2 * size, PI - HALF_PI, TWO_PI - HALF_PI, CHORD);
    // Second Semi-Circle
    arc(o.x - (2 * size), o.y - (4 * size) - trunkHeight, 2 * size, 2 * size, PI - HALF_PI, TWO_PI - HALF_PI, CHORD);
    // Third Semi-Circle
    arc(o.x - (1 * size), o.y - (4 * size) - trunkHeight, 2 * size, 2 * size, PI + HALF_PI, TWO_PI + HALF_PI, CHORD);
    // Fourth Semi-Circle
    arc(o.x             , o.y - (5 * size) - trunkHeight, 2 * size, 2 * size, PI + HALF_PI, TWO_PI + HALF_PI, CHORD);
    // Fifth Semi-Circle
    arc(o.x - (1 * size), o.y - (6 * size) - trunkHeight, 2 * size, 2 * size, PI - HALF_PI, TWO_PI - HALF_PI, CHORD);
    // Sixth Semi-Circle
    arc(o.x - (1 * size), o.y - (7 * size) - trunkHeight, 2 * size, 2 * size, PI + HALF_PI, TWO_PI + HALF_PI, CHORD);
    ellipseMode(RADIUS);
  }

  public void vegetationG3(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - size - trunkHeight);

    ellipseMode(CORNER);
    // First Semi-Circle
    arc(o.x - (1 * size), o.y - (2 * size) - trunkHeight, 2 * size, 1 * size, PI - HALF_PI, TWO_PI - HALF_PI, CHORD);
    // Second Semi-Circle
    arc(o.x             , o.y - (3 * size) - trunkHeight, 2 * size, 2 * size, PI + HALF_PI, TWO_PI + HALF_PI, CHORD);
    // Third Semi-Circle
    arc(o.x - (1 * size), o.y - (4 * size) - trunkHeight, 2 * size, 2 * size, PI - HALF_PI, TWO_PI - HALF_PI, CHORD);
    // Fourth Semi-Circle
    arc(o.x             , o.y - (6 * size) - trunkHeight, 2 * size, 3 * size, PI + HALF_PI, TWO_PI + HALF_PI, CHORD);
    // Fifth Semi-Circle
    arc(o.x - (1 * size), o.y - (7 * size) - trunkHeight, 2 * size, 3 * size, PI - HALF_PI, TWO_PI - HALF_PI, CHORD);
    ellipseMode(RADIUS);

    // Second Trunk
    line(o.x, o.y - (1 * size) - trunkHeight, o.x + (1 * size), o.y - (2 * size) - trunkHeight);
    // Third Trunk
    line(o.x, o.y - (3 * size) - trunkHeight, o.x + (1 * size), o.y - (4 * size) - trunkHeight);
  }

  public void vegetationG4(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - (6 * size) - (size/2) - trunkHeight);

    pushMatrix();
    translate(0, 0, -1);
    ellipseMode(CORNER);
    // First Semi-Circle
    arc(o.x - (1 * size), o.y - (7 * size) - trunkHeight, 4 * size, 6 * size, PI - HALF_PI, TWO_PI - HALF_PI, CHORD);
    ellipseMode(RADIUS);
    popMatrix();

    // Second Trunk
    line(o.x, o.y - (2 * size) - trunkHeight, o.x + (1 * size), o.y - (3 * size) - trunkHeight);
    // Third Trunk
    line(o.x, o.y - (3 * size) - trunkHeight, o.x - (1 * size), o.y - (4 * size) - trunkHeight);
    // Fourth Trunk
    line(o.x, o.y - (4 * size) - trunkHeight, o.x + (1 * size), o.y - (5 * size) - trunkHeight);
  }

  public void vegetationG5(float x, float y, float size, float trunkHeight, float uniqueness) {
    PVector o = new PVector(x, y, 0);

    // Trunk
    line(o.x, o.y, o.x, o.y - (6 * size) - trunkHeight);

    ellipseMode(CORNER);
    // First Semi-Circle
    arc(o.x - (1 * size), o.y - (2 * size) - trunkHeight, 2 * size, 1 * size, PI + HALF_PI, TWO_PI + HALF_PI, CHORD);
    // Second Semi-Circle
    arc(o.x - (1 * size), o.y - (3 * size) - trunkHeight, 2 * size, 1 * size, PI - HALF_PI, TWO_PI - HALF_PI, CHORD);
    // Third Semi-Circle
    arc(o.x             , o.y - (3 * size) - trunkHeight, 2 * size, 1 * size, PI + HALF_PI, TWO_PI + HALF_PI, CHORD);
    // Fourth Semi-Circle
    arc(o.x - (2 * size), o.y - (4 * size) - trunkHeight, 2 * size, 1 * size, PI - HALF_PI, TWO_PI - HALF_PI, CHORD);
    // Fifth Semi-Circle
    arc(o.x - (1 * size), o.y - (4 * size) - trunkHeight, 2 * size, 1 * size, PI + HALF_PI, TWO_PI + HALF_PI, CHORD);
    // Sixth Semi-Circle
    arc(o.x - (1 * size), o.y - (5 * size) - trunkHeight, 2 * size, 1 * size, PI - HALF_PI, TWO_PI - HALF_PI, CHORD);
    // Seventh Semi-Circle
    arc(o.x             , o.y - (5 * size) - trunkHeight, 2 * size, 1 * size, PI + HALF_PI, TWO_PI + HALF_PI, CHORD);
    // Eigth Semi-Circle
    arc(o.x - (2 * size), o.y - (6 * size) - trunkHeight, 2 * size, 1 * size, PI - HALF_PI, TWO_PI - HALF_PI, CHORD);
    // Ninth Semi-Circle
    arc(o.x - (1 * size), o.y - (6 * size) - trunkHeight, 2 * size, 1 * size, PI + HALF_PI, TWO_PI + HALF_PI, CHORD);
    // Tenth Semi-Circle
    arc(o.x - (1 * size), o.y - (7 * size) - trunkHeight, 2 * size, 1 * size, PI - HALF_PI, TWO_PI - HALF_PI, CHORD);
    // Eleventh Semi-Circle
    arc(o.x             , o.y - (7 * size) - trunkHeight, 2 * size, 1 * size, PI + HALF_PI, TWO_PI + HALF_PI, CHORD);
    ellipseMode(RADIUS);

    // Second Trunk
    line(o.x, o.y - (2 * size) - trunkHeight, o.x + (1 * size), o.y - (3 * size) - trunkHeight);
    // Third Trunk
    line(o.x, o.y - (3 * size) - trunkHeight, o.x - (1 * size), o.y - (4 * size) - trunkHeight);
    // Fourth Trunk
    line(o.x, o.y - (4 * size) - trunkHeight, o.x + (1 * size), o.y - (5 * size) - trunkHeight);
    // Fifth Trunk
    line(o.x, o.y - (5 * size) - trunkHeight, o.x - (1 * size), o.y - (6 * size) - trunkHeight);
    // Sixth Trunk
    line(o.x, o.y - (6 * size) - trunkHeight, o.x + (1 * size), o.y - (7 * size) - trunkHeight);
  }

  // TODO: Implement
  public void cloud(float x, float y, float cloudWidth, float cloudHeight) {
    // PVector o = new PVector(x, y, 0);
  }

  public void radialStarPolygon(
    float x, float y,
    int points,
    float outerRadius,
    float innerRadius,
    float rotationDeg
  ) {
    if (points < 3) points = 3;
    beginShape();
    float step = PI / points;
    float rot = radians(rotationDeg - 90);
    for (int i = 0; i < points * 2; i++) {
      float angle = rot + step * i;
      float r = (i % 2 == 0) ? outerRadius : innerRadius;
      vertex((x + cos(angle) * r) * SCALE_FACTOR, (y + sin(angle) * r) * SCALE_FACTOR);
    }
    endShape(CLOSE);
  }

  public void eightPointedStar(float x, float y, float size, float innerRatio, float rotationDeg) {
    float outerR = size / 2;
    float innerR = outerR * constrain(innerRatio, 0.1, 0.95);
    radialStarPolygon(x, y, 8, outerR, innerR, rotationDeg);
  }

  public void muqarnasDraw(OavpMuqarnasParams p) {
    muqarnasBuilder.draw(p);
  }

  public OavpMuqarnasParams muqarnasParams(
    float x, float y, float z,
    float width, float depth, float height,
    float lowerScale, float upperScale,
    float concavity, float convexity, float projection,
    int rings, int sides, String family, int drawMode,
    color visibleColor, color shadeColor
  ) {
    OavpMuqarnasParams p = new OavpMuqarnasParams();
    p.x = x; p.y = y; p.z = z;
    p.width = width; p.depth = depth; p.height = height;
    p.lowerScale = lowerScale;
    p.upperScale = upperScale;
    p.concavity = concavity;
    p.convexity = convexity;
    p.projection = projection;
    p.rings = rings;
    p.sides = sides;
    p.family = family;
    p.drawMode = drawMode;
    p.visibleColor = visibleColor;
    p.shadeColor = shadeColor;
    return p;
  }

  public void muqarnasCell(
    float x, float y, float z,
    float size, float height, float inset,
    color visibleColor, color shadeColor
  ) {
    OavpMuqarnasParams p = muqarnasBuilder.paramsFromLegacy(
      x, y, z, size, size, height, inset, 0, 0, "stepped", 0, visibleColor, shadeColor
    );
    p.rings = 2;
    muqarnasBuilder.draw(p);
  }

  public void vertexP(PVector p) {
    vertex(p.x * SCALE_FACTOR, p.y * SCALE_FACTOR, p.z * SCALE_FACTOR);
  }

  public float archProfileY(
    float px, float cx, float baseY,
    float halfW, float archHeight, float pointiness, float horseshoe
  ) {
    if (halfW < 0.001) return baseY;
    float u = constrain(abs(px - cx) / halfW, 0, 1);
    float p = 1.15 + pointiness * 2.8;
    float rise = archHeight * (1 - pow(1 - u, p));
    float shoe = horseshoe * archHeight * 0.32 * pow(sin(u * HALF_PI), 1.2);
    return baseY - rise - shoe;
  }

  public int archSampleCount(float span) {
    return constrain(int(span * 0.45), 20, 48);
  }

  public void muqarnasConcaveCell(
    float x, float y, float z,
    float size, float height, float inset, float curvature,
    int tierCount, int widthSegs,
    color visibleColor, color shadeColor
  ) {
    muqarnasFamilyCell(
      x, y, z, size, size, height, inset, curvature, 0, 0,
      max(3, tierCount), 4, "concave", 0, visibleColor, shadeColor
    );
  }

  public void muqarnasFamilyCell(
    float x, float y, float z,
    float width, float depth, float height, float inset, float concavity, float convexity, float projection,
    int rings, int sides, String family, int drawMode,
    color visibleColor, color shadeColor
  ) {
    OavpMuqarnasParams p = muqarnasBuilder.paramsFromLegacy(
      x, y, z, width, depth, height, inset, concavity, projection, family, drawMode, visibleColor, shadeColor
    );
    p.convexity = convexity;
    p.rings = constrain(rings, 2, 5);
    p.sides = constrain(sides, 3, 8);
    if (family.equals("hex")) {
      p.sides = 6;
      p.family = "hex";
    }
    muqarnasBuilder.draw(p);
  }

  public void muqarnasCorbel(
    float x, float y, float z,
    float size, float height, float projection, float curvature,
    color visibleColor, color shadeColor
  ) {
    muqarnasFamilyCell(
      x, y, z, size, size, height, 0.35, curvature, 0, projection,
      2, 4, "corbel", 0, visibleColor, shadeColor
    );
  }

  public void muqarnasVaultBay(
    float x, float y, float z,
    float cellSize, int cellCount, float height, float inset, float curvature,
    color visibleColor, color shadeColor
  ) {
    OavpMuqarnasParams p = muqarnasBuilder.paramsFromLegacy(
      x, y, z, cellSize, cellSize, height, inset, curvature, 0, "concave", 0, visibleColor, shadeColor
    );
    p.rings = 3;
    muqarnasBuilder.drawVaultBay(p, cellCount);
  }

  public void squinchCorner(
    float x, float y, float z,
    float size, float height, int steps,
    color visibleColor, color shadeColor
  ) {
    steps = constrain(steps, 2, 6);
    pushStyle();
    stroke(shadeColor);

    for (int i = 0; i < steps; i++) {
      float t0 = (float) i / steps;
      float t1 = (float) (i + 1) / steps;
      float y0 = y - height * t0;
      float y1 = y - height * t1;
      float s0 = size * (1 - t0 * 0.85);
      float s1 = size * (1 - t1 * 0.85);

      PVector c0 = new PVector(x, y0, z);
      PVector ax0 = new PVector(x + s0, y0, z);
      PVector az0 = new PVector(x, y0, z + s0);
      PVector c1 = new PVector(x, y1, z);
      PVector ax1 = new PVector(x + s1, y1, z);
      PVector az1 = new PVector(x, y1, z + s1);
      fill(visibleColor);
      beginShape();
      vertexP(c0); vertexP(ax0); vertexP(ax1); vertexP(c1);
      endShape(CLOSE);
      beginShape();
      vertexP(c0); vertexP(az0); vertexP(az1); vertexP(c1);
      endShape(CLOSE);

      fill(shadeColor);
      int filletSegs = 8;
      beginShape();
      vertexP(ax1);
      for (int fj = 0; fj <= filletSegs; fj++) {
        float t = (float) fj / filletSegs;
        float ang = t * HALF_PI;
        vertexP(new PVector(x + cos(ang) * s1, y1, z + sin(ang) * s1));
      }
      vertexP(c1);
      endShape(CLOSE);
    }

    float capSize = size * 0.12;
    float capY = y - height;
    int capSegs = 10;
    fill(shadeColor);
    beginShape();
    for (int ci = 0; ci <= capSegs; ci++) {
      float t = (float) ci / capSegs;
      float ang = t * HALF_PI;
      vertexP(new PVector(x + cos(ang) * capSize, capY, z + sin(ang) * capSize));
    }
    endShape(CLOSE);

    popStyle();
  }

  public void archBlock(
    float x, float y, float z,
    float span, float archHeight, float depth,
    float pointiness, float horseshoe,
    color visibleColor, color shadeColor
  ) {
    float halfW = span / 2;
    float halfD = depth / 2;
    pointiness = constrain(pointiness, 0, 1);
    horseshoe = constrain(horseshoe, 0, 1);
    int samples = archSampleCount(span);

    pushStyle();
    stroke(shadeColor);

    fill(visibleColor);
    beginShape();
    for (int i = 0; i <= samples; i++) {
      float px = x - halfW + (span * i) / samples;
      float py = archProfileY(px, x, y, halfW, archHeight, pointiness, horseshoe);
      vertexP(new PVector(px, py, z + halfD));
    }
    endShape(CLOSE);

    fill(shadeColor);
    beginShape();
    for (int i = 0; i <= samples; i++) {
      float px = x - halfW + (span * i) / samples;
      float py = archProfileY(px, x, y, halfW, archHeight, pointiness, horseshoe);
      vertexP(new PVector(px, py, z - halfD));
    }
    endShape(CLOSE);

    fill(visibleColor);
    for (int i = 0; i < samples; i++) {
      float px0 = x - halfW + (span * i) / samples;
      float px1 = x - halfW + (span * (i + 1)) / samples;
      float py0 = archProfileY(px0, x, y, halfW, archHeight, pointiness, horseshoe);
      float py1 = archProfileY(px1, x, y, halfW, archHeight, pointiness, horseshoe);
      beginShape();
      vertexP(new PVector(px0, py0, z + halfD));
      vertexP(new PVector(px1, py1, z + halfD));
      vertexP(new PVector(px1, py1, z - halfD));
      vertexP(new PVector(px0, py0, z - halfD));
      endShape(CLOSE);
    }

    fill(shadeColor);
    beginShape();
    vertexP(new PVector(x - halfW, y, z + halfD));
    vertexP(new PVector(x - halfW, y, z - halfD));
    vertexP(new PVector(x + halfW, y, z - halfD));
    vertexP(new PVector(x + halfW, y, z + halfD));
    endShape(CLOSE);

    popStyle();
  }

  public void pointedArchBlock(
    float x, float y, float z,
    float span, float archHeight, float depth,
    float pointiness,
    color visibleColor, color shadeColor
  ) {
    archBlock(x, y, z, span, archHeight, depth, pointiness, 0, visibleColor, shadeColor);
  }

  public void horseshoeArchBlock(
    float x, float y, float z,
    float span, float archHeight, float depth,
    float horseshoe,
    color visibleColor, color shadeColor
  ) {
    horseshoe = constrain(horseshoe, 0, 1);
    float pointiness = 0.25 + horseshoe * 0.35;
    archBlock(x, y, z, span, archHeight, depth, pointiness, horseshoe, visibleColor, shadeColor);
  }

  public void domeDrumBlock(
    float x, float y, float z,
    float width, float height, float depth,
    float taper,
    color visibleColor, color shadeColor
  ) {
    float halfW = width / 2;
    float halfD = depth / 2;
    taper = constrain(taper, 0, 0.45);
    float topW = halfW * (1 - taper);
    float topD = halfD * (1 - taper);
    float midY = y - height * 0.55;
    float topY = y - height;

    PVector b0 = new PVector(x - halfW, y, z - halfD);
    PVector b1 = new PVector(x + halfW, y, z - halfD);
    PVector b2 = new PVector(x + halfW, y, z + halfD);
    PVector b3 = new PVector(x - halfW, y, z + halfD);

    PVector m0 = new PVector(x - halfW * (1 - taper * 0.35), midY, z - halfD * (1 - taper * 0.35));
    PVector m1 = new PVector(x + halfW * (1 - taper * 0.35), midY, z - halfD * (1 - taper * 0.35));
    PVector m2 = new PVector(x + halfW * (1 - taper * 0.35), midY, z + halfD * (1 - taper * 0.35));
    PVector m3 = new PVector(x - halfW * (1 - taper * 0.35), midY, z + halfD * (1 - taper * 0.35));

    PVector t0 = new PVector(x - topW, topY, z - topD);
    PVector t1 = new PVector(x + topW, topY, z - topD);
    PVector t2 = new PVector(x + topW, topY, z + topD);
    PVector t3 = new PVector(x - topW, topY, z + topD);

    pushStyle();
    stroke(shadeColor);

    fill(visibleColor);
    beginShape(); vertexP(b3); vertexP(b2); vertexP(m2); vertexP(m3); endShape(CLOSE);
    fill(shadeColor);
    beginShape(); vertexP(b0); vertexP(b1); vertexP(m1); vertexP(m0); endShape(CLOSE);
    fill(visibleColor);
    beginShape(); vertexP(b0); vertexP(b3); vertexP(m3); vertexP(m0); endShape(CLOSE);
    fill(shadeColor);
    beginShape(); vertexP(b1); vertexP(b2); vertexP(m2); vertexP(m1); endShape(CLOSE);

    fill(visibleColor);
    beginShape(); vertexP(m3); vertexP(m2); vertexP(t2); vertexP(t3); endShape(CLOSE);
    fill(shadeColor);
    beginShape(); vertexP(m0); vertexP(m1); vertexP(t1); vertexP(t0); endShape(CLOSE);
    fill(visibleColor);
    beginShape(); vertexP(m0); vertexP(m3); vertexP(t3); vertexP(t0); endShape(CLOSE);
    fill(shadeColor);
    beginShape(); vertexP(m1); vertexP(m2); vertexP(t2); vertexP(t1); endShape(CLOSE);

    fill(visibleColor);
    beginShape(); vertexP(t0); vertexP(t1); vertexP(t2); vertexP(t3); endShape(CLOSE);
    fill(shadeColor);
    beginShape(); vertexP(b0); vertexP(b1); vertexP(b2); vertexP(b3); endShape(CLOSE);

    popStyle();
  }

  public void minaretTierBlock(
    float x, float y, float z,
    float baseWidth, float topWidth, float height, float depth,
    color visibleColor, color shadeColor
  ) {
    float baseHalf = baseWidth / 2;
    float topHalf = topWidth / 2;
    float halfD = depth / 2;
    float lipY = y - height * 0.88;
    float topY = y - height;

    PVector b0 = new PVector(x - baseHalf, y, z - halfD);
    PVector b1 = new PVector(x + baseHalf, y, z - halfD);
    PVector b2 = new PVector(x + baseHalf, y, z + halfD);
    PVector b3 = new PVector(x - baseHalf, y, z + halfD);

    float lipHalf = topHalf * 1.14;
    PVector l0 = new PVector(x - lipHalf, lipY, z - halfD * 1.06);
    PVector l1 = new PVector(x + lipHalf, lipY, z - halfD * 1.06);
    PVector l2 = new PVector(x + lipHalf, lipY, z + halfD * 1.06);
    PVector l3 = new PVector(x - lipHalf, lipY, z + halfD * 1.06);

    PVector t0 = new PVector(x - topHalf, topY, z - halfD);
    PVector t1 = new PVector(x + topHalf, topY, z - halfD);
    PVector t2 = new PVector(x + topHalf, topY, z + halfD);
    PVector t3 = new PVector(x - topHalf, topY, z + halfD);

    pushStyle();
    stroke(shadeColor);
    fill(visibleColor);
    beginShape(); vertexP(b3); vertexP(b2); vertexP(l2); vertexP(l3); endShape(CLOSE);
    fill(shadeColor);
    beginShape(); vertexP(b0); vertexP(b1); vertexP(l1); vertexP(l0); endShape(CLOSE);
    fill(visibleColor);
    beginShape(); vertexP(b0); vertexP(b3); vertexP(l3); vertexP(l0); endShape(CLOSE);
    fill(shadeColor);
    beginShape(); vertexP(b1); vertexP(b2); vertexP(l2); vertexP(l1); endShape(CLOSE);

    fill(visibleColor);
    beginShape(); vertexP(l0); vertexP(l1); vertexP(t1); vertexP(t0); endShape(CLOSE);
    fill(shadeColor);
    beginShape(); vertexP(l3); vertexP(l2); vertexP(t2); vertexP(t3); endShape(CLOSE);
    fill(visibleColor);
    beginShape(); vertexP(l0); vertexP(l3); vertexP(t3); vertexP(t0); endShape(CLOSE);
    fill(shadeColor);
    beginShape(); vertexP(l1); vertexP(l2); vertexP(t2); vertexP(t1); endShape(CLOSE);

    fill(visibleColor);
    beginShape(); vertexP(t0); vertexP(t1); vertexP(t2); vertexP(t3); endShape(CLOSE);

    popStyle();
  }

  public void mihrabNicheBlock(
    float x, float y, float z,
    float width, float height, float depth, float archFactor, float curvature,
    color visibleColor, color shadeColor
  ) {
    float halfW = width / 2;
    float halfD = depth / 2;
    float shellInset = width * 0.22;

    float baseY = y - height * 0.15;
    float archH = height * 0.62;
    float archW = width * 0.72;
    float archDepth = depth * 0.35;
    float nicheHalfW = archW / 2;

    flatbox2(x, baseY, z, width, height * 0.3, depth, visibleColor, shadeColor);
    archBlock(x, baseY, z, archW, archH, archDepth, archFactor, 0, shadeColor, visibleColor);

    muqarnasFamilyCell(
      x, y - height * 0.42, z + halfD * 0.12,
      width * 0.52, depth * 0.45, height * 0.38, 0.38, curvature, 0, 0,
      3, 4, "niche", 0, visibleColor, shadeColor
    );

    int nicheSamples = archSampleCount(archW);
    pushStyle();
    stroke(shadeColor);
    fill(shadeColor);
    beginShape();
    vertexP(new PVector(x - halfW, y, z - halfD));
    for (int i = 0; i <= nicheSamples; i++) {
      float px = x - nicheHalfW + (archW * i) / nicheSamples;
      float py = archProfileY(px, x, baseY, nicheHalfW, archH * 0.92, archFactor, 0);
      vertexP(new PVector(px, py, z - halfD + shellInset));
    }
    vertexP(new PVector(x + halfW, y, z - halfD));
    endShape(CLOSE);
    popStyle();
  }

  public void arabesqueTile(float x, float y, float size, float complexity, float rotationDeg) {
    float hs = size / 2;
    float k = map(constrain(complexity, 0, 500), 0, 500, 0.25, 0.85);
    pushMatrix();
    translate(x * SCALE_FACTOR, y * SCALE_FACTOR);
    rotate(radians(rotationDeg));

    rectMode(CENTER);
    noFill();
    rect(0, 0, size * SCALE_FACTOR, size * SCALE_FACTOR);

    for (int i = 0; i < 4; i++) {
      pushMatrix();
      rotate(HALF_PI * i);
      float cx = hs * k * SCALE_FACTOR;
      float cy = 0;
      float r = hs * k * SCALE_FACTOR;
      arc(cx, cy, r * 2, r * 2, PI * 0.5, PI * 1.5);
      popMatrix();
    }

    float inner = hs * (1 - k * 0.5);
    beginShape();
    float outerR = inner;
    float innerR = inner * k;
    float step = PI / 8;
    for (int i = 0; i < 16; i++) {
      float angle = -HALF_PI + step * i;
      float r = (i % 2 == 0) ? outerR : innerR;
      vertex(cos(angle) * r * SCALE_FACTOR, sin(angle) * r * SCALE_FACTOR);
    }
    endShape(CLOSE);

    popMatrix();
    rectMode(CORNER);
  }

  public void girihBowtie(float x, float y, float size, float rotationDeg) {
    float w = size / 2;
    float h = size / 4;
    pushMatrix();
    translate(x * SCALE_FACTOR, y * SCALE_FACTOR);
    rotate(radians(rotationDeg));
    beginShape();
    vertex(0, -h * SCALE_FACTOR);
    vertex(w * SCALE_FACTOR, 0);
    vertex(0, h * SCALE_FACTOR);
    vertex(-w * SCALE_FACTOR, 0);
    endShape(CLOSE);
    popMatrix();
  }

  public void girihPentagon(float x, float y, float size, float rotationDeg) {
    pushMatrix();
    translate(x * SCALE_FACTOR, y * SCALE_FACTOR);
    rotate(radians(rotationDeg));
    float r = size / 2;
    beginShape();
    for (int i = 0; i < 5; i++) {
      float angle = -HALF_PI + TWO_PI * i / 5;
      vertex(cos(angle) * r * SCALE_FACTOR, sin(angle) * r * SCALE_FACTOR);
    }
    endShape(CLOSE);
    popMatrix();
  }

  public void girihHexagon(float x, float y, float size, float rotationDeg) {
    pushMatrix();
    translate(x * SCALE_FACTOR, y * SCALE_FACTOR);
    rotate(radians(rotationDeg));
    float r = size / 2;
    beginShape();
    for (int i = 0; i < 6; i++) {
      float angle = -HALF_PI + TWO_PI * i / 6;
      vertex(cos(angle) * r * SCALE_FACTOR, sin(angle) * r * SCALE_FACTOR);
    }
    endShape(CLOSE);
    popMatrix();
  }

  public void girihDecagon(float x, float y, float size, float rotationDeg) {
    pushMatrix();
    translate(x * SCALE_FACTOR, y * SCALE_FACTOR);
    rotate(radians(rotationDeg));
    float r = size / 2;
    beginShape();
    for (int i = 0; i < 10; i++) {
      float angle = -HALF_PI + TWO_PI * i / 10;
      vertex(cos(angle) * r * SCALE_FACTOR, sin(angle) * r * SCALE_FACTOR);
    }
    endShape(CLOSE);
    popMatrix();
  }

  public void girihRhombus(float x, float y, float size, float rotationDeg, float elongation) {
    float w = size / 2;
    float h = w * map(constrain(elongation, 0, 500), 0, 500, 0.5, 1.8);
    pushMatrix();
    translate(x * SCALE_FACTOR, y * SCALE_FACTOR);
    rotate(radians(rotationDeg));
    beginShape();
    vertex(0, -h * SCALE_FACTOR);
    vertex(w * SCALE_FACTOR, 0);
    vertex(0, h * SCALE_FACTOR);
    vertex(-w * SCALE_FACTOR, 0);
    endShape(CLOSE);
    popMatrix();
  }

  public int radialStarPointCount(float selector) {
    int[] options = { 6, 8, 10, 12, 16, 20 };
    int idx = constrain(int(map(selector, 0, 500, 0, options.length - 0.001)), 0, options.length - 1);
    return options[idx];
  }

  public void islamicTessellation(
    float originX, float originY,
    float unitSize, int cols, int rows,
    float gap, int patternType,
    float innerRatio, float rotationDeg
  ) {
    float pitch = unitSize + gap;
    float totalW = cols * pitch - gap;
    float totalH = rows * pitch - gap;
    float startX = originX - totalW / 2 + unitSize / 2;
    float startY = originY - totalH / 2 + unitSize / 2;

    for (int row = 0; row < rows; row++) {
      for (int col = 0; col < cols; col++) {
        float cx = startX + col * pitch;
        float cy = startY + row * pitch;
        if (patternType == 0) {
          eightPointedStar(cx, cy, unitSize, innerRatio, rotationDeg);
        } else if (patternType == 1) {
          arabesqueTile(cx, cy, unitSize, innerRatio * 500, rotationDeg);
        } else if (patternType == 2) {
          girihBowtie(cx, cy, unitSize, rotationDeg);
        } else if (patternType == 3) {
          int pts = radialStarPointCount(innerRatio * 500);
          float outerR = unitSize / 2;
          float innerR = outerR * 0.45;
          radialStarPolygon(cx, cy, pts, outerR, innerR, rotationDeg);
        } else if (patternType == 4) {
          girihHexagon(cx, cy, unitSize, rotationDeg);
        } else {
          girihDecagon(cx, cy, unitSize, rotationDeg);
        }
      }
    }
  }
}
