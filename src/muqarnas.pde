/**
 * Parametric muqarnas cells: tiered footprints lofted with family-specific deformations.
 */
public class OavpMuqarnasParams {
  public float x, y, z;
  public float width = 100;
  public float depth = 100;
  public float height = 80;
  public float lowerScale = 1;
  public float upperScale = 0.55;
  public float concavity = 0;
  public float convexity = 0;
  public float projection = 0;
  public int rings = 3;
  public int sides = 4;
  public float rotationDeg = 0;
  public float upperRotationDeg = 0;
  public String family = "stepped";
  public int drawMode = 0;
  public color visibleColor;
  public color shadeColor;
}

public class OavpMuqarnasBuilder {

  public void draw(OavpMuqarnasParams p) {
    p.rings = constrain(p.rings, 2, 5);
    p.sides = constrain(p.sides, 3, 8);
    p.lowerScale = constrain(p.lowerScale, 0.35, 1.2);
    p.upperScale = constrain(p.upperScale, 0.1, 1);

    PVector[][] ringVerts = buildRings(p);
    if (p.drawMode == 1) {
      drawWireframe(p, ringVerts);
    } else if (p.drawMode == 2) {
      drawSolid(p, ringVerts);
      drawWireframe(p, ringVerts);
    } else {
      drawSolid(p, ringVerts);
    }
  }

  public float ringHeightT(OavpMuqarnasParams p, int ringIndex) {
    if (p.family.equals("stepped") || p.family.equals("hex")) {
      int n = p.rings - 1;
      return (float) ringIndex / max(1, n);
    }
    return (float) ringIndex / (p.rings - 1);
  }

  public float footprintScale(OavpMuqarnasParams p, float t) {
    if (p.family.equals("stepped") || p.family.equals("hex")) {
      int tiers = p.rings - 1;
      int tier = constrain(int(floor(t * tiers + 0.0001)), 0, tiers);
      return lerp(p.lowerScale, p.upperScale, (float) tier / max(1, tiers));
    }
    float ease = t * t * (3 - 2 * t);
    return lerp(p.lowerScale, p.upperScale, ease);
  }

  public PVector[][] buildRings(OavpMuqarnasParams p) {
    PVector[][] rings = new PVector[p.rings][];
    for (int r = 0; r < p.rings; r++) {
      float t = ringHeightT(p, r);
      rings[r] = ringVertices(p, t);
    }
    return rings;
  }

  public PVector[] ringVertices(OavpMuqarnasParams p, float t) {
    float y = p.y - p.height * t;
    float scale = footprintScale(p, t);
    float rot = p.rotationDeg;
    if (p.family.equals("transitional")) {
      float twist = map(t, 0, 1, 0, 45);
      rot += twist;
    } else if (p.upperRotationDeg != 0 && t > 0.5) {
      rot += p.upperRotationDeg * map(t, 0.5, 1, 0, 1);
    }

    float hw = p.width * 0.5 * scale;
    float hd = p.depth * 0.5 * scale;
    PVector[] verts = new PVector[p.sides];

    if (p.sides == 4) {
      verts[0] = new PVector(p.x - hw, y, p.z + hd);
      verts[1] = new PVector(p.x + hw, y, p.z + hd);
      verts[2] = new PVector(p.x + hw, y, p.z - hd);
      verts[3] = new PVector(p.x - hw, y, p.z - hd);
      if (abs(rot) > 0.01) {
        for (int i = 0; i < 4; i++) {
          verts[i] = rotateYAround(verts[i], p.x, p.z, rot);
        }
      }
    } else {
      float rotRad = radians(rot);
      for (int i = 0; i < p.sides; i++) {
        float ang = rotRad + TWO_PI * i / p.sides - HALF_PI;
        verts[i] = new PVector(p.x + cos(ang) * hw, y, p.z + sin(ang) * hd);
      }
    }

    applyFamilyDeform(verts, t, p, scale);
    return verts;
  }

  public PVector rotateYAround(PVector v, float cx, float cz, float degrees) {
    float rad = radians(degrees);
    float dx = v.x - cx;
    float dz = v.z - cz;
    float nx = cos(rad) * dx - sin(rad) * dz;
    float nz = sin(rad) * dx + cos(rad) * dz;
    return new PVector(cx + nx, v.y, cz + nz);
  }

  public float profileEnvelope(float t) {
    return sin(PI * t);
  }

  public void applyFamilyDeform(PVector[] verts, float t, OavpMuqarnasParams p, float scale) {
    float env = profileEnvelope(t);
    if (env < 0.0001) return;

    if (p.family.equals("concave")) {
      float pull = p.concavity * 0.32 * env;
      for (PVector v : verts) {
        v.x = lerp(v.x, p.x, pull);
        v.z = lerp(v.z, p.z, pull);
      }
    }

    if (p.family.equals("niche")) {
      float recess = p.concavity * env;
      float keepZ = p.z - p.depth * 0.5 * scale;
      for (PVector v : verts) {
        if (v.z > p.z) {
          v.z = lerp(v.z, lerp(p.z, keepZ, 0.35), recess * 0.7);
        }
        v.x = lerp(v.x, p.x, recess * 0.18);
      }
    }

    if (p.family.equals("convex")) {
      float bulge = p.convexity * 0.22 * env;
      for (PVector v : verts) {
        float dx = v.x - p.x;
        float dz = v.z - p.z;
        float d = max(sqrt(dx * dx + dz * dz), 0.001);
        v.x += (dx / d) * bulge * p.width * 0.5;
        v.z += (dz / d) * bulge * p.depth * 0.5;
      }
    }

    if (p.family.equals("projecting") || p.family.equals("corbel")) {
      float proj = p.projection * p.depth * 0.5 * env;
      for (PVector v : verts) {
        if (v.z >= p.z) {
          v.z += proj;
        }
      }
    }
  }

  public color faceColorForSide(int sideIndex, int sides, OavpMuqarnasParams p) {
    if (sides == 4) {
      if (sideIndex == 0 || sideIndex == 3) return p.visibleColor;
      return p.shadeColor;
    }
    return (sideIndex % 2 == 0) ? p.visibleColor : p.shadeColor;
  }

  public void drawSolid(OavpMuqarnasParams p, PVector[][] rings) {
    int sides = p.sides;
    int last = rings.length - 1;

    pushStyle();
    stroke(p.shadeColor);

    for (int i = 0; i < sides; i++) {
      int j = (i + 1) % sides;
      fill(faceColorForSide(i, sides, p));
      for (int r = 0; r < last; r++) {
        beginShape();
        vertexS(rings[r][i]);
        vertexS(rings[r][j]);
        vertexS(rings[r + 1][j]);
        vertexS(rings[r + 1][i]);
        endShape(CLOSE);
      }
    }

    fill(p.shadeColor);
    beginShape();
    for (PVector v : rings[0]) vertexS(v);
    endShape(CLOSE);

    fill(p.visibleColor);
    beginShape();
    for (PVector v : rings[last]) vertexS(v);
    endShape(CLOSE);

    if ((p.family.equals("stepped") || p.family.equals("hex")) && p.upperScale < 0.55) {
      float capY = rings[last][0].y;
      float cap = p.width * p.upperScale * 0.22;
      fill(p.shadeColor);
      beginShape();
      vertexS(new PVector(p.x, capY, p.z + cap));
      vertexS(new PVector(p.x + cap, capY, p.z));
      vertexS(new PVector(p.x, capY, p.z - cap));
      vertexS(new PVector(p.x - cap, capY, p.z));
      endShape(CLOSE);
    }

    popStyle();
  }

  public void drawWireframe(OavpMuqarnasParams p, PVector[][] rings) {
    int sides = rings[0].length;
    int last = rings.length - 1;

    pushStyle();
    noFill();
    stroke(p.visibleColor);

    for (PVector[] ring : rings) {
      for (int i = 0; i < sides; i++) {
        lineS(ring[i], ring[(i + 1) % sides]);
      }
    }

    for (int i = 0; i < sides; i++) {
      for (int r = 0; r < last; r++) {
        lineS(rings[r][i], rings[r + 1][i]);
      }
    }

    stroke(p.shadeColor);
    for (int i = 0; i < sides; i++) {
      lineS(rings[0][i], rings[last][i]);
    }

    popStyle();
  }

  public void drawVaultBay(OavpMuqarnasParams template, int cellCount) {
    cellCount = max(1, cellCount);
    float pitch = template.width;
    float startX = template.x - (cellCount - 1) * pitch * 0.5;

    for (int i = 0; i < cellCount; i++) {
      OavpMuqarnasParams cell = copyParams(template);
      cell.x = startX + i * pitch;
      draw(cell);
    }
  }

  public void drawCluster2x2(OavpMuqarnasParams template, float gap) {
    float pitch = template.width + gap;
    float pitchZ = template.depth + gap;
    OavpMuqarnasParams a = copyParams(template);
    a.x = template.x - pitch * 0.5;
    a.z = template.z - pitchZ * 0.5;
    draw(a);
    OavpMuqarnasParams b = copyParams(template);
    b.x = template.x + pitch * 0.5;
    b.z = template.z - pitchZ * 0.5;
    draw(b);
    OavpMuqarnasParams c = copyParams(template);
    c.x = template.x - pitch * 0.5;
    c.z = template.z + pitchZ * 0.5;
    draw(c);
    OavpMuqarnasParams d = copyParams(template);
    d.x = template.x + pitch * 0.5;
    d.z = template.z + pitchZ * 0.5;
    draw(d);
  }

  public OavpMuqarnasParams copyParams(OavpMuqarnasParams p) {
    OavpMuqarnasParams c = new OavpMuqarnasParams();
    c.x = p.x; c.y = p.y; c.z = p.z;
    c.width = p.width; c.depth = p.depth; c.height = p.height;
    c.lowerScale = p.lowerScale; c.upperScale = p.upperScale;
    c.concavity = p.concavity; c.convexity = p.convexity; c.projection = p.projection;
    c.rings = p.rings; c.sides = p.sides;
    c.rotationDeg = p.rotationDeg; c.upperRotationDeg = p.upperRotationDeg;
    c.family = p.family; c.drawMode = p.drawMode;
    c.visibleColor = p.visibleColor; c.shadeColor = p.shadeColor;
    return c;
  }

  public void vertexS(PVector v) {
    vertex(v.x * SCALE_FACTOR, v.y * SCALE_FACTOR, v.z * SCALE_FACTOR);
  }

  public void lineS(PVector a, PVector b) {
    line(
      a.x * SCALE_FACTOR, a.y * SCALE_FACTOR, a.z * SCALE_FACTOR,
      b.x * SCALE_FACTOR, b.y * SCALE_FACTOR, b.z * SCALE_FACTOR
    );
  }

  public OavpMuqarnasParams paramsFromLegacy(
    float x, float y, float z,
    float width, float depth, float height, float inset,
    float concavity, float projection,
    String family, int drawMode,
    color visible, color shade
  ) {
    OavpMuqarnasParams p = new OavpMuqarnasParams();
    p.x = x; p.y = y; p.z = z;
    p.width = width;
    p.depth = depth > 0 ? depth : width;
    p.height = height;
    p.lowerScale = 1;
    p.upperScale = 1 - constrain(inset, 0, 0.85);
    p.concavity = constrain(concavity, 0, 1);
    p.convexity = 0;
    p.projection = constrain(projection, 0, 1);
    p.family = family;
    p.drawMode = drawMode;
    p.visibleColor = visible;
    p.shadeColor = shade;
    if (family.equals("stepped") || family.equals("hex")) {
      p.rings = 3;
    } else if (family.equals("corbel") || family.equals("projecting")) {
      p.rings = 2;
    } else {
      p.rings = 3;
    }
    return p;
  }
}