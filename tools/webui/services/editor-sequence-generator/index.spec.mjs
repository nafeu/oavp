import seedRandom from 'seedRandom';

jest.setTimeout(5000);

import {
  generateSequence,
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

import { getBrollAnimationOverrides } from '../filewatch-event-handlers/helpers.mjs';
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

describe('broll camera animations', () => {
  const getGeneratedCode = ({ objectName }) => {
    const [firstObject, ...otherObjects] = testSketchDataObject.objects;

    const sketchDataObject = {
      ...testSketchDataObject,
      objects: [
        { ...firstObject, name: objectName, animations: getBrollAnimationOverrides(objectName) },
        ...otherObjects.map(object => ({ ...object, animations: [] }))
      ]
    };

    return generateSequence({ sketchDataObject });
  };

  // Each preset has its own queueBrollAnimation<Preset>() function in the generated code.
  const getPresetFunction = (code, cameraPresetName) => {
    const start = code.indexOf(`void queueBrollAnimation${cameraPresetName}() {`);

    return code.slice(start, code.indexOf('}', start));
  };

  beforeEach(() => {
    Math.random = seedRandom('test');
  });

  BROLL_CAMERA_PRESETS.forEach(({ cameraPresetName, modValue }) => {
    it(`scales zMod by the object's camera speed tag for ${cameraPresetName}`, () => {
      const objectName = 'Rectangle_test_camera^slowest_abc';
      const presetFunction = getPresetFunction(getGeneratedCode({ objectName }), cameraPresetName);
      const expectedZMod = modValue * ANIMATION_SPEED_MULTIPLIER.slowest;

      expect(presetFunction).toContain(
        `objects.get("${objectName}").variable.set("zMod", ${expectedZMod}).set("zModType", "b-roll");`
      );
    });
  });

  it('gives the camera the unscaled preset value', () => {
    const presetFunction = getPresetFunction(getGeneratedCode({ objectName: 'camera' }), 'FixedForward');

    expect(presetFunction).toContain('objects.get("camera").variable.set("zMod", -2000).set("zModType", "b-roll");');
  });

  it('does not touch objects without a camera speed tag', () => {
    const presetFunction = getPresetFunction(getGeneratedCode({ objectName: 'Rectangle_plain_abc' }), 'FixedForward');

    expect(presetFunction).not.toContain('objects.get("Rectangle_plain_abc")');
  });
});
