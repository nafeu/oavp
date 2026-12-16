// Built-in entities that every oavp sketch gets, and the per-frame defaults
// that drive them.

final float DEFAULT_ENTITY_DURATION = 0.3;

final String[] DEFAULT_PULSERS = {
  "beat-pulser",
  "spacebar-pulser",
  "quantized-pulser"
};

final String[] DEFAULT_TOGGLES = {
  "beat-toggle-hard",
  "beat-toggle-soft",
  "spacebar-toggle-hard",
  "spacebar-toggle-soft",
  "quantized-toggle-hard",
  "quantized-toggle-soft"
};

final String[] DEFAULT_COUNTERS = {
  "beat-counter",
  "spacebar-counter",
  "spacebar-counter-2",
  "spacebar-counter-4",
  "spacebar-counter-8",
  "quantized-counter"
};

final String[] DEFAULT_ROTATORS = {
  "spacebar-rotator",
  "spacebar-rotator-2",
  "spacebar-rotator-4",
  "spacebar-rotator-8"
};

final String[] DEFAULT_EMISSIONS = {
  "spacebar",
  "spacebar-2",
  "spacebar-4",
  "spacebar-8"
};

void setupPreSketchDefaults() {
  for (String name : DEFAULT_PULSERS) {
    entities.addPulser(name).duration(DEFAULT_ENTITY_DURATION);
  }
  for (String name : DEFAULT_TOGGLES) {
    entities.addToggle(name).duration(DEFAULT_ENTITY_DURATION);
  }
  for (String name : DEFAULT_COUNTERS) {
    entities.addCounter(name).duration(DEFAULT_ENTITY_DURATION);
  }
  for (String name : DEFAULT_ROTATORS) {
    entities.addRotator(name).duration(1.0).add(0.0).add(1.0).add(2.0).add(3.0);
  }
  for (String name : DEFAULT_EMISSIONS) {
    entities.addEmissions(name);
  }

  entities.addInterval("spacebar-pulser-interval", 10, 1);

  setupPreSketchIntervals();

  setSketchSeed(0);
}

// Rotators keep their own fixed duration, everything else follows `duration`.
void setGlobalDurations(float duration) {
  for (String name : DEFAULT_PULSERS) {
    entities.getPulser(name).duration(duration);
  }
  for (String name : DEFAULT_TOGGLES) {
    entities.getToggle(name).duration(duration);
  }
  for (String name : DEFAULT_COUNTERS) {
    entities.getCounter(name).duration(duration);
  }
  for (String name : DEFAULT_EMISSIONS) {
    emitters.useEmissions(name).duration(duration);
  }
}

void setupPostSketchDefaults() {
  if (!objects.has("background")) {
    objects.add("background", "blank")
      .fillColor(palette.flat.black)
      .strokeColor(palette.flat.white)
      .strokeWeight(2);
  }
  if (!objects.has("camera")) {
    int perspectiveDistance = 100000 * SCALE_FACTOR;

    objects.add("camera", "blank")
      .set("x", 0)
      .set("y", 0)
      .set("z", 0)
      .set("w", 0)
      .set("h", 0)
      .set("l", 0)
      .set("paramA", perspectiveDistance)
      .set("paramB", 0)
      .set("paramC", 0);
  }
}

void updateSketchDefaults() {
  boolean isBeatOnset = analysis.isBeatOnset();
  boolean isQuantizedOnset = analysis.isQuantizedOnset();
  entities.getPulser("beat-pulser").pulseIf(isBeatOnset);
  entities.getToggle("beat-toggle-hard").toggleIf(isBeatOnset);
  entities.getToggle("beat-toggle-soft").softToggleIf(isBeatOnset);
  entities.getCounter("beat-counter").incrementIf(isBeatOnset);
  entities.getPulser("quantized-pulser").pulseIf(isQuantizedOnset);
  entities.getToggle("quantized-toggle-hard").toggleIf(isQuantizedOnset);
  entities.getToggle("quantized-toggle-soft").softToggleIf(isQuantizedOnset);
  entities.getCounter("quantized-counter").incrementIf(isQuantizedOnset);
  entities.getInterval("spacebar-pulser-interval")
    .update(entities.getPulser("spacebar-pulser").getValue());

  updateDefaultIntervals();
}

void drawSketchDefaults() {
  drawCamera();
  drawBackground();
}
