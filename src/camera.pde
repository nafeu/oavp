public class OavpCamera {
  private PVector eye;
  private PVector center;
  private PVector up;

  private PVector eyeMovement = new PVector(0, 0, 0);
  private PVector centerMovement = new PVector(0, 0, 0);
  private PVector upMovement = new PVector(0, 0, 0);

  private Ani aniEyeX;
  private Ani aniEyeY;
  private Ani aniEyeZ;
  private Ani aniEyeMovementX;
  private Ani aniEyeMovementY;
  private Ani aniEyeMovementZ;

  private Ani aniCenterX;
  private Ani aniCenterY;
  private Ani aniCenterZ;
  private Ani aniCenterMovementX;
  private Ani aniCenterMovementY;
  private Ani aniCenterMovementZ;

  private Ani aniUpX;
  private Ani aniUpY;
  private Ani aniUpZ;
  private Ani aniUpMovementX;
  private Ani aniUpMovementY;
  private Ani aniUpMovementZ;

  private float duration = 1;
  private Easing easing = Ani.QUAD_IN_OUT;

  OavpCamera() {
    eye = new PVector();
    center = new PVector();
    up = new PVector();

    eye.x = oavp.w/2.0;
    eye.y = oavp.h/2.0;
    eye.z = (oavp.h/2.0) / tan(PI*30.0 / 180.0);
    center.x = oavp.w/2.0;
    center.y = oavp.h/2.0;
    center.z = 0;
    up.x = 0;
    up.y = 1;
    up.z = 0;
  }

  OavpCamera(float viewWidth, float viewHeight) {
    eye = new PVector();
    center = new PVector();
    up = new PVector();

    eye.x = viewWidth/2.0;
    eye.y = viewHeight/2.0;
    eye.z = (viewHeight/2.0) / tan(PI*30.0 / 180.0);
    center.x = viewWidth/2.0;
    center.y = viewHeight/2.0;
    center.z = 0;
    up.x = 0;
    up.y = 1;
    up.z = 0;
  }

  public void view() {
    camera(eye.x + eyeMovement.x,
           eye.y + eyeMovement.y,
           eye.z + eyeMovement.z,
           center.x + centerMovement.x,
           center.y + centerMovement.y,
           center.z + centerMovement.z,
           up.x + upMovement.x,
           up.y + upMovement.y,
           up.z + upMovement.z);
  }

  public OavpCamera duration(float duration) {
    this.duration = duration;
    return this;
  }

  public OavpCamera easing(Easing easing) {
    this.easing = easing;
    return this;
  }

  public void updateEye(float x, float y, float z) {
    eyeMovement.set(x, y, z);
  }

  public void updateCenter(float x, float y, float z) {
    centerMovement.set(x, y, z);
  }

  public void updateUp(float x, float y, float z) {
    upMovement.set(x, y, z);
  }

  public void rotateAroundY(float angle, float distance) {
    float h = distance / tan(PI*30.0 / 180.0);
    eye.x = center.x + cos(radians(angle)) * h;
    eye.z = center.z + sin(radians(angle)) * h;
  }

  public void rotateAroundX(float angle, float distance) {
    float h = distance / tan(PI*30.0 / 180.0);
    eye.z = center.z + cos(radians(angle)) * h;
    eye.y = center.y + sin(radians(angle)) * h;
    up.z = -sin(radians(angle));
    up.y = cos(radians(angle));
  }

  public void rotateAroundZ(float angle) {
    up.x = sin(radians(angle));
    up.y = cos(radians(angle));
  }

  public void distance(float distance) {
    eye.z = center.z + distance;
  }

  public void moveBackward(float distance) {
    aniEyeMovementZ = OavpAni.tween(this.eyeMovement, duration, "z", eyeMovement.z + distance, easing);
    aniCenterMovementZ = OavpAni.tween(this.centerMovement, duration, "z", centerMovement.z + distance, easing);
  }

  public void moveForward(float distance) {
    aniEyeMovementZ = OavpAni.tween(this.eyeMovement, duration, "z", eyeMovement.z - distance, easing);
    aniCenterMovementZ = OavpAni.tween(this.centerMovement, duration, "z", centerMovement.z - distance, easing);
  }

  public void moveLeft(float distance) {
    aniEyeMovementX = OavpAni.tween(this.eyeMovement, duration, "x", eyeMovement.x - distance, easing);
    aniCenterMovementX = OavpAni.tween(this.centerMovement, duration, "x", centerMovement.x - distance, easing);
  }

  public void moveRight(float distance) {
    aniEyeMovementX = OavpAni.tween(this.eyeMovement, duration, "x", eyeMovement.x + distance, easing);
    aniCenterMovementX = OavpAni.tween(this.centerMovement, duration, "x", centerMovement.x + distance, easing);
  }

  public void moveUp(float distance) {
    aniEyeMovementY = OavpAni.tween(this.eyeMovement, duration, "y", eyeMovement.y - distance, easing);
    aniCenterMovementY = OavpAni.tween(this.centerMovement, duration, "y", centerMovement.y - distance, easing);
  }

  public void moveDown(float distance) {
    aniEyeMovementY = OavpAni.tween(this.eyeMovement, duration, "y", eyeMovement.y + distance, easing);
    aniCenterMovementY = OavpAni.tween(this.centerMovement, duration, "y", centerMovement.y + distance, easing);
  }
}


// Per-frame default camera and background, driven by the "camera" and
// "background" objects (see setupPostSketchDefaults in defaults.pde).

void drawBackground() {
  OavpVariable backgroundVariable = objects.get("background").variable;
  palette.reset(
    backgroundVariable.fillColor,
    backgroundVariable.strokeColor,
    backgroundVariable.strokeWeight
  );
}

void drawCamera() {
  OavpVariable cameraVariable = objects.get("camera").variable;

  float x = cameraVariable.val("x");
  float y = cameraVariable.val("y");
  float z = cameraVariable.val("z");

  float centerX = width / 2.0 + x;
  float centerY = height / 2.0 + y;
  float eyeZ = ((height / 2.0) / tan(PI * 30.0 / 180.0)) + z;

  camera(
    centerX * SCALE_FACTOR, centerY * SCALE_FACTOR, eyeZ * SCALE_FACTOR,
    centerX * SCALE_FACTOR, centerY * SCALE_FACTOR, z * SCALE_FACTOR,
    x * SCALE_FACTOR, (1 + y) * SCALE_FACTOR, z * SCALE_FACTOR
  );

  float fov = PI / 3.0;
  float cameraZ = (height / 2.0) / tan(fov / 2.0);

  perspective(
    fov, float(width) / float(height),
    cameraZ / 10.0 * SCALE_FACTOR, (cameraZ * 10.0 + cameraVariable.val("paramA")) * SCALE_FACTOR
  );
}
