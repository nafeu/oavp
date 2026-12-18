import _ from 'lodash';
import seedRandom from 'seedrandom';

import {
  OAVP_OBJECT_DEFAULTS,
  OAVP_OBJECT_PROPERTIES,
  OAVP_PROPERTY_SNAP_LEVELS_MAPPING,
  OAVP_ITER_FUNCS,
  OAVP_MOD_TYPES,
  BROLL_CAMERA_PRESETS
} from '../../constants.mjs';

import {
  IGNORED_PROPERTIES,
  SEQUENCE_TYPE_TIMELAPSE
} from './constants.mjs';

export const easingFunctions = {
  linear: t => t,
  easeInQuad: t => t * t,
  easeOutCubic: t => (--t) * t * t + 1
}

export const getInterpolatedAnimationValues = ({ frameCount, easing = easingFunctions.linear, orientation = 'forward' }) => {
  let values = [];

  for (let i = 0; i < frameCount; i++) {
    let t = i / (frameCount - 1);
    let easedValue = easing(t);
    values.push(easedValue);
  }

  return orientation === 'backward' ? values.reverse() : values;
}

export const getMinutesByMs = millis => {
  var minutes = Math.floor(millis / 60000);
  var seconds = ((millis % 60000) / 1000).toFixed(0);
  return minutes + ":" + (seconds < 10 ? '0' : '') + seconds;
}

// How long the recording lingers after an action, in milliseconds (the old wall-clock delays).
// Jobs convert them to frames at their own frame rate (see msToFrames), so a video doesn't depend on render speed.
export const getMsDelay = delayType => {
  if (delayType === 'short') {
    return 30;
  }

  if (delayType === 'loading') {
    return 1250;
  }

  if (delayType === 'ending') {
    return 5000;
  }

  return 500;
}

export const msToFrames = (ms, fps) => Math.max(1, Math.round(ms * fps / 1000));

export const cleanConsecutiveDuplicates = sequence => {
  if (!Array.isArray(sequence)) {
    throw new Error('Input must be an array');
  }

  const cleanedSequence = [];

  for (let i = 0; i < sequence.length; i++) {
    if (i === 0 || sequence[i] !== sequence[i - 1]) {
        cleanedSequence.push(sequence[i]);
    }
  }

  return cleanedSequence;
}

export const getPalette = colors => _.keys(colors)
  .map(key => colors[key].int)

export const generateColorSequence = ({ from, palette, to, rng = Math.random }) => {
  const SEQUENCE_LENGTH_LOW = 3;
  const SEQUENCE_LENGTH_HIGH = 6;

  const sequenceLength = Math.floor(rng() * (SEQUENCE_LENGTH_LOW + 1))
    + (SEQUENCE_LENGTH_HIGH - SEQUENCE_LENGTH_LOW);

  const resultSequence = [];

  let previousItem = null;

  for (let i = 0; i < sequenceLength; i++) {
    let randomIndex;

    do {
      randomIndex = Math.floor(rng() * palette.length);
    } while (palette[randomIndex] === previousItem);

    previousItem = palette[randomIndex];
    resultSequence.push(previousItem);
  }

  return cleanConsecutiveDuplicates([from, ...resultSequence, to]);
}

export const generateIterFuncSequence = ({ from, to, rng = Math.random }) => {
  const SEQUENCE_LENGTH_LOW = 4;
  const SEQUENCE_LENGTH_HIGH = 7;

  const sequenceLength = Math.floor(rng() * (SEQUENCE_LENGTH_LOW + 1))
    + (SEQUENCE_LENGTH_HIGH - SEQUENCE_LENGTH_LOW);

  const resultSequence = [];

  let previousItem = null;

  for (let i = 0; i < sequenceLength; i++) {
    let randomIndex;

    do {
      randomIndex = Math.floor(rng() * OAVP_ITER_FUNCS.length);
    } while (OAVP_ITER_FUNCS[randomIndex] === previousItem);

    previousItem = OAVP_ITER_FUNCS[randomIndex];
    resultSequence.push(previousItem);
  }

  return cleanConsecutiveDuplicates([from, ...resultSequence, to]);
}

export const generateIterSequence = ({ from, to }) => {
  const SMALL_INCREMENT_THRESHOLD = 20;
  const LARGE_INCREMENT = 2;

  const resultArray = [];

  if (to <= SMALL_INCREMENT_THRESHOLD) {
    for (let i = from; i <= to; i++) {
      resultArray.push(i);
    }
  } else {
    for (let i = from; i <= to; i += LARGE_INCREMENT) {
      resultArray.push(i);
    }

    // Counting by 2 from an odd start stops one short of an even target (the old videos ended on i=29 for a saved 30).
    if (resultArray[resultArray.length - 1] !== to) {
      resultArray.push(to);
    }
  }

  return resultArray;
}

export const generateModTypeSequence = ({ from, to, rng = Math.random }) => {
  const SEQUENCE_LENGTH_LOW = 4;
  const SEQUENCE_LENGTH_HIGH = 7;

  const sequenceLength = Math.floor(rng() * (SEQUENCE_LENGTH_LOW + 1))
    + (SEQUENCE_LENGTH_HIGH - SEQUENCE_LENGTH_LOW);

  const resultSequence = [];

  let previousItem = null;

  for (let i = 0; i < sequenceLength; i++) {
    let randomIndex;

    do {
      randomIndex = Math.floor(rng() * OAVP_MOD_TYPES.length);
    } while (OAVP_MOD_TYPES[randomIndex] === previousItem);

    previousItem = OAVP_MOD_TYPES[randomIndex];
    resultSequence.push(previousItem);
  }

  return cleanConsecutiveDuplicates([from, ...resultSequence, to]);
}

/**
 * Turns a saved sketch into the list of steps the sketch plays back to "draw" it (see src/render.pde):
 * create each object, then walk every property from its default to its final value.
 *
 * Steps are plain data: { op: 'hold', frames } | { op: 'edit-mode', on } | { op: 'create-default', name } |
 * { op: 'create-mode' } | { op: 'select-shape', shape } | { op: 'create-object', name } |
 * { op: 'switch-tool', tool } | { op: 'set', property, type, value }.
 * Time is counted in frames at `fps`, never in milliseconds, so a render doesn't depend on how fast it runs.
 *
 * The same sketch and seed always give the same steps.
 */
export const generateTimelapseSteps = ({ sketchDataObject, seed = sketchDataObject.seed, fps = 30 }) => {
  const rng = seedRandom(`timelapse-${seed}`);
  const palette = getPalette(sketchDataObject.colors);

  const interpolatedSets = sketchDataObject.objects.map(object => ({
    shape: object.shape,
    name: object.name,
    interpolations: getCustomizationsForOavpObject(object).map(customization => ({
      ...customization,
      sequence: getInterpolatedStepsForPropertyPair({ propertyPair: customization, palette, rng })
    }))
  }));

  return buildTimelapseSteps({ stepGroups: getStepsSortedByArtisticOrder(interpolatedSets), fps });
}

export const generateSequence = ({ sketchDataObject, seed, fps, sequenceType = SEQUENCE_TYPE_TIMELAPSE }) => {
  if (sequenceType === SEQUENCE_TYPE_TIMELAPSE) {
    return generateTimelapseSteps({ sketchDataObject, seed, fps }).steps;
  }

  return [];
}

export const getCustomizationsForOavpObject = oavpObject => {
  const { name, shape, properties } = oavpObject;

  const defaultProperties = OAVP_OBJECT_PROPERTIES.map(({ property, defaultValue }) => {
    const value = _.find(OAVP_OBJECT_DEFAULTS[shape], { property })?.value || defaultValue

    return { property, value }
  });

  const customizations = defaultProperties.map(({ property, value }) => {
    const saved = _.find(properties, { property });

    // A property the saved sketch doesn't list (e.g. variation, which is only saved when set) has nothing to animate to.
    if (saved !== undefined && saved.value !== value) {
      return { property, from: value, to: saved.value }
    }

    return { sameAsDefault: true }
  })
    .filter(({ sameAsDefault }) => sameAsDefault === null || sameAsDefault === undefined)
    .filter(({ property, value }) => {
      const isIgnoredPropertyWithUndefinedValue = _.includes(IGNORED_PROPERTIES, property) && value === undefined;

      return !isIgnoredPropertyWithUndefinedValue;
    });

  return customizations;
}

export const getInterpolatedStepsForPropertyPair = ({ propertyPair, palette, rng = Math.random }) => {
  const { property, from, to } = propertyPair;

  if (_.includes(['fillColor', 'strokeColor'], property)) {
    return generateColorSequence({ from, palette, to, rng })
  }

  if (_.includes(property, 'IterFunc')) {
    return generateIterFuncSequence({ from, to, rng })
  }

  // (These used to fall through to the numeric branch below and came out as NaN, which the old generated code
  // wrote into the sketch as the mod type "NaN".)
  if (_.endsWith(property, 'ModType')) {
    return generateModTypeSequence({ from, to, rng })
  }

  if (property === 'i') {
    return generateIterSequence({ from, to })
  }

  if (property === 'variation') {
    return ['none', to];
  }

  const gridSnappingLevels = OAVP_PROPERTY_SNAP_LEVELS_MAPPING[property];

  const destination = to;

  let output = [];

  const MAX_LARGE_STEPS = 3;
  const LARGE_STEPS_THRESHOLD = 3000;
  const HESITATION_STEPS_THRESHOLD = 3;
  const HESITATION_FACTOR_HIGH = 0.2;
  const HESITATION_FACTOR_LOW = 0.1;
  const MAX_STEPS_HIGH = 15;
  const MAX_STEPS_LOW = 8;

  const maxSteps = Math.floor(rng() * (MAX_STEPS_HIGH - MAX_STEPS_LOW + 1))
    + MAX_STEPS_LOW;

  let currentPosition = 0;

  (function makeLargeSteps() {
    const shouldMakeLargeStep = () => (
      Math.abs(destination - currentPosition) > LARGE_STEPS_THRESHOLD
        && output.length < MAX_LARGE_STEPS
    )

    while (shouldMakeLargeStep()) {
      const largeStep = Math.min(LARGE_STEPS_THRESHOLD, Math.abs(destination - currentPosition));

      currentPosition += destination > currentPosition ? largeStep : -largeStep;
      output.push(currentPosition);
    }
  })();

  const remainingSteps = maxSteps - output.length;

  (function makeRegularSteps() {
    for (let i = 0; i < remainingSteps; i++) {
      let hesitantProgress = i / (remainingSteps - 1);

      if (i >= remainingSteps - HESITATION_STEPS_THRESHOLD) {
        hesitantProgress += rng() * HESITATION_FACTOR_HIGH - HESITATION_FACTOR_LOW;
      }

      const interpolatedPosition = currentPosition + hesitantProgress * (destination - currentPosition);

      const gridSnapIndex = Math.floor(rng() * Object.keys(gridSnappingLevels).length);
      const gridSnapKey = Object.keys(gridSnappingLevels)[gridSnapIndex];
      const gridSnapValue = gridSnappingLevels[gridSnapKey];
      const snappedPosition = Math.round(interpolatedPosition / gridSnapValue) * gridSnapValue;

      output.push(snappedPosition);
    }
  })();

  output = [from, ...output, to];

  return cleanConsecutiveDuplicates(output);
}

export const getStepsSortedByArtisticOrder = interpolatedSteps => {
  const output = [];

  const order = [
    'i',
    'zIter',
    'z',
    'w',
    'h',
    'l',
    's',
    'x',
    'y',
    'xIter',
    'yIter'
  ].reduce((mapping, item, index) => {
    mapping[item] = index;

    return mapping;
  }, {});

  const artisticSortOrder = (a, b) => {
    const propertyA = a.property;
    const propertyB = b.property;

    if (order.hasOwnProperty(propertyA) && order.hasOwnProperty(propertyB)) {
      return order[propertyA] - order[propertyB];
    }

    if (order.hasOwnProperty(propertyA)) {
      return -1;
    }

    if (order.hasOwnProperty(propertyB)) {
      return 1;
    }

    return 0;
  }

  interpolatedSteps
    .map(
      ({ interpolations, ...rest }) => ({ interpolations: [...interpolations].sort(artisticSortOrder), ...rest })
    )
    .forEach(({ shape, name, interpolations }) => {
      const objectOutput = [];

      const isDefaultShape = _.includes(['background', 'camera'], name);

      if (isDefaultShape) {
        objectOutput.push({ macro: 'create-default', args: { name } });
      } else {
        objectOutput.push({ macro: 'create', args: { shape, name } });
      }

      objectOutput.push({ macro: 'delay', args: { ms: getMsDelay('long') } })

      interpolations.forEach(({ property, sequence }) => {
        objectOutput.push({ macro: 'switch-tool', args: { enum: _.find(OAVP_OBJECT_PROPERTIES, { property }).tool } });
        objectOutput.push({ macro: 'delay', args: { ms: getMsDelay('long') } })

        sequence.forEach(value => {
          objectOutput.push({ macro: 'set', args: { property, value } })
          objectOutput.push({ macro: 'delay', args: { ms: getMsDelay('short') } })
        });
      });

      output.push(objectOutput);
    });

  return output;
}

// Macros (with delays in milliseconds) become steps (with holds in frames), wrapped in the loading and ending pauses.
export const buildTimelapseSteps = ({ stepGroups, fps }) => {
  const steps = [];
  const hold = ms => steps.push({ op: 'hold', frames: msToFrames(ms, fps) });

  hold(getMsDelay('loading'));
  steps.push({ op: 'edit-mode', on: true });
  hold(getMsDelay('loading'));

  stepGroups.forEach(group => group.forEach(({ macro, args }) => {
    if (macro === 'create-default') {
      steps.push({ op: 'create-default', name: args.name });
    }

    if (macro === 'create') {
      steps.push({ op: 'create-mode' });
      hold(getMsDelay('long'));
      steps.push({ op: 'select-shape', shape: args.shape });
      hold(getMsDelay('long'));
      steps.push({ op: 'create-object', name: args.name });
    }

    if (macro === 'switch-tool') {
      steps.push({ op: 'switch-tool', tool: args.enum });
    }

    if (macro === 'set') {
      const { type } = _.find(OAVP_OBJECT_PROPERTIES, { property: args.property });

      steps.push({ op: 'set', property: args.property, type, value: args.value });
    }

    if (macro === 'delay') {
      hold(args.ms);
    }
  }));

  steps.push({ op: 'edit-mode', on: false });
  hold(getMsDelay('ending'));

  return { steps, frames: steps.reduce((total, step) => total + (step.op === 'hold' ? step.frames : 0), 0) };
}

/**
 * The camera animations rendered after the timelapse, one per preset. The sketch computes each frame's value
 * (see brollProgress in src/render.pde); `objects` maps an object's name to the zMod it gets for this preset.
 */
export const buildBrollPresets = ({ sketchDataObject, seconds = 10, fps = 60 }) => (
  BROLL_CAMERA_PRESETS.map(({ cameraPresetName, orientation, easing }) => ({
    preset: cameraPresetName,
    frames: seconds * fps,
    easing,
    orientation,
    objects: sketchDataObject.objects.reduce((mapping, { name, animations }) => {
      const animation = _.find(animations, { cameraPresetName });

      return animation ? { ...mapping, [name]: animation.zModValue } : mapping;
    }, {})
  }))
);
