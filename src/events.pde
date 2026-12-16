// Processing input / media callbacks and the default key-driven events.

// [globalDuration, globalSpeed] applied by number keys 1-4 (outside edit mode)
final float[][] SPEED_PRESETS = {
  { 0.3, 0.1 },
  { 1,   0.05 },
  { 2,   0.01 },
  { 5,   0.001 }
};

void keyPressed() {
  // println("[ oavp ] Key pressed: " + key + " : " + keyCode);

  switch (key) {
    case ESC:
      key = 0;
      if (editor.isCreateMode) {
        editor.toggleCreateMode();
      } else if (editor.isEditMode) {
        editor.toggleEditMode();
      }
      break;
  }

  input.handleKeyPressed(keyCode);

  if (!editor.isEditMode) {
    handleEvents(keyCode);
  }
}

void mousePressed() {
  input.handleMousePressed();
}

void mouseReleased() {
  input.handleMouseReleased();
}

void movieEvent(Movie m) {
  m.read();
}

void handleEvents(int code) {
  if (code == KEY_SPACE) {
    handleSpacebar();
  }

  if (code >= KEY_1 && code <= KEY_4) {
    float[] preset = SPEED_PRESETS[code - KEY_1];
    setGlobalDurations(preset[0]);
    globalSpeed = preset[1];
  }

  if (code == KEY_Y) {
    takeScreenshot();
  }
}

void handleSpacebar() {
  println("[ KEY: SPACE ] Incrementing spacebar entities...");
  entities.getCounter("spacebar-counter").increment();
  entities.getPulser("spacebar-pulser").pulse();
  entities.getToggle("spacebar-toggle-hard").toggle();
  entities.getToggle("spacebar-toggle-soft").softToggle();

  int spacebarCount = entities.getCounter("spacebar-counter").getCount();
  boolean isSecondCount = spacebarCount % 2 == 0;
  boolean isFourthCount = spacebarCount % 4 == 0;
  boolean isEigthCount = spacebarCount % 8 == 0;

  entities.getCounter("spacebar-counter-2").incrementIf(isSecondCount);
  entities.getCounter("spacebar-counter-4").incrementIf(isFourthCount);
  entities.getCounter("spacebar-counter-8").incrementIf(isEigthCount);
  entities.getRotator("spacebar-rotator").rotate();
  entities.getRotator("spacebar-rotator-2").rotateIf(isSecondCount);
  entities.getRotator("spacebar-rotator-4").rotateIf(isFourthCount);
  entities.getRotator("spacebar-rotator-8").rotateIf(isEigthCount);

  emitters.useEmissions("spacebar").emit();
  emitters.useEmissions("spacebar-2").emitIf(isSecondCount);
  emitters.useEmissions("spacebar-4").emitIf(isFourthCount);
  emitters.useEmissions("spacebar-8").emitIf(isEigthCount);
}

void takeScreenshot() {
  println("[ oavp ] Exporting screenshot...");
  String screenshotName = str(day())
    + "-" + str(month())
    + "-" + str(year())
    + "-" + str(hour()) + str(minute()) + str(second());

  saveFrame("../screenshots/" + screenshotName + "-" + width + "x" + height + ".png");
  println("[ oavp ] Screenshot exported.");
}
