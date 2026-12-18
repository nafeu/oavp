import seedRandom from 'seedrandom';

jest.setTimeout(5000);

import {
  generateSequence,
  generateTimelapseSteps,
  buildBrollPresets,
  msToFrames,
  getCustomizationsForOavpObject,
  getInterpolatedStepsForPropertyPair,
  getInterpolatedAnimationValues,
  easingFunctions
} from './index.mjs'

import {
  EXAMPLE_COLOR_PROPERTY_PAIR,
  EXAMPLE_CUSTOMIZATIONS,
  EXAMPLE_SEQUENCE,
  EXAMPLE_ITER_FUNC_PROPERTY_PAIR,
  EXAMPLE_ITER_FUNC_SEQUENCE,
  EXAMPLE_PALETTE,
  EXAMPLE_PALETTE_SEQUENCE,
  EXAMPLE_SKETCH_DATA_OBJECT,
  EXAMPLE_ANIMATION_VALUES,
  EXAMPLE_ANIMATION_VALUES_EASE_IN_QUAD
} from './constants.mjs'

import testSketchDataObject from './test-sketch-data-obj.json';

import { getBrollAnimationOverrides } from '../sketch-data/index.mjs';
import { BROLL_CAMERA_PRESETS, ANIMATION_SPEED_MULTIPLIER } from '../../constants.mjs';

describe('generateSequence', () => {
  beforeEach(() => {
    Math.random = seedRandom('test');
  });

  describe('given a valid sketch file, upon building a sketch data object', () => {
    it('returns valid objects', () => {
      const result = generateSequence({ sketchDataObject: testSketchDataObject });

      expect(result.length).not.toEqual(0);
    });
  })
});

describe('getCustomizationsForOavpObject', () => {
  beforeEach(() => {
    Math.random = seedRandom('test');
  });

  const exampleOavpObject = EXAMPLE_SKETCH_DATA_OBJECT.objects[0];

  it('returns a valid set of customizations for an OavpObject', () => {
    const result = getCustomizationsForOavpObject(exampleOavpObject);

    expect(result).toEqual(EXAMPLE_CUSTOMIZATIONS)
  });
});

describe('getInterpolatedStepsForPropertyPair', () => {
  beforeEach(() => {
    Math.random = seedRandom('test');
  });

  it('returns a valid array of interpolated steps for a property pair', () => {
    const result = getInterpolatedStepsForPropertyPair({ propertyPair: EXAMPLE_CUSTOMIZATIONS[0], palette: EXAMPLE_PALETTE });

    expect(result).toEqual(EXAMPLE_SEQUENCE)
  });

  it('returns a valid array of interpolated steps for a property pair for colors', () => {
    const result = getInterpolatedStepsForPropertyPair({ propertyPair: EXAMPLE_COLOR_PROPERTY_PAIR, palette: EXAMPLE_PALETTE });

    expect(result).toEqual(EXAMPLE_PALETTE_SEQUENCE)
  });

  it('returns a valid array of interpolated steps for a property pair for iter funcs', () => {
    const result = getInterpolatedStepsForPropertyPair({ propertyPair: EXAMPLE_ITER_FUNC_PROPERTY_PAIR, palette: EXAMPLE_PALETTE });

    expect(result).toEqual(EXAMPLE_ITER_FUNC_SEQUENCE)
  });
});

describe('mod type sequences', () => {
  it('walk through real mod types from the default to the saved one', () => {
    const sequence = getInterpolatedStepsForPropertyPair({
      propertyPair: { property: 'yModType', from: 'none', to: 'sine' },
      palette: EXAMPLE_PALETTE,
      rng: seedRandom('mod'),
    });

    expect(sequence[0]).toBe('none');
    expect(sequence[sequence.length - 1]).toBe('sine');
    sequence.forEach(value => expect(typeof value).toBe('string'));
    expect(sequence).not.toContain('NaN');
  });
});

describe('generated steps', () => {
  it('only set values of the type the property has', () => {
    const { steps } = generateTimelapseSteps({ sketchDataObject: testSketchDataObject, seed: 2 });

    steps.filter(({ op }) => op === 'set').forEach(({ property, type, value }) => {
      expect([property, type === 'String' ? typeof value : typeof value === 'number' && Number.isFinite(value)])
        .toEqual([property, type === 'String' ? 'string' : true]);
    });
  });
});

describe('getInterpolatedAnimationValues', () => {
  it('returns a valid array of interpolated animation values', () => {
    const result = getInterpolatedAnimationValues({ frameCount: 10 });

    expect(result).toEqual(EXAMPLE_ANIMATION_VALUES)
  });

  it('returns a valid array of interpolated animation values with easeInQuad easing', () => {
    const result = getInterpolatedAnimationValues({ frameCount: 30, easing: easingFunctions.easeInQuad });

    expect(result).toEqual(EXAMPLE_ANIMATION_VALUES_EASE_IN_QUAD)
  });
});

describe('broll presets', () => {
  const getPresets = ({ objectName }) => {
    const [firstObject, ...otherObjects] = testSketchDataObject.objects;

    return buildBrollPresets({
      sketchDataObject: {
        ...testSketchDataObject,
        objects: [
          { ...firstObject, name: objectName, animations: getBrollAnimationOverrides(objectName) },
          ...otherObjects.map(object => ({ ...object, animations: [] }))
        ]
      }
    });
  };

  it('has one preset per camera preset with its easing, orientation and length', () => {
    const presets = getPresets({ objectName: 'camera' });

    expect(presets.map(({ preset }) => preset)).toEqual(BROLL_CAMERA_PRESETS.map(({ cameraPresetName }) => cameraPresetName));
    presets.forEach(({ frames, easing, orientation }, index) => {
      expect(frames).toBe(600);
      expect(easing).toBe(BROLL_CAMERA_PRESETS[index].easing);
      expect(orientation).toBe(BROLL_CAMERA_PRESETS[index].orientation);
    });
  });

  BROLL_CAMERA_PRESETS.forEach(({ cameraPresetName, modValue }, index) => {
    it(`scales zMod by the object's camera speed tag for ${cameraPresetName}`, () => {
      const objectName = 'Rectangle_test_camera^slowest_abc';

      expect(getPresets({ objectName })[index].objects[objectName]).toBe(modValue * ANIMATION_SPEED_MULTIPLIER.slowest);
    });
  });

  it('gives the camera the unscaled preset value', () => {
    expect(getPresets({ objectName: 'camera' })[1].objects.camera).toBe(-2000);
  });

  it('does not touch objects without a camera speed tag', () => {
    expect(getPresets({ objectName: 'Rectangle_plain_abc' })[1].objects).toEqual({});
  });
});

describe('generateTimelapseSteps', () => {
  const sketchDataObject = testSketchDataObject;

  it('gives the same steps for the same sketch and seed, and other steps for another seed', () => {
    const first = generateTimelapseSteps({ sketchDataObject, seed: 7 });
    const again = generateTimelapseSteps({ sketchDataObject, seed: 7 });
    const other = generateTimelapseSteps({ sketchDataObject, seed: 8 });

    expect(again).toEqual(first);
    expect(other.steps).not.toEqual(first.steps);
  });

  it('does not depend on Math.random', () => {
    const spy = jest.spyOn(Math, 'random').mockImplementation(() => { throw new Error('Math.random was used'); });

    try {
      expect(() => generateTimelapseSteps({ sketchDataObject, seed: 1 })).not.toThrow();
    } finally {
      spy.mockRestore();
    }
  });

  it('is only data: known ops, frames instead of milliseconds', () => {
    const { steps } = generateTimelapseSteps({ sketchDataObject, seed: 1 });
    const ops = new Set(['hold', 'edit-mode', 'create-default', 'create-mode', 'select-shape', 'create-object', 'switch-tool', 'set']);

    steps.forEach(step => expect(ops.has(step.op)).toBe(true));
    steps.filter(({ op }) => op === 'hold').forEach(({ frames }) => expect(Number.isInteger(frames) && frames >= 1).toBe(true));
  });

  it('converts pauses to frames at the job frame rate and reports the total', () => {
    const at30 = generateTimelapseSteps({ sketchDataObject, seed: 1, fps: 30 });
    const at60 = generateTimelapseSteps({ sketchDataObject, seed: 1, fps: 60 });

    expect(msToFrames(30, 30)).toBe(1);
    expect(msToFrames(500, 30)).toBe(15);
    expect(msToFrames(5000, 60)).toBe(300);
    expect(at30.steps[0]).toEqual({ op: 'hold', frames: 38 });
    expect(at30.steps[at30.steps.length - 1]).toEqual({ op: 'hold', frames: 150 });
    expect(at60.frames).toBeGreaterThan(at30.frames);
    expect(at30.frames).toBe(at30.steps.reduce((total, step) => total + (step.op === 'hold' ? step.frames : 0), 0));
  });

  it('never puts object names into anything but a name field', () => {
    const { steps } = generateTimelapseSteps({ sketchDataObject, seed: 1 });
    const names = new Set(sketchDataObject.objects.map(({ name }) => name));

    steps.filter(({ op }) => op === 'create-object' || op === 'create-default').forEach(({ name }) => expect(names.has(name)).toBe(true));
  });

  // Plays the steps on paper the way the sketch does and checks every object ends up exactly as saved.
  it('replays into the saved sketch', () => {
    const { steps } = generateTimelapseSteps({ sketchDataObject, seed: 3 });
    const created = [];
    let pendingShape = null;
    let current = null;

    steps.forEach(step => {
      if (step.op === 'create-default') {
        current = { name: step.name, shape: 'OavpObject', set: {} };
        created.push(current);
      } else if (step.op === 'select-shape') {
        pendingShape = step.shape;
      } else if (step.op === 'create-object') {
        current = { name: step.name, shape: pendingShape, set: {} };
        created.push(current);
      } else if (step.op === 'set') {
        current.set[step.property] = step.value;
      }
    });

    expect(created.map(({ name }) => name)).toEqual(sketchDataObject.objects.map(({ name }) => name));

    created.forEach(object => {
      const saved = sketchDataObject.objects.find(({ name }) => name === object.name);

      expect(object.shape).toBe(saved.shape);

      Object.entries(object.set).forEach(([property, value]) => {
        expect(saved.properties.find(entry => entry.property === property).value).toEqual(value);
      });
    });
  });
});
